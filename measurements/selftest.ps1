# Self-check for Encoding.psm1: every corpus batch survives typed -> arm -> typed unchanged in all four arms, the
# decoded batch is accepted by native edit, and a wrong packet length or an unknown handle is refused.
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Harness.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Encoding.psm1') -Force
$corpus = Get-Content (Join-Path $PSScriptRoot 'corpus/tasks.json') -Raw | ConvertFrom-Json
$manifest = Get-Content (Join-Path $PSScriptRoot 'corpus/corpus.json') -Raw | ConvertFrom-Json
$repo = Split-Path -Parent $PSScriptRoot
$checked = 0
foreach ($t in $corpus.tasks) {
  $row = $manifest.tasks | Where-Object id -eq $t.id
  $store = Join-Path $repo ($(if ($row.PSObject.Properties['current']) { $row.current.path } else { $row.start.path }))
  $segment = ((($t.solution -join "`n") + "`n") -split "(?m)^---\n")[0]
  $native = (Expand-Batch $store $segment).TrimEnd()
  $root = Get-StoreRoot $store; $fn = ($native -split "`n")[1]
  foreach ($ns in 'typed', 'unified') {
    foreach ($fr in 'line', 'packet') {
      $c = New-Codec $ns $fr
      $null = ConvertTo-Arm $c (Get-View $store '').text $root
      $null = ConvertTo-Arm $c (Get-View $store $fn).text $root $fn
      $arm = ConvertTo-Arm $c $native $root
      $back = ConvertFrom-Arm $c $arm $root
      if ($back -ne $native) { throw "$($t.id) $ns/$fr round trip differs:`n$native`n---`n$back" }
      $copy = New-ScratchPath '.xax'; Copy-Item $store $copy
      if (-not (Submit-Batch $copy $back).ok) { throw "$($t.id) $ns/$fr decoded batch rejected" }
      $checked++
    }
  }
}
$c = New-Codec 'typed' 'packet'
try { $null = ConvertFrom-Arm $c "4|R x`n2|F0" 'r'; throw 'wrong length accepted' } catch { if ($_ -notmatch 'FRAMING') { throw } }
$c = New-Codec 'unified' 'line'
try { $null = ConvertFrom-Arm $c "R r`nh9" 'r'; throw 'unknown handle accepted' } catch { if ($_ -notmatch 'HANDLE') { throw } }
Write-Output "encoding: $checked round trips accepted natively; framing and handle refusals hold"

# Rebase policies (issue #8): two agents read the base root; agent A changes scale, then agent B submits.
$base = Join-Path $repo $manifest.base.path
function Case([string]$Policy, [string]$BFunction, [string]$BEdit, [string]$BRead) {
  $ws = Join-Path $repo "build/measurements/selftest-$Policy"; if (Test-Path $ws) { Remove-Item -Recurse -Force $ws }
  New-Item -ItemType Directory -Force "$ws/history" | Out-Null
  $store = "$ws/store.xax"; Copy-Item $base $store; Copy-Item $base "$ws/history/$(Get-StoreRoot $store).xax"
  $map = Get-RoleMap $store; $cids = Get-FunctionCids $store; $root = Get-StoreRoot $store
  $a = Invoke-PolicySubmit $store "$ws/history" $Policy @{} "R $root`n$($map.scale)`nconst N0 2"
  if (-not $a.ok) { throw "${Policy}: first batch rejected: $($a.text)" }
  $reads = @{}; if ($BRead) { $reads[$cids[$map[$BRead]]] = 1 }
  Invoke-PolicySubmit $store "$ws/history" $Policy $reads "R $root`n$($map[$BFunction])`n$BEdit"
}
$expect = @(
  @('cas', 'clamp', 'const N0 100', '', $false, 'WORKSPACE-EXPECTED-ROOT'),
  @('entity', 'clamp', 'const N0 100', 'scale', $true, ''),
  @('entity', 'scale', 'const N2 9', '', $false, 'POLICY-ENTITY'),
  @('readset', 'clamp', 'const N0 100', 'clamp', $true, ''),
  @('readset', 'clamp', 'const N0 100', 'scale', $false, 'POLICY-READSET'))
foreach ($e in $expect) {
  $r = Case $e[0] $e[1] $e[2] $e[3]
  if ($r.ok -ne $e[4] -or ($e[5] -and $r.text -notmatch $e[5]) -or ($r.ok -and -not $r.rebased)) { throw "policy $($e[0]) $($e[1]) read=$($e[3]): ok=$($r.ok) $($r.text)" }
}
Write-Output "policies: cas rejects a stale root; entity and readset rebase only when the written (and read) functions are unchanged"
