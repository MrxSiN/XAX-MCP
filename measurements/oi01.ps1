# Issue #5 (XAX OI-01): handle namespace x fallback framing, tokens per completed change.
# One trial runs every corpus task once per arm, in an order shuffled by the trial number.
param([int]$Trial = 1, [string[]]$Arms = @('typed/line', 'typed/packet', 'unified/line', 'unified/packet'), [string[]]$Only = @(), [string]$Summarize = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Harness.psm1') -Force
$repo = Split-Path -Parent $PSScriptRoot

# -Summarize <out.json>: the design's decision rule over every raw record in build/measurements/oi01.
if ($Summarize) {
  $all = Get-ChildItem (Join-Path $repo 'build/measurements/oi01') -Filter *.ndjson | ForEach-Object { Get-Content $_ | ConvertFrom-Json }
  $tok = { param($r) $r.usage.input_tokens + $r.usage.output_tokens }
  $base = 'typed/line'
  $arms = foreach ($g in ($all | Group-Object arm)) {
    $done = @($g.Group | Where-Object completed); $fam = [ordered]@{}
    foreach ($f in ($g.Group | Group-Object family)) { $c = @($f.Group | Where-Object completed); $fam[$f.Name] = [ordered]@{ attempts = $f.Count; completed = $c.Count; median_tokens = (Get-Median ($c | ForEach-Object { & $tok $_ })) } }
    [ordered]@{
      arm = $g.Name; attempts = $g.Count; completed = $done.Count; completion_rate = [Math]::Round($done.Count / $g.Count, 3)
      median_tokens_per_completed_task = (Get-Median ($done | ForEach-Object { & $tok $_ }))
      median_input_tokens = (Get-Median ($done | ForEach-Object { $_.usage.input_tokens })); median_output_tokens = (Get-Median ($done | ForEach-Object { $_.usage.output_tokens }))
      invalid_mutation_rate = [Math]::Round((($g.Group | Measure-Object invalid_mutations -Sum).Sum) / [Math]::Max(1, ($g.Group | Measure-Object submits -Sum).Sum), 3)
      median_repair_turns = (Get-Median ($g.Group | ForEach-Object repair_turns)); median_protocol_bytes = (Get-Median ($done | ForEach-Object protocol_bytes))
      median_entities_touched = (Get-Median ($done | ForEach-Object entities_touched)); exact_target_root_rate = [Math]::Round(@($g.Group | Where-Object exact_target_root).Count / $g.Count, 3)
      by_family = $fam
    }
  }
  $paired = foreach ($a in ($arms | Where-Object { $_.arm -ne $base })) {
    $d = foreach ($t in ($all | Group-Object task)) {
      $x = @($t.Group | Where-Object { $_.arm -eq $a.arm -and $_.completed }); $y = @($t.Group | Where-Object { $_.arm -eq $base -and $_.completed })
      if ($x.Count -and $y.Count) { (Get-Median ($x | ForEach-Object { & $tok $_ })) - (Get-Median ($y | ForEach-Object { & $tok $_ })) }
    }
    [ordered]@{ arm = $a.arm; versus = $base; tasks_completed_in_both = @($d).Count; median_token_difference = (Get-Median $d); tasks_cheaper = @($d | Where-Object { $_ -lt 0 }).Count }
  }
  $spread = foreach ($t in ($all | Group-Object task, arm)) { $v = @($t.Group | Where-Object completed | ForEach-Object { & $tok $_ }); if ($v.Count) { [ordered]@{ task = $t.Group[0].task; arm = $t.Group[0].arm; min = ($v | Measure-Object -Minimum).Minimum; max = ($v | Measure-Object -Maximum).Maximum; trials = $t.Count } } }
  $ref = $arms | Where-Object { $_.arm -eq $base }
  $eligible = @($arms | Where-Object { $_.completed -and $_.invalid_mutation_rate -le $ref.invalid_mutation_rate -and $_.median_repair_turns -le $ref.median_repair_turns })
  $winner = ($eligible | Sort-Object median_tokens_per_completed_task | Select-Object -First 1).arm
  $result = [ordered]@{ issue = 'MrxSiN/XAX-MCP#5 (XAX OI-01)'; status = 'MEASURED'; model = (Get-ModelIdentity); trials = @($all | ForEach-Object trial | Sort-Object -Unique); arms = @($arms); paired = @($paired); per_task_spread = @($spread)
    decision_rule = 'Lowest median tokens per completed task, provided invalid-mutation rate and median repair turns are not higher than typed/line (the current form)'; decision = $winner }
  [IO.File]::WriteAllText($Summarize, (($result | ConvertTo-Json -Depth 10) -replace "`r`n", "`n") + "`n"); return
}
$null = Test-Seed
$tasks = (Get-Content (Join-Path $PSScriptRoot 'corpus/tasks.json') -Raw | ConvertFrom-Json)
$rows = (Get-Content (Join-Path $PSScriptRoot 'corpus/corpus.json') -Raw | ConvertFrom-Json).tasks
$out = Join-Path $repo "build/measurements/oi01"; New-Item -ItemType Directory -Force $out | Out-Null
$order = $tasks.tasks | Where-Object { -not $Only -or $_.id -in $Only } | Get-Random -Count 1000 -SetSeed $Trial
foreach ($arm in $Arms) {
  $ns, $fr = $arm -split '/'
  $file = Join-Path $out "trial$Trial-$($ns)-$fr.ndjson"
  foreach ($t in $order) {
    $row = $rows | Where-Object id -eq $t.id
    $src = if ($row.PSObject.Properties['current']) { $row.current.path } else { $row.start.path }
    $store = Join-Path $repo "build/measurements/oi01-$Trial-$ns-$fr-$($t.id).xax"; Copy-Item (Join-Path $repo $src) $store -Force
    $r = Invoke-TaskEpisode (New-Codec $ns $fr) $t $row $store $tasks.base_program
    $r | Add-Member trial $Trial; $r | Add-Member arm $arm; $r | Add-Member model (Get-ModelIdentity)
    Add-Content $file ($r | ConvertTo-Json -Depth 30 -Compress)
    Write-Output ("{0} {1} {2}: completed={3} in={4} out={5} invalid={6}" -f $Trial, $arm, $t.id, $r.completed, $r.usage.input_tokens, $r.usage.output_tokens, $r.invalid_mutations)
  }
}
