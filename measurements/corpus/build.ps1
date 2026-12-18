# Builds and checks the measurement corpus with the pinned native compiler. For every task: the start store (base
# plus any setup batch), the stale view (stale-root tasks), the rejected batch and its diagnostic (repair tasks), and the
# target store the known solution makes; the target must verify, build, run and exit with the task's code.
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '../Harness.psm1') -Force
$dep = Test-Seed
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$out = Join-Path $PSScriptRoot 'stores'; New-Item -ItemType Directory -Force $out | Out-Null
$corpus = Get-Content (Join-Path $PSScriptRoot 'tasks.json') -Raw | ConvertFrom-Json
function Lines($a) { ($a -join "`n") + "`n" }
function Id($p) { [ordered]@{ path = [IO.Path]::GetRelativePath($root, $p).Replace('\', '/'); bytes = (Get-Item $p).Length; sha256 = (Get-FileHash $p).Hash.ToLowerInvariant(); root = (Get-StoreRoot $p) } }

$base = Join-Path $out 'base.xax'
Copy-Item (Join-Path $root 'native/xax-mcp-seed.xax') $base -Force
$r = Submit-Batch $base (Get-Content (Join-Path $root $corpus.base) -Raw); if (-not $r.ok) { throw "base: $($r.text)" }
if ((Get-ExitCode $base) -ne 137) { throw 'base does not exit 137' }

$rows = foreach ($t in $corpus.tasks) {
  $start = Join-Path $out "$($t.id)-start.xax"; Copy-Item $base $start -Force
  if ($t.PSObject.Properties['setup']) { $r = Submit-Batch $start (Expand-Batch $start (Lines $t.setup)); if (-not $r.ok) { throw "$($t.id) setup: $($r.text)" } }
  if ((Get-ExitCode $start) -eq $t.exit -and -not $t.PSObject.Properties['optimize']) { throw "$($t.id): start already exits $($t.exit)" }
  $row = [ordered]@{ id = $t.id; family = $t.family; exit = $t.exit; start = (Id $start) }
  $current = $start
  if ($t.PSObject.Properties['concurrent']) {
    $row.stale_view = (Get-View $start (Get-RoleMap $start)[($t.solution[1] -replace '[{}]', '')]).text
    $current = Join-Path $out "$($t.id)-current.xax"; Copy-Item $start $current -Force
    $r = Submit-Batch $current (Expand-Batch $current (Lines $t.concurrent)); if (-not $r.ok) { throw "$($t.id) concurrent: $($r.text)" }
    $row.current = Id $current
  }
  if ($t.PSObject.Properties['broken']) {
    $probe = New-ScratchPath '.xax'; Copy-Item $start $probe
    $b = Expand-Batch $start (Lines $t.broken); $r = Submit-Batch $probe $b
    if ($r.ok) { throw "$($t.id): broken batch was accepted" }
    $row.broken = [ordered]@{ batch = $b.TrimEnd(); stage = $r.stage; diagnostic = $r.text }
  }
  $target = Join-Path $out "$($t.id)-target.xax"; Copy-Item $current $target -Force
  # A solution may be several batches separated by '---' (a delete needs a store where its uses are already gone).
  foreach ($seg in ((Lines $t.solution) -split "(?m)^---\n")) {
    $r = Submit-Batch $target (Expand-Batch $target $seg); if (-not $r.ok) { throw "$($t.id) solution: $($r.text)" }
  }
  $code = Get-ExitCode $target; if ($code -ne $t.exit) { throw "$($t.id): target exits $code, expected $($t.exit)" }
  $row.target = Id $target
  if ($t.PSObject.Properties['optimize']) {
    $f = (Get-RoleMap $start)[$t.optimize.role]; $before = Get-NodeCount $start $f
    $after = Get-NodeCount $target (Get-RoleMap $target)[$t.optimize.role]
    if ($before -le $t.optimize.max_nodes -or $after -gt $t.optimize.max_nodes) { throw "$($t.id): node counts $before -> $after vs $($t.optimize.max_nodes)" }
    $row.optimize = [ordered]@{ role = $t.optimize.role; max_nodes = $t.optimize.max_nodes; start_nodes = $before; target_nodes = $after }
  }
  Write-Output "$($t.id): exit $code" | Out-Host
  $row
}

$manifest = [ordered]@{
  schema = 'xax-mcp-measurement-corpus-v1'; compiler = [ordered]@{ commit = $dep.commit; seed_sha256 = $dep.seed_sha256 }
  base = (Id $base); tasks = @($rows)
}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'corpus.json'), (($manifest | ConvertTo-Json -Depth 8) -replace "`r`n", "`n") + "`n")
Write-Output "corpus: $(@($rows).Count) tasks checked"
