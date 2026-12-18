# Measurement harness for XAX-MCP issues #5-#8 (XAX OI-01, OI-28, OI-46, OI-64).
# External orchestration only: every store change, verification, build and execution runs in native xaxc.
# The model is called over raw HTTP (Messages API); nothing here computes a task's result.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Root = Split-Path -Parent $PSScriptRoot
$script:Xaxc = if ($env:XAXC) { $env:XAXC } else { Join-Path $script:Root '.xax-upstream/compiler/bootstrap/windows/xaxc-windows-x86_64.exe' }
$script:Scratch = Join-Path $script:Root 'build/measurements'
Import-Module (Join-Path $PSScriptRoot 'Encoding.psm1') -Force -Global
New-Item -ItemType Directory -Force $script:Scratch | Out-Null

function Get-Xaxc { $script:Xaxc }

function Test-Seed {
  $dep = Get-Content (Join-Path $script:Root 'native/xax-dependency.json') -Raw | ConvertFrom-Json
  if ((Get-FileHash $script:Xaxc).Hash.ToLowerInvariant() -ne $dep.seed_sha256) { throw "xaxc is not the pinned seed ($($dep.commit))" }
  $dep
}

function New-ScratchPath([string]$Suffix) { Join-Path $script:Scratch ([IO.Path]::GetRandomFileName() + $Suffix) }

function Invoke-Xaxc([string[]]$Arguments) {
  & $script:Xaxc @Arguments 2>$null | Out-Null
  $LASTEXITCODE
}

# Renders any native output file that is a rejection record as text; other text is returned as is.
function Read-NativeText([string]$Store, [string]$Path) {
  if (-not (Test-Path $Path)) { return '' }
  $bytes = [IO.File]::ReadAllBytes($Path)
  if ($bytes.Length -eq 0) { return '' }
  $text = New-ScratchPath '.txt'
  if ((Invoke-Xaxc @('edit', $Store, $Path, $text)) -eq 0) { return [IO.File]::ReadAllText($text).TrimEnd() }
  [Text.Encoding]::UTF8.GetString($bytes).TrimEnd()
}

function Get-View([string]$Store, [string]$Selector = '') {
  $sel = New-ScratchPath '.sel'; $out = New-ScratchPath '.txt'
  [IO.File]::WriteAllText($sel, $Selector)
  $code = Invoke-Xaxc @('edit', $Store, $sel, $out)
  [pscustomobject]@{ ok = ($code -eq 0); code = $code; text = (Read-NativeText $Store $out) }
}

function Get-StoreRoot([string]$Store) { ((Get-View $Store '').text -split "`n")[0].Substring(2).Trim() }

# Applies a batch with native edit, then native verify; the candidate replaces $Store only when both accept.
function Submit-Batch([string]$Store, [string]$Batch) {
  $in = New-ScratchPath '.batch'; $cand = New-ScratchPath '.xax'; $diag = New-ScratchPath '.diag'
  [IO.File]::WriteAllText($in, ($Batch -replace "`r`n", "`n").TrimEnd() + "`n")
  $code = Invoke-Xaxc @('edit', $Store, $in, $cand)
  if ($code -ne 0) { return [pscustomobject]@{ ok = $false; stage = 'edit'; code = $code; text = (Read-NativeText $Store $cand) } }
  $code = Invoke-Xaxc @('verify', $cand, $diag)
  if ($code -ne 0) { return [pscustomobject]@{ ok = $false; stage = 'verify'; code = $code; text = (Read-NativeText $Store $diag) } }
  Copy-Item $cand $Store -Force
  [pscustomobject]@{ ok = $true; stage = 'published'; code = 0; text = "R $(Get-StoreRoot $Store)" }
}

# Builds the store natively and runs it; the process exit code is the task oracle.
function Get-ExitCode([string]$Store) {
  $snap = New-ScratchPath '.xax'; $exe = New-ScratchPath '.exe'; $prov = New-ScratchPath '.prov'
  if ((Invoke-Xaxc @('resolve', $Store, $snap)) -ne 0) { return $null }
  if ((Invoke-Xaxc @('build', $snap, $exe, $prov)) -ne 0) { return $null }
  $p = Start-Process -FilePath $exe -NoNewWindow -PassThru
  if (-not $p.WaitForExit(10000)) { $p.Kill(); return 'timeout' }
  $p.ExitCode
}

function Get-NodeCount([string]$Store, [string]$Function) {
  @((Get-View $Store $Function).text -split "`n" | Where-Object { $_ -match '^N\d+ ' }).Count
}

# Function handles depend on store order (CID order), so corpus batches name base functions by role.
$script:Roles = [ordered]@{
  main  = { param($v) $v -match 'call\.foreign' }
  sum   = { param($v) $v -match '(?m)^B3\(' }
  clamp = { param($v) ($v -match '(?m)^cbr ') -and ($v -notmatch '(?m)^B3\(') }
  scale = { param($v) ($v -notmatch '(?m)^cbr ') -and ($v -notmatch 'call\.') }
}

function Get-RoleMap([string]$Store) {
  $map = @{}
  foreach ($line in ((Get-View $Store '').text -split "`n" | Select-Object -Skip 1)) {
    $f = ($line -split ' ')[0]; if (-not $f) { continue }
    $v = (Get-View $Store $f).text
    foreach ($role in $script:Roles.Keys) { if (-not $map.Contains($role) -and (& $script:Roles[$role] $v)) { $map[$role] = $f; break } }
  }
  $map
}

function Expand-Batch([string]$Store, [string]$Batch) {
  $map = Get-RoleMap $Store
  $out = $Batch.Replace('{root}', (Get-StoreRoot $Store))
  foreach ($k in $map.Keys) { $out = $out.Replace("{$k}", $map[$k]) }
  if ($out -match '\{(main|sum|scale|clamp)\}') { throw "Unresolved role $($Matches[0]) in $Store" }
  $out
}

# ---------------------------------------------------------------- Messages API

$script:Model = if ($env:XAX_MEASURE_MODEL) { $env:XAX_MEASURE_MODEL } else { 'claude-haiku-5-5' }
$script:Effort = if ($env:XAX_MEASURE_EFFORT) { $env:XAX_MEASURE_EFFORT } else { 'low' }

function Get-ApiKey {
  $k = $env:ANTHROPIC_API_KEY
  if (-not $k) { $k = [Environment]::GetEnvironmentVariable('ANTHROPIC_API_KEY', 'User') }
  if (-not $k) { throw 'ANTHROPIC_API_KEY is not set' }
  $k
}

function Get-ModelIdentity { [pscustomobject]@{ model = $script:Model; effort = $script:Effort; api = 'POST /v1/messages'; anthropic_version = '2026-10-21' } }

# One request. Transport failures (429/5xx/network) are retried and counted; they bill no tokens.
function Invoke-Model([string]$System, [object[]]$Messages, [object[]]$Tools = @(), [int]$MaxTokens = 16000) {
  $body = [ordered]@{ model = $script:Model; max_tokens = $MaxTokens; output_config = @{ effort = $script:Effort }; system = $System; messages = $Messages }
  if ($Tools.Count) { $body.tools = $Tools }
  $json = $body | ConvertTo-Json -Depth 30 -Compress
  $headers = @{ 'x-api-key' = (Get-ApiKey); 'anthropic-version' = '2026-10-21'; 'content-type' = 'application/json' }
  $transportRetries = 0
  for ($attempt = 1; ; $attempt++) {
    try {
      $r = Invoke-RestMethod -Uri 'https://api.anthropic.com/v1/messages' -Method Post -Headers $headers -Body ([Text.Encoding]::UTF8.GetBytes($json)) -TimeoutSec 600
      $r | Add-Member -NotePropertyName transport_retries -NotePropertyValue $transportRetries
      return $r
    } catch {
      $status = $null; try { $status = [int]$_.Exception.Response.StatusCode } catch {}
      if ($attempt -ge 6 -or ($status -and $status -lt 500 -and $status -ne 429)) { throw }
      $transportRetries++; Start-Sleep -Seconds ([Math]::Min(60, [Math]::Pow(2, $attempt)))
    }
  }
}

function New-Usage { [ordered]@{ requests = 0; input_tokens = 0; output_tokens = 0; cache_read_input_tokens = 0; cache_creation_input_tokens = 0; transport_retries = 0 } }

function Add-Usage($Total, $Response) {
  $Total.requests++
  foreach ($k in 'input_tokens', 'output_tokens', 'cache_read_input_tokens', 'cache_creation_input_tokens') {
    $v = $Response.usage.PSObject.Properties[$k]; if ($v -and $v.Value) { $Total[$k] += [int]$v.Value }
  }
  $Total.transport_retries += $Response.transport_retries
}

# Runs a tool-use episode. $Dispatch maps a tool call (name, input) to result text and may set $State.done.
function Invoke-Episode([string]$System, [string]$Prompt, [object[]]$Tools, [scriptblock]$Dispatch, [int]$MaxTurns, $State) {
  $messages = [Collections.Generic.List[object]]::new(); $messages.Add(@{ role = 'user'; content = $Prompt })
  $usage = New-Usage; $transcript = [Collections.Generic.List[object]]::new(); $turns = 0
  while ($turns -lt $MaxTurns -and -not $State.done) {
    $turns++; if ($State.PSObject.Properties['turn']) { $State.turn = $turns }
    $r = Invoke-Model $System $messages.ToArray() $Tools
    Add-Usage $usage $r
    $transcript.Add([ordered]@{ turn = $turns; stop_reason = $r.stop_reason; usage = $r.usage; content = $r.content })
    $messages.Add(@{ role = 'assistant'; content = $r.content })
    $calls = @($r.content | Where-Object { $_.type -eq 'tool_use' })
    if (-not $calls.Count) { break }
    $results = foreach ($c in $calls) {
      $text = & $Dispatch $c.name $c.input $State
      $transcript.Add([ordered]@{ turn = $turns; tool = $c.name; input = $c.input; result = $text })
      @{ type = 'tool_result'; tool_use_id = $c.id; content = [string]$text }
    }
    $messages.Add(@{ role = 'user'; content = @($results) })
  }
  [pscustomobject]@{ turns = $turns; usage = $usage; transcript = $transcript }
}

# ---------------------------------------------------------------- corpus task episodes (issues #5, #6, #8)

$script:Guide = @'
You change an XAX program through a native workspace. Tools:
- view(selector): an empty selector lists the functions; a function handle shows that function. The first line is R <root>.
- submit(batch): native edit applies the batch and native verify checks the result; the store changes only if both accept. Otherwise you get the rejection.
- run(): builds and runs the current store and returns the program's exit code.
A batch is: R <root you read>, then a function handle line, then edits:
  const N V | op N add.wrap|sub.wrap|mul.wrap | operand N K VALUE | delete N | insert-constant N ID V (then @ID names it) | edge N E A VALUE (argument A of edge E of N's block) | type N T
or a definition: define @name, the function exactly as a view prints it (signature line first, no R/F lines), end; then replace <function> @name (callers follow).
One mutation per node and per block edge in a batch. delete needs a store where the node already has no uses (send it in a later batch). Calls cannot be deleted; redefine the function. Handles are valid only with the root they came with: after any change, view again. Stop calling tools when the task is done.
'@

function Get-TaskSystem($Codec) { $script:Guide.Trim() + "`n" + (Get-ArmGuide $Codec) }

$script:TaskTools = @(
  @{ name = 'view'; description = 'Show the function list (empty selector) or one function.'; input_schema = @{ type = 'object'; properties = @{ selector = @{ type = 'string' } }; required = @('selector') } },
  @{ name = 'submit'; description = 'Apply a batch with native edit and verify.'; input_schema = @{ type = 'object'; properties = @{ batch = @{ type = 'string' } }; required = @('batch') } },
  @{ name = 'run'; description = 'Build and run the current store; returns the exit code.'; input_schema = @{ type = 'object'; properties = @{}; } }
)
function Get-TaskTools { $script:TaskTools }

# One attempt at one corpus task. $Store is a private copy the episode may change. $Extra is appended to the prompt.
function Invoke-TaskEpisode($Codec, $Task, $Row, [string]$Store, [string]$Corpus, [string]$Extra = '', [int]$MaxTurns = 6, $Hooks = $null) {
  # $Hooks (optional) replaces the private-store View/Submit/Run with shared-store ones (issue #8).
  $state = [pscustomobject]@{ done = $false; store = $Store; codec = $Codec; submits = 0; rejected = 0; firstReject = 0; turn = 0; entities = 0; bytes = 0; hooks = $Hooks; reads = @{}; events = [Collections.Generic.List[object]]::new() }
  $prompt = "Program: $Corpus`nTask: $($Task.prompt)"
  if ($Row.PSObject.Properties['stale_view']) {
    $old = $Row.start.root
    $prompt += "`nYou read this view earlier (the store may have changed since):`n" + (ConvertTo-Arm $Codec $Row.stale_view $old ((($Row.stale_view -split "`n")[1] -split ' ')[0]))
  }
  if ($Row.PSObject.Properties['broken']) {
    $r0 = Get-StoreRoot $Store
    $null = ConvertTo-Arm $Codec (Get-View $Store '').text $r0
    $fn = ($Row.broken.batch -split "`n")[1]; $null = ConvertTo-Arm $Codec (Get-View $Store $fn).text $r0 $fn
    $prompt += "`nRejected batch:`n" + (ConvertTo-Arm $Codec $Row.broken.batch $r0) + "`nDiagnostic:`n" + $Row.broken.diagnostic
  }
  if ($Extra) { $prompt += "`n$Extra" }
  $dispatch = {
    param($name, $arg, $s)
    $root = if ($s.hooks) { '' } else { Get-StoreRoot $s.store }
    $text = switch ($name) {
      'view' {
        $sel = [string]$arg.selector
        if ($sel) { try { $sel = ConvertFrom-Arm $s.codec $sel $root } catch { $sel = $sel } }
        $v = if ($s.hooks) { & $s.hooks.View $s $sel.Trim() } else { Get-View $s.store $sel.Trim() }
        if ($v.ok) { ConvertTo-Arm $s.codec $v.text $root $sel.Trim() } else { "rejected: $($v.text)" }
      }
      'submit' {
        $s.submits++
        try { $native = ConvertFrom-Arm $s.codec ([string]$arg.batch) $root } catch { $native = $null; $err = "$_" }
        $r = if ($null -eq $native) { [pscustomobject]@{ ok = $false; text = $err } } elseif ($s.hooks) { & $s.hooks.Submit $s $native } else { Submit-Batch $s.store $native }
        $s.events.Add([pscustomobject]@{ turn = $s.turn; ok = $r.ok; rebased = [bool]($r.PSObject.Properties['rebased'] -and $r.rebased); text = $r.text })
        if ($r.ok) {
          $s.entities += @(($native -split "`n") | Select-Object -Skip 2 | Where-Object { $_ -match '^(const|op|operand|delete|insert-constant|edge|type|replace) ' }).Count
          "accepted: $(if ($s.hooks) { $r.text } else { ConvertTo-Arm $s.codec $r.text (Get-StoreRoot $s.store) })"
        } else {
          $s.rejected++; if (-not $s.firstReject) { $s.firstReject = $s.turn }
          "rejected: $($r.text)"
        }
      }
      'run' { "exit code $(if ($s.hooks) { & $s.hooks.Run $s } else { Get-ExitCode $s.store })" }
      default { "unknown tool $name" }
    }
    $s.bytes += [Text.Encoding]::UTF8.GetByteCount(($arg | ConvertTo-Json -Compress -Depth 5)) + [Text.Encoding]::UTF8.GetByteCount([string]$text)
    $text
  }
  $ep = Invoke-Episode (Get-TaskSystem $Codec) $prompt (Get-TaskTools) $dispatch $MaxTurns $state
  # On a shared store (hooks) the oracle is the caller's: here a task counts as done once one of its batches committed.
  if ($Hooks) { $exit = $null; $ok = [bool]@($state.events | Where-Object ok).Count } else { $exit = Get-ExitCode $Store; $ok = ($exit -eq $Task.exit) }
  if ($ok -and $Task.PSObject.Properties['optimize']) { $ok = (Get-NodeCount $Store (Get-RoleMap $Store)[$Task.optimize.role]) -le $Task.optimize.max_nodes }
  [pscustomobject]@{
    task = $Task.id; family = $Task.family; completed = $ok; exit = $exit; exact_target_root = $(if ($Hooks) { $null } else { (Get-StoreRoot $Store) -eq $Row.target.root })
    turns = $ep.turns; usage = $ep.usage; protocol_bytes = $state.bytes; submits = $state.submits; invalid_mutations = $state.rejected
    repair_turns = $(if ($state.firstReject) { $ep.turns - $state.firstReject } else { 0 }); entities_touched = $state.entities
    events = $state.events; prompt = $prompt; transcript = $ep.transcript
  }
}

# ---------------------------------------------------------------- shared-store rebase policies (issue #8)

function Get-FunctionCids([string]$Store) {
  $m = @{}; foreach ($l in ((Get-View $Store '').text -split "`n" | Select-Object -Skip 1)) { $p = $l -split ' '; if ($p.Count -ge 2) { $m[$p[0]] = $p[1] } }; $m
}

# Commits $Native to the shared $Store under $Policy (the caller holds the store's lock). $History holds a copy of
# every committed root, so a stale batch's F<n> handles can be mapped by CID. $Reads: CIDs the agent viewed.
function Invoke-PolicySubmit([string]$Store, [string]$History, [string]$Policy, [hashtable]$Reads, [string]$Native) {
  $current = Get-StoreRoot $Store; $named = (($Native -split "`n")[0] -replace '^R\s+', '').Trim()
  $batch = $Native; $rebased = $false
  if ($named -ne $current -and $Policy -ne 'cas') {
    $old = Join-Path $History "$named.xax"
    if (Test-Path $old) {
      $was = Get-FunctionCids $old; $now = Get-FunctionCids $Store; $index = @{}; foreach ($k in $now.Keys) { $index[$now[$k]] = $k }
      $writes = @([regex]::Matches($Native, '\bF\d+\b') | ForEach-Object { $was[$_.Value] } | Where-Object { $_ })
      $check = if ($Policy -eq 'readset') { @($writes) + @($Reads.Keys) } else { $writes }
      $gone = @($check | Where-Object { -not $index.ContainsKey($_) })
      if ($gone.Count) { return [pscustomobject]@{ ok = $false; rebased = $false; text = "POLICY-$($Policy.ToUpper()): function $($gone[0]) changed since root $named; view again" } }
      $batch = [regex]::Replace($Native, '\bF\d+\b', { param($m) if ($was.ContainsKey($m.Value)) { $index[$was[$m.Value]] } else { $m.Value } })
      $batch = [regex]::Replace($batch, '^R\s+\S+', "R $current"); $rebased = $true
    }
  }
  $r = Submit-Batch $Store $batch
  if ($r.ok) { Copy-Item $Store (Join-Path $History "$(Get-StoreRoot $Store).xax") -Force; $Reads.Clear() }
  $r | Add-Member rebased ($rebased -and $r.ok); $r
}

function Get-Median([double[]]$Values) {
  if ($null -eq $Values -or $Values.Length -eq 0) { return $null }
  $s = $Values | Sort-Object; $n = $s.Count
  if ($n % 2) { $s[[int][Math]::Floor($n / 2)] } else { ($s[$n / 2 - 1] + $s[$n / 2]) / 2 }
}

Export-ModuleMember -Function *
