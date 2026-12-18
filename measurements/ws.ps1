# The workspace a measured subagent drives (Claude Code client; subscription usage). One episode folder holds the
# store, the arm's codec state and a log of every call. The agent only runs:
#   pwsh -NoProfile -File measurements/ws.ps1 -Episode <dir> view [<selector>]
#   pwsh -NoProfile -File measurements/ws.ps1 -Episode <dir> submit -Batch '<batch>'
#   pwsh -NoProfile -File measurements/ws.ps1 -Episode <dir> run
# The harness itself uses -Prepare (make the folder and prompt.txt) and score (completion and protocol counts).
param([Parameter(Mandatory)][string]$Episode, [Parameter(Position = 0)][string]$Command = 'view', [Parameter(Position = 1)][string]$Selector = '',
  [string]$Batch = '', [switch]$Prepare, [string]$Issue = 'oi01', [string]$Task = '', [string]$Arm = 'typed/line', [string]$Case = '', [int]$Limit = 6)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Harness.psm1') -Force
$repo = Split-Path -Parent $PSScriptRoot
$statePath = Join-Path $Episode 'state.json'

function Save($s) { [IO.File]::WriteAllText($statePath, ($s | ConvertTo-Json -Depth 10)) }
function Restore-Codec($s) {
  $c = New-Codec $s.namespace $s.framing; $c.next = $s.next
  foreach ($p in $s.toH.PSObject.Properties) { $c.toH[$p.Name] = $p.Value; $c.fromH[$p.Value] = $p.Name }; $c
}
function Keep-Codec($s, $c) { $s.next = $c.next; $s.toH = [pscustomobject]$c.toH }

if ($Prepare) {
  $tasks = Get-Content (Join-Path $PSScriptRoot 'corpus/tasks.json') -Raw | ConvertFrom-Json
  $rows = (Get-Content (Join-Path $PSScriptRoot 'corpus/corpus.json') -Raw | ConvertFrom-Json).tasks
  $t = $tasks.tasks | Where-Object id -eq $Task; $row = $rows | Where-Object id -eq $Task
  if (Test-Path $Episode) { Remove-Item -Recurse -Force $Episode }; New-Item -ItemType Directory -Force $Episode | Out-Null
  $store = Join-Path $Episode 'store.xax'
  Copy-Item (Join-Path $repo $(if ($row.PSObject.Properties['current']) { $row.current.path } else { $row.start.path })) $store
  $ns, $fr = $Arm -split '/'; $c = New-Codec $ns $fr
  $prompt = "Program: $($tasks.base_program)`nTask: $($t.prompt)"
  if ($Case) {
    $cs = (Get-Content (Join-Path $PSScriptRoot 'corpus/oi28-cases.json') -Raw | ConvertFrom-Json).cases | Where-Object id -eq $Case
    $prompt = "Program: $($tasks.base_program)`nTask: $($t.prompt -replace ' A previous attempt was rejected; its batch and diagnostic follow\.', '') A previous attempt was rejected; its batch and diagnostic follow."
    $kind = ($Arm -split '/')[0]; $Arm = 'typed/line'; $c = New-Codec 'typed' 'line'
    $payload = & (Join-Path $PSScriptRoot 'oi28.ps1') -PayloadFor $cs.id -PayloadKind $kind -Store $store
    $prompt += "`nRejected batch:`n$($cs.batch)`nDiagnostic:`n$payload"
  } else {
    if ($row.PSObject.Properties['stale_view']) {
      $prompt += "`nYou read this view earlier (the store may have changed since):`n" + (ConvertTo-Arm $c $row.stale_view $row.start.root ((($row.stale_view -split "`n")[1] -split ' ')[0]))
    }
    if ($row.PSObject.Properties['broken']) {
      $r0 = Get-StoreRoot $store; $null = ConvertTo-Arm $c (Get-View $store '').text $r0
      $fn = ($row.broken.batch -split "`n")[1]; $null = ConvertTo-Arm $c (Get-View $store $fn).text $r0 $fn
      $prompt += "`nRejected batch:`n" + (ConvertTo-Arm $c $row.broken.batch $r0) + "`nDiagnostic:`n" + $row.broken.diagnostic
    }
  }
  $state = [pscustomobject]@{ issue = $Issue; task = $Task; arm = $Arm; case = $Case; namespace = $c.namespace; framing = $c.framing; next = $c.next; toH = [pscustomobject]$c.toH
    store = $store; limit = $Limit; calls = 0; prompt = $prompt; guide = (Get-TaskSystem $c) }
  Save $state
  [IO.File]::WriteAllText((Join-Path $Episode 'prompt.txt'), "$($state.guide)`n`n$prompt"); return
}

$s = Get-Content $statePath -Raw | ConvertFrom-Json
# The whole instruction a measured subagent receives: how to call this workspace, then prompt.txt.
if ($Command -eq 'prompt') {
  $ws = "pwsh -NoProfile -File $(Join-Path $PSScriptRoot 'ws.ps1') -Episode $((Resolve-Path $Episode).Path)"
  $lines = @(
    'You are a measured agent in an XAX editing experiment. Your ONLY permitted action is running this workspace command with the PowerShell tool (do not read, list or open any file, and do not run anything else):',
    "  $ws view [<selector>]", "  $ws submit -Batch @'", '<batch lines>', "'@", "  $ws run",
    "view, submit and run below are these commands. You have at most $($s.limit) commands. When the task is done (or you cannot finish), reply with the single word: done", '',
    [IO.File]::ReadAllText((Join-Path $Episode 'prompt.txt')))
  $lines -join "`n"; return
}
if ($Command -eq 'score') {
  $t = (Get-Content (Join-Path $PSScriptRoot 'corpus/tasks.json') -Raw | ConvertFrom-Json).tasks | Where-Object id -eq $s.task
  $row = (Get-Content (Join-Path $PSScriptRoot 'corpus/corpus.json') -Raw | ConvertFrom-Json).tasks | Where-Object id -eq $s.task
  $ev = @(if (Test-Path (Join-Path $Episode 'events.ndjson')) { Get-Content (Join-Path $Episode 'events.ndjson') | ConvertFrom-Json })
  $exit = Get-ExitCode $s.store; $ok = ($exit -eq $t.exit)
  if ($ok -and $t.PSObject.Properties['optimize']) { $ok = (Get-NodeCount $s.store (Get-RoleMap $s.store)[$t.optimize.role]) -le $t.optimize.max_nodes }
  $subs = @($ev | Where-Object cmd -eq 'submit'); $first = @($subs | Where-Object { -not $_.ok } | Select-Object -First 1)
  [ordered]@{ task = $s.task; family = $t.family; arm = $s.arm; case = $s.case; completed = $ok; exit = $exit; exact_target_root = ((Get-StoreRoot $s.store) -eq $row.target.root)
    calls = $s.calls; submits = $subs.Count; invalid_mutations = @($subs | Where-Object { -not $_.ok }).Count
    repair_calls = $(if ($first.Count) { $s.calls - $first[0].call } else { 0 }); protocol_bytes = [int]($ev | Measure-Object bytes -Sum).Sum
    entities_touched = [int]($subs | Where-Object ok | Measure-Object entities -Sum).Sum } | ConvertTo-Json -Compress
  return
}

if ($s.calls -ge $s.limit) { "refused: the call limit ($($s.limit)) is reached; stop now."; return }
$s.calls++
$c = Restore-Codec $s; $root = Get-StoreRoot $s.store; $ok = $true; $entities = 0
$text = switch ($Command) {
  'view' {
    # A selector is a bare handle, never framed.
    $sel = $Selector; if ($sel) { $sc = New-Codec $c.namespace 'line'; $sc.toH = $c.toH; $sc.fromH = $c.fromH; try { $sel = ConvertFrom-Arm $sc $sel $root } catch {} }
    $v = Get-View $s.store $sel.Trim(); if ($v.ok) { ConvertTo-Arm $c $v.text $root $sel.Trim() } else { $ok = $false; "rejected: $($v.text)" }
  }
  'submit' {
    try { $native = ConvertFrom-Arm $c $Batch $root; $r = Submit-Batch $s.store $native } catch { $native = ''; $r = [pscustomobject]@{ ok = $false; text = "$_" } }
    $ok = $r.ok
    if ($ok) { $entities = @(($native -split "`n") | Select-Object -Skip 2 | Where-Object { $_ -match '^(const|op|operand|delete|insert-constant|edge|type|replace) ' }).Count; "accepted: $(ConvertTo-Arm $c $r.text (Get-StoreRoot $s.store))" } else { "rejected: $($r.text)" }
  }
  'run' { "exit code $(Get-ExitCode $s.store)" }
  default { $ok = $false; "unknown command $Command (use view, submit or run)" }
}
Keep-Codec $s $c; Save $s
$bytes = [Text.Encoding]::UTF8.GetByteCount("$Selector$Batch") + [Text.Encoding]::UTF8.GetByteCount([string]$text)
Add-Content (Join-Path $Episode 'events.ndjson') ([ordered]@{ call = $s.calls; cmd = $Command; ok = $ok; entities = $entities; bytes = $bytes } | ConvertTo-Json -Compress)
$text
