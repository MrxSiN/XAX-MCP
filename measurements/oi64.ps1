# Issue #8 (XAX OI-64): conflicts and retries for concurrent agents on one store, by rebase policy.
#   cas     : a batch commits only against the current root (today's expected_root; native edit enforces it)
#   entity  : a stale batch is rebased when every function it writes is unchanged since the root it names
#   readset : a stale batch is rebased when every function the agent viewed since its last commit, and every
#             function it writes, is unchanged
# Granularity is the function object (handles F<n> are mapped by CID); a rebased batch is still applied by native edit
# and checked by native verify, so no policy can publish a candidate verify rejects.
param([string]$Policy = 'cas', [int]$Agents = 2, [int]$Trial = 1, [int]$TasksPerAgent = 3, [string]$Summarize = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Harness.psm1') -Force
$repo = Split-Path -Parent $PSScriptRoot
$rawDir = Join-Path $repo 'build/measurements/oi64'; New-Item -ItemType Directory -Force $rawDir | Out-Null

if ($Summarize) {
  $runs = Get-ChildItem $rawDir -Filter *.json | ForEach-Object { Get-Content $_ -Raw | ConvertFrom-Json }
  $tok = { param($u) $u.input_tokens + $u.output_tokens }
  $cells = foreach ($g in ($runs | Group-Object policy, agents)) {
    $per = foreach ($run in $g.Group) {
      $eps = $run.episodes
      [pscustomobject]@{ conflicts = ($eps | Measure-Object conflicts -Sum).Sum; retries = ($eps | Measure-Object retries -Sum).Sum; rebased = ($eps | Measure-Object rebased -Sum).Sum
        repair_turns = ($eps | Measure-Object repair_turns_after_conflict -Sum).Sum; wasted_tokens = ($eps | Measure-Object wasted_tokens -Sum).Sum
        tokens = ($eps | ForEach-Object { & $tok $_.usage } | Measure-Object -Sum).Sum; committed = @($eps | Where-Object completed).Count; tasks = @($eps).Count; invalid_roots = $run.invalid_committed_roots }
    }
    [ordered]@{ policy = $g.Group[0].policy; agents = $g.Group[0].agents; trials = @($per).Count
      median_conflicts = (Get-Median ($per | ForEach-Object conflicts)); median_retries = (Get-Median ($per | ForEach-Object retries)); median_rebased = (Get-Median ($per | ForEach-Object rebased))
      median_repair_turns_after_conflict = (Get-Median ($per | ForEach-Object repair_turns)); median_wasted_tokens = (Get-Median ($per | ForEach-Object wasted_tokens))
      wasted_tokens_range = (($per | Measure-Object wasted_tokens -Maximum).Maximum - ($per | Measure-Object wasted_tokens -Minimum).Minimum)
      median_tokens = (Get-Median ($per | ForEach-Object tokens)); committed_tasks = ($per | Measure-Object committed -Sum).Sum; tasks = ($per | Measure-Object tasks -Sum).Sum
      invalid_committed_roots = ($per | Measure-Object invalid_roots -Sum).Sum }
  }
  # Decision rule: the finest policy whose wasted-work saving over cas is larger than the trial spread at every agent
  # count, and that never published an invalid root; otherwise cas stays.
  $decision = 'cas'
  foreach ($p in 'readset', 'entity') {
    $ok = $true
    foreach ($n in ($cells | ForEach-Object agents | Sort-Object -Unique)) {
      $c = $cells | Where-Object { $_.policy -eq 'cas' -and $_.agents -eq $n }; $x = $cells | Where-Object { $_.policy -eq $p -and $_.agents -eq $n }
      if (-not $c -or -not $x -or $x.invalid_committed_roots -ne 0 -or ($c.median_wasted_tokens - $x.median_wasted_tokens) -le [Math]::Max($c.wasted_tokens_range, $x.wasted_tokens_range)) { $ok = $false }
    }
    if ($ok) { $decision = $p }
  }
  $result = [ordered]@{ issue = 'MrxSiN/XAX-MCP#8 (XAX OI-64)'; status = 'MEASURED'; model = (Get-ModelIdentity); granularity = 'function object (CID)'; cells = @($cells)
    decision_rule = 'The finest policy (readset finer than entity) whose median wasted-token saving over cas exceeds the trial spread at every agent count and that publishes no invalid root; otherwise cas stays'
    recommendation_for_xax_adr = $decision; adr = 'The default granularity is decided in XAX by ADR (XAX OI-64 stays open until then)' }
  [IO.File]::WriteAllText($Summarize, (($result | ConvertTo-Json -Depth 8) -replace "`r`n", "`n") + "`n"); return
}

$null = Test-Seed
$tasks = Get-Content (Join-Path $PSScriptRoot 'corpus/tasks.json') -Raw | ConvertFrom-Json
$corpus = Get-Content (Join-Path $PSScriptRoot 'corpus/corpus.json') -Raw | ConvertFrom-Json
# Single-function changes from the task set; agent i takes the next $TasksPerAgent, so streams overlap on shared callees.
$pool = @('lit-1', 'lit-2', 'lit-3', 'lit-4', 'lit-5', 'ctl-1', 'ctl-2', 'ctl-3', 'ctl-5', 'rep-2', 'rep-3', 'rep-4', 'rep-5', 'stl-4') | Get-Random -Count 100 -SetSeed $Trial
$run = "$Policy-$Agents-$Trial"
$ws = Join-Path $repo "build/measurements/oi64-$run"; if (Test-Path $ws) { Remove-Item -Recurse -Force $ws }
New-Item -ItemType Directory -Force (Join-Path $ws 'history') | Out-Null
$store = Join-Path $ws 'store.xax'; Copy-Item (Join-Path $repo $corpus.base.path) $store
Copy-Item $store (Join-Path $ws "history/$(Get-StoreRoot $store).xax")

$jobs = foreach ($a in 0..($Agents - 1)) {
  $mine = 0..($TasksPerAgent - 1) | ForEach-Object { $pool[($a * $TasksPerAgent + $_) % $pool.Count] }
  Start-ThreadJob -ThrottleLimit 16 -ArgumentList $PSScriptRoot, $ws, $store, $Policy, $run, $a, $mine -ScriptBlock {
    param($dir, $ws, $store, $policy, $run, $agent, $ids)
    $ErrorActionPreference = 'Stop'
    Import-Module (Join-Path $dir 'Harness.psm1') -Force
    $tasks = Get-Content (Join-Path $dir 'corpus/tasks.json') -Raw | ConvertFrom-Json
    $rows = (Get-Content (Join-Path $dir 'corpus/corpus.json') -Raw | ConvertFrom-Json).tasks
    $mutex = [Threading.Mutex]::new($false, "Global\xax-oi64-$run")
    function Locked([scriptblock]$b) { $null = $mutex.WaitOne(); try { & $b } finally { $mutex.ReleaseMutex() } }
    $hooks = [pscustomobject]@{
      View = { param($s, $sel)
        Locked {
          $v = Get-View $store $sel
          if ($v.ok -and $sel -match '^F\d+$') { $s.reads[(($v.text -split "`n")[1] -split ' ')[1]] = 1 }
          $v } }
      Submit = { param($s, $native) Locked { Invoke-PolicySubmit $store (Join-Path $ws 'history') $policy $s.reads $native } }
      Run = { param($s) $copy = New-ScratchPath '.xax'; Locked { Copy-Item $store $copy }; Get-ExitCode $copy }
    }
    foreach ($id in $ids) {
      $t = $tasks.tasks | Where-Object id -eq $id; $row = $rows | Where-Object id -eq $id
      $plain = [pscustomobject]@{ start = $row.start; target = $row.target }
      $codec = New-Codec 'typed' 'line'
      $ep = Invoke-TaskEpisode $codec $t $plain $store $tasks.base_program 'Other agents change this store at the same time; a root or handle you read may be stale when you submit.' 6 $hooks
      $conflicts = @($ep.events | Where-Object { -not $_.ok -and $_.text -match 'WORKSPACE-EXPECTED-ROOT|POLICY-' })
      $first = if ($conflicts.Count) { $conflicts[0].turn } else { 0 }
      $wasted = 0; if ($first) { foreach ($x in ($ep.transcript | Where-Object { $_.Contains('usage') -and $_.turn -gt $first })) { $wasted += $x.usage.input_tokens + $x.usage.output_tokens } }
      $commit = @($ep.events | Where-Object ok | Select-Object -First 1)
      [pscustomobject]@{ agent = $agent; task = $id; completed = $ep.completed; usage = $ep.usage; turns = $ep.turns; submits = $ep.submits
        conflicts = $conflicts.Count; retries = @($ep.events | Where-Object { $first -and $_.turn -ge $first }).Count - [int][bool]$first
        rebased = @($ep.events | Where-Object rebased).Count; repair_turns_after_conflict = $(if ($first -and $commit.Count) { $commit[0].turn - $first } else { 0 }); wasted_tokens = $wasted
        events = $ep.events; transcript = $ep.transcript }
    }
  }
}
$episodes = $jobs | Receive-Job -Wait -AutoRemoveJob
# Every committed root must verify; the final store must verify, build and run.
$invalid = 0; foreach ($h in Get-ChildItem (Join-Path $ws 'history') -Filter *.xax) { if ((Invoke-Xaxc @('verify', $h.FullName, (New-ScratchPath '.diag'))) -ne 0) { $invalid++ } }
$result = [ordered]@{ policy = $Policy; agents = $Agents; trial = $Trial; model = (Get-ModelIdentity); committed_roots = @(Get-ChildItem (Join-Path $ws 'history')).Count
  invalid_committed_roots = $invalid; final_root = (Get-StoreRoot $store); final_exit = (Get-ExitCode $store); episodes = @($episodes) }
[IO.File]::WriteAllText((Join-Path $rawDir "$run.json"), ($result | ConvertTo-Json -Depth 30 -Compress))
Write-Output ("{0}: conflicts={1} committed={2}/{3} invalid_roots={4}" -f $run, ($episodes | Measure-Object conflicts -Sum).Sum, @($episodes | Where-Object completed).Count, @($episodes).Count, $invalid)
