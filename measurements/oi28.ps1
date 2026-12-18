# Issue #6 (XAX OI-28): repair success and repair turns with a minimal versus a near diagnostic payload.
#   -Build      : derive the repair corpus from the task corpus; every broken batch must be rejected natively
#   -Trial N    : one attempt per case and arm (turn limit 4), order shuffled by N
#   -Summarize  : the design's decision rule over the raw records
param([switch]$Build, [int]$Trial = 0, [string[]]$Arms = @('minimal', 'near'), [string]$Summarize = '', [string]$PayloadFor = '', [string]$PayloadKind = 'minimal', [string]$Store = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Harness.psm1') -Force
$repo = Split-Path -Parent $PSScriptRoot
$tasks = Get-Content (Join-Path $PSScriptRoot 'corpus/tasks.json') -Raw | ConvertFrom-Json
$rows = (Get-Content (Join-Path $PSScriptRoot 'corpus/corpus.json') -Raw | ConvertFrom-Json).tasks
$casesPath = Join-Path $PSScriptRoot 'corpus/oi28-cases.json'
$raw = Join-Path $repo 'build/measurements/oi28'; New-Item -ItemType Directory -Force $raw | Out-Null

# The node handles a native batch names, in order (its repair handles).
function Get-BatchNodes([string]$Batch) { @([regex]::Matches(($Batch -split "`n" | Select-Object -Skip 2) -join "`n", '\bN\d+\b') | ForEach-Object Value | Select-Object -Unique) }

function New-Payload([string]$Store, $Case, [string]$Kind) {
  $fn = ($Case.batch -split "`n")[1]
  $min = "$($Case.diagnostic)`nrepair: $fn $((Get-BatchNodes $Case.batch) -join ' ')".TrimEnd()
  if ($Kind -eq 'minimal' -or $fn -notmatch '^F\d+$') { return $min }
  # near: one-hop producers and users of each repair node, deterministic order, at most 8 entities and 1024 bytes.
  $view = @((Get-View $Store $fn).text -split "`n" | Where-Object { $_ -match '^(N\d+|ret|br|cbr) ' })
  $near = [Collections.Generic.List[string]]::new()
  foreach ($n in (Get-BatchNodes $Case.batch)) {
    $own = $view | Where-Object { $_ -match "^$n " }
    $producers = if ($own) { [regex]::Matches(($own -replace '^N\d+ ', ''), '\bN\d+\b') | ForEach-Object { $p = $_.Value; $view | Where-Object { $_ -match "^$p " } } }
    $users = $view | Where-Object { $_ -notmatch "^$n " -and $_ -match "\b$n\b" }
    foreach ($l in @($own) + @($producers) + @($users)) {
      if (-not $l -or $near.Contains($l)) { continue }
      if ($near.Count -ge 8 -or ([Text.Encoding]::UTF8.GetByteCount((($near + $l) -join "`n")) -gt 1024)) { break }
      $near.Add($l)
    }
  }
  "$min`nnear ($fn):`n$($near -join "`n")"
}

if ($Build) {
  $null = Test-Seed
  $cases = foreach ($t in $tasks.tasks) {
    $row = $rows | Where-Object id -eq $t.id
    $store = Join-Path $repo $(if ($row.PSObject.Properties['current']) { $row.current.path } else { $row.start.path })
    $segments = ((($t.solution -join "`n") + "`n") -split "(?m)^---\n")
    $first = (Expand-Batch $store $segments[0]).TrimEnd()
    $lines = $first -split "`n"
    $variants = @()
    if ($t.family -eq 'creation' -or $first -match '(?m)^define ') {
      $variants += , ($first -replace '(?m)^T2 bits32$', 'T2 bits64')
    } else {
      $m = $lines[2]
      $variants += , (($lines[0..1] + ($(switch -Regex ($m) {
        '^const N(\d+) (.+)$' { "const N$([int]$Matches[1] + 1) $($Matches[2])" }
        '^operand (N\d+) (\d+) (.+)$' { "operand $($Matches[1]) $([int]$Matches[2] + 1) $($Matches[3])" }
        '^op N(\d+) (.+)$' { "op N$([Math]::Max(0, [int]$Matches[1] - 1)) $($Matches[2])" }
        '^edge (N\d+) (\d+) (\d+) (.+)$' { "edge $($Matches[1]) $($Matches[2]) $([int]$Matches[3] + 5) $($Matches[4])" }
        default { $m }
      })) + @($lines | Select-Object -Skip 3)) -join "`n")
      if ($segments.Count -gt 1) { $later = (Expand-Batch $store $segments[1]) -split "`n" | Select-Object -Skip 2; $variants += , (($lines + $later) -join "`n") }
    }
    foreach ($b in $variants) {
      $probe = New-ScratchPath '.xax'; Copy-Item $store $probe
      $r = Submit-Batch $probe $b
      if ($r.ok) { Write-Output "$($t.id): variant accepted, skipped" | Out-Host; continue }
      [ordered]@{ id = "$($t.id)/$(@($variants).IndexOf($b))"; task = $t.id; family = $t.family; batch = $b; stage = $r.stage; diagnostic = $r.text }
    }
  }
  $doc = [ordered]@{ schema = 'xax-mcp-oi28-cases-v1'; source = 'measurements/corpus/tasks.json (a native workspace rejection derived from each task solution)'; cases = @($cases) }
  [IO.File]::WriteAllText($casesPath, (($doc | ConvertTo-Json -Depth 6) -replace "`r`n", "`n") + "`n")
  Write-Output "oi28: $(@($cases).Count) rejected cases"; return
}

$cases = (Get-Content $casesPath -Raw | ConvertFrom-Json).cases
# -PayloadFor <case>: print that case's payload for the store an episode starts from (used by ws.ps1).
if ($PayloadFor) { New-Payload $Store ($cases | Where-Object id -eq $PayloadFor) $PayloadKind; return }

if ($Summarize) {
  $all = Get-ChildItem $raw -Filter *.ndjson | ForEach-Object { Get-Content $_ | ConvertFrom-Json }
  $arm = foreach ($g in ($all | Group-Object arm)) {
    [ordered]@{ arm = $g.Name; attempts = $g.Count; repair_success = @($g.Group | Where-Object completed).Count; success_rate = [Math]::Round(@($g.Group | Where-Object completed).Count / $g.Count, 3)
      median_turns_successful = (Get-Median (@($g.Group | Where-Object completed) | ForEach-Object turns)); median_tokens = (Get-Median ($g.Group | ForEach-Object { $_.usage.input_tokens + $_.usage.output_tokens }))
      median_payload_bytes = (Get-Median ($g.Group | ForEach-Object payload_bytes)); median_payload_construction_us = (Get-Median ($g.Group | ForEach-Object payload_us)) }
  }
  $paired = foreach ($c in ($all | Group-Object case)) {
    $m = @($c.Group | Where-Object arm -eq 'minimal'); $n = @($c.Group | Where-Object arm -eq 'near')
    [ordered]@{ case = $c.Name; minimal_success = @($m | Where-Object completed).Count; near_success = @($n | Where-Object completed).Count; trials = $m.Count
      minimal_median_turns = (Get-Median ($m | ForEach-Object turns)); near_median_turns = (Get-Median ($n | ForEach-Object turns)) }
  }
  # Trial spread: the range of per-trial success rates and median turns across trials, per arm.
  $spread = foreach ($g in ($all | Group-Object arm)) {
    $per = $g.Group | Group-Object trial | ForEach-Object { [pscustomobject]@{ rate = @($_.Group | Where-Object completed).Count / $_.Count; turns = (Get-Median ($_.Group | ForEach-Object turns)) } }
    [ordered]@{ arm = $g.Name; success_rate_range = (($per | Measure-Object rate -Maximum).Maximum - ($per | Measure-Object rate -Minimum).Minimum); median_turns_range = (($per | Measure-Object turns -Maximum).Maximum - ($per | Measure-Object turns -Minimum).Minimum) }
  }
  $mi = $arm | Where-Object arm -eq 'minimal'; $ne = $arm | Where-Object arm -eq 'near'
  $sr = ($spread | Measure-Object success_rate_range -Maximum).Maximum; $tr = ($spread | Measure-Object median_turns_range -Maximum).Maximum
  $adopt = (($ne.success_rate - $mi.success_rate) -gt $sr) -or (($mi.median_turns_successful - $ne.median_turns_successful) -gt $tr)
  $result = [ordered]@{ issue = 'MrxSiN/XAX-MCP#6 (XAX OI-28)'; status = 'MEASURED'; model = (Get-ModelIdentity); turn_limit = 4; arms = @($arm); trial_spread = @($spread); paired = @($paired)
    decision_rule = 'near is adopted only if it raises repair success or lowers median turns by more than the trial spread; otherwise minimal stays the default'
    decision = $(if ($adopt) { 'near' } else { 'minimal' }) }
  [IO.File]::WriteAllText($Summarize, (($result | ConvertTo-Json -Depth 8) -replace "`r`n", "`n") + "`n"); return
}

$null = Test-Seed
$order = $cases | Get-Random -Count 1000 -SetSeed $Trial
foreach ($kind in $Arms) {
  $file = Join-Path $raw "trial$Trial-$kind.ndjson"
  foreach ($c in $order) {
    $t = $tasks.tasks | Where-Object id -eq $c.task; $row = $rows | Where-Object id -eq $c.task
    $store = Join-Path $repo "build/measurements/oi28-$Trial-$kind-$($c.id -replace '/', '-').xax"
    Copy-Item (Join-Path $repo $(if ($row.PSObject.Properties['current']) { $row.current.path } else { $row.start.path })) $store -Force
    $sw = [Diagnostics.Stopwatch]::StartNew(); $payload = New-Payload $store $c $kind; $sw.Stop()
    # The episode shows the rejected batch and this payload; the task row's own stale view stays out.
    $view = [pscustomobject]@{ start = $row.start; target = $row.target; broken = [pscustomobject]@{ batch = $c.batch; diagnostic = $payload } }
    $task = $t.PSObject.Copy(); $task.prompt = "$($t.prompt) A previous attempt was rejected; its batch and diagnostic follow."
    $r = Invoke-TaskEpisode (New-Codec 'typed' 'line') $task $view $store $tasks.base_program '' 4
    $r | Add-Member trial $Trial; $r | Add-Member arm $kind; $r | Add-Member case $c.id; $r | Add-Member model (Get-ModelIdentity)
    $r | Add-Member payload_bytes ([Text.Encoding]::UTF8.GetByteCount($payload)); $r | Add-Member payload_us ([Math]::Round($sw.Elapsed.TotalMilliseconds * 1000, 1))
    Add-Content $file ($r | ConvertTo-Json -Depth 30 -Compress)
    Write-Output ("{0} {1} {2}: completed={3} turns={4}" -f $Trial, $kind, $c.id, $r.completed, $r.turns)
  }
}
