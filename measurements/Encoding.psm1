# Handle namespaces and framings compared by issue #5 (XAX OI-01). This is transport only: it renames handles and
# adds or checks length prefixes, both reversibly; the native workspace still applies, verifies and builds every batch.
#   typed   : the native handles F<n>, N<n>, P<n>, T<n> (xaxc edit's own view and batch text)
#   unified : one namespace h<k> for functions, nodes, parameters and types
#   line    : one record per line (the native form)
#   packet  : every record is '<UTF-8 byte length>|<record>'; a wrong length rejects the packet
Set-StrictMode -Version Latest

$script:Handle = '\b([FNPT])(\d+)\b'

# Session state for one episode: the unified names are stable for the whole episode.
function New-Codec([string]$Namespace, [string]$Framing) {
  [pscustomobject]@{ namespace = $Namespace; framing = $Framing; toH = @{}; fromH = @{}; next = 0 }
}

function Get-H($Codec, [string]$Key) {
  if (-not $Codec.toH.ContainsKey($Key)) { $h = "h$($Codec.next)"; $Codec.next++; $Codec.toH[$Key] = $h; $Codec.fromH[$h] = $Key }
  $Codec.toH[$Key]
}

# Renders native text (a view, or a typed batch) for the model. $Function is the F<n> whose nodes the text names.
function ConvertTo-Arm($Codec, [string]$Text, [string]$Root, [string]$Function = '') {
  if ($Codec.namespace -eq 'unified') {
    $fn = $Function; $inDefine = $false; $local = ''; $lines = foreach ($line in ($Text -split "`n")) {
      if ($line -match '^F\d+$' -and -not $inDefine) { $fn = $line }
      if ($line -match '^define ') { $inDefine = $true; $local = "$Root/def$($Codec.next)" }
      if ($line -eq 'end') { $inDefine = $false }
      [regex]::Replace($line, $script:Handle, {
        param($m)
        $kind = $m.Groups[1].Value
        if ($kind -eq 'F') { return (Get-H $Codec "$Root/$($m.Value)") }
        $scope = if ($inDefine) { $local } elseif ($line -match '^F\d+ [0-9a-f]{64}$') { "$Root" } else { "$Root/$fn" }
        Get-H $Codec "$scope/$($m.Value)"
      })
    }
    $Text = $lines -join "`n"
  }
  if ($Codec.framing -eq 'packet') {
    $Text = (($Text -split "`n") | ForEach-Object { "$([Text.Encoding]::UTF8.GetByteCount($_))|$_" }) -join "`n"
  }
  $Text
}

# Decodes a batch the model wrote back to native text, or throws with a message the model sees as a rejection.
function ConvertFrom-Arm($Codec, [string]$Text, [string]$Root) {
  $lines = @(($Text -replace "`r`n", "`n").Trim() -split "`n")
  if ($Codec.framing -eq 'packet') {
    $lines = foreach ($l in $lines) {
      if ($l -notmatch '^(\d+)\|(.*)$') { throw "FRAMING: record without a length prefix: $l" }
      if ([Text.Encoding]::UTF8.GetByteCount($Matches[2]) -ne [int]$Matches[1]) { throw "FRAMING: length $($Matches[1]) does not match record: $($Matches[2])" }
      $Matches[2]
    }
  }
  if ($Codec.namespace -ne 'unified') { return ($lines -join "`n") }

  # Outside a definition every h<k> must be one the model was shown, for this root and function.
  $fn = ''; $out = [Collections.Generic.List[string]]::new(); $i = 0
  while ($i -lt $lines.Count) {
    $line = $lines[$i]
    if ($line -match '^define ') {
      $body = [Collections.Generic.List[string]]::new(); $out.Add($line); $i++
      while ($i -lt $lines.Count -and $lines[$i] -ne 'end') { $body.Add($lines[$i]); $i++ }
      foreach ($b in (ConvertFrom-UnifiedDefine $Codec $body $Root)) { $out.Add($b) }
      if ($i -lt $lines.Count) { $out.Add('end') }; $i++; continue
    }
    $decoded = [regex]::Replace($line, '\bh(\d+)\b', {
      param($m)
      if (-not $Codec.fromH.ContainsKey($m.Value)) { throw "HANDLE: $($m.Value) was not shown for this root" }
      $key = $Codec.fromH[$m.Value]; $parts = $key -split '/'
      if ($parts[0] -ne $Root) { throw "HANDLE: $($m.Value) belongs to root $($parts[0].Substring(0, 12))..., not the current root" }
      if ($parts.Count -eq 3 -and $parts[1] -ne $fn) { throw "HANDLE: $($m.Value) belongs to function $($Codec.toH["$Root/$($parts[1])"]), not this batch's function" }
      $parts[-1]
    })
    if ($decoded -match '^F\d+$') { $fn = $decoded }
    $out.Add($decoded); $i++
  }
  $out -join "`n"
}

# Inside a definition the model names new nodes, parameters and types; their kind follows from where each is defined.
function ConvertFrom-UnifiedDefine($Codec, $Body, [string]$Root) {
  $kind = @{}
  foreach ($l in $Body) {
    if ($l -match '^\(([^)]*)\)->\(([^)]*)\)$') { foreach ($h in [regex]::Matches($l, '\bh\d+\b')) { $kind[$h.Value] = 'T' } }
    foreach ($p in [regex]::Matches($l, '\b(h\d+):(h\d+)\b')) { $kind[$p.Groups[1].Value] = 'P'; $kind[$p.Groups[2].Value] = 'T' }
    if ($l -match '^(h\d+) (bits\d+|form\d+|object )') { $kind[$Matches[1]] = 'T' }
    elseif ($l -match '^(h\d+) ') { $kind[$Matches[1]] = 'N' }
    if ($l -match '->\s*(.+?)(\s*\[.*\])?$') { foreach ($h in [regex]::Matches($Matches[1], '\bh\d+\b')) { $kind[$h.Value] = 'T' } }
  }
  $map = @{}; $count = @{ N = 0; P = 0; T = 0 }
  foreach ($l in $Body) {
    foreach ($h in [regex]::Matches($l, '\bh\d+\b')) {
      $v = $h.Value
      if ($map.ContainsKey($v)) { continue }
      if ($kind.ContainsKey($v)) { $k = $kind[$v]; $map[$v] = "$k$($count[$k])"; $count[$k]++; continue }
    }
  }
  foreach ($l in $Body) {
    [regex]::Replace($l, '(entity=)?\bh(\d+)\b', {
      param($m)
      $h = "h$($m.Groups[2].Value)"
      if ($m.Groups[1].Success) {
        if (-not $Codec.fromH.ContainsKey($h)) { throw "HANDLE: entity $h was not shown for this root" }
        $parts = $Codec.fromH[$h] -split '/'
        if ($parts[0] -ne $Root -or $parts.Count -ne 2) { throw "HANDLE: entity $h is not a function of the current root" }
        return "entity=$($parts[1])"
      }
      if (-not $map.ContainsKey($h)) { throw "HANDLE: $h is used in the definition but never defined" }
      $map[$h]
    })
  }
}

function Get-ArmGuide($Codec) {
  $g = if ($Codec.namespace -eq 'unified') {
    'Handles: every function, node, parameter and type is named h<k> (one namespace). Blocks stay B<k>; a result index stays .R<k>. Inside a define, name new nodes, parameters and types with fresh h<k> numbers; their kind follows from where you define them.'
  } else {
    'Handles: functions F<n>, nodes N<n>, block parameters P<n>, types T<n>, blocks B<n>; a node result N<n>.R<k>.'
  }
  if ($Codec.framing -eq 'packet') { $g += ' Framing: every line of a view and of a batch is written <UTF-8 byte length of the line>|<line>; a batch with a wrong length is rejected. A view selector is a bare handle without a prefix.' }
  $g
}

Export-ModuleMember -Function New-Codec, ConvertTo-Arm, ConvertFrom-Arm, Get-ArmGuide
