# Issue #7 (XAX OI-46): tokens per completed edit with the client's fixed overhead reported separately.
# Direct Messages API caller, one fixed minimal instruction block, no tool schemas; the same for both arms.
#   xax  : context = native views of the functions the task names; the reply is a native batch, applied by xaxc
#   java : context = the Java files holding those functions; the reply is search/replace blocks, built by javac
# Corpora: single (one file; v10-like single edits) and multi (alternative (b): files with unrelated methods; the XAX
# twin holds the same nine extra functions as module members). Up to two retries carry the error; all are counted.
param([int]$Trial = 1, [string[]]$Corpora = @('single', 'multi'), [string[]]$Arms = @('xax', 'java'), [string]$Summarize = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Harness.psm1') -Force
$repo = Split-Path -Parent $PSScriptRoot
$raw = Join-Path $repo 'build/measurements/oi46'; New-Item -ItemType Directory -Force $raw | Out-Null

$tasks = [ordered]@{
  'lit-1' = @('main', 'Make main pass 12 to sum instead of 10.'); 'lit-2' = @('scale', 'Make scale multiply by 2 instead of 3.')
  'lit-3' = @('scale', 'Make scale add 9 instead of 2.'); 'lit-4' = @('scale', 'Make scale add 3 instead of multiplying by 3, so scale(x) = x + 3 + 2.')
  'lit-5' = @('clamp', 'Lower clamp''s limit from 200 to 100.'); 'ctl-1' = @('main', 'Make main pass sum''s result straight to clamp, without applying scale to it.')
  'ctl-2' = @('main', 'Make main pass 10 straight to scale, without applying sum to it.'); 'ctl-3' = @('clamp', 'Make clamp always return its limit.')
  'ctl-4' = @('main', 'Make main exit with sum''s result directly, without scale or clamp.'); 'ctl-5' = @('sum', 'Make sum always return 0 by no longer adding to the accumulator in its loop.')
}
$system = @'
You edit programs. Reply with the edit only, no explanation.
For an XAX store the edit is a native batch: R <root>, a function handle line, then edits, one per line:
const N V | op N add.wrap|sub.wrap|mul.wrap | operand N K VALUE | delete N | insert-constant N ID V | edge N E A VALUE | type N T
(one mutation per node and per block edge; delete only a node that already has no uses; edge N E A VALUE sets argument A of edge E of N's block).
For Java sources the edit is one or more blocks:
FILE <name>
<<<<<<< SEARCH
<exact existing lines>
=======
<replacement lines>
>>>>>>> REPLACE
'@.Trim()

function Get-Javac { $h = $env:JAVA_HOME; if ($h -and (Test-Path (Join-Path $h 'bin/javac.exe'))) { return (Join-Path $h 'bin') }; $c = Get-Command javac -ErrorAction SilentlyContinue; if ($c) { return (Split-Path $c.Source) }; throw 'Set JAVA_HOME to a JDK (javac is required for the java arm)' }

function Get-JavaExit([string]$Dir) {
  $bin = Get-Javac; $cls = New-ScratchPath ''; New-Item -ItemType Directory $cls | Out-Null
  $err = & (Join-Path $bin 'javac.exe') -d $cls (Get-ChildItem $Dir -Filter *.java | ForEach-Object FullName) 2>&1
  if ($LASTEXITCODE -ne 0) { return [pscustomobject]@{ ok = $false; text = "javac: $($err -join "`n")" } }
  & (Join-Path $bin 'java.exe') -cp $cls Main | Out-Null; [pscustomobject]@{ ok = $true; exit = $LASTEXITCODE }
}

function Apply-Java([string]$Dir, [string]$Reply) {
  $blocks = [regex]::Matches($Reply, '(?ms)^FILE\s+(\S+)\s*\r?\n<<<<<<< SEARCH\r?\n(.*?)\r?\n=======\r?\n(.*?)\r?\n?>>>>>>> REPLACE')
  if (-not $blocks.Count) { return 'no search/replace block found' }
  foreach ($b in $blocks) {
    $f = Join-Path $Dir (Split-Path $b.Groups[1].Value -Leaf); if (-not (Test-Path $f)) { return "no file $($b.Groups[1].Value)" }
    $text = [IO.File]::ReadAllText($f) -replace "`r`n", "`n"; $search = $b.Groups[2].Value -replace "`r`n", "`n"
    $at = $text.IndexOf($search); if ($at -lt 0) { return "SEARCH text not found in $($b.Groups[1].Value)" }
    [IO.File]::WriteAllText($f, $text.Substring(0, $at) + ($b.Groups[3].Value -replace "`r`n", "`n") + $text.Substring($at + $search.Length))
  }
  ''
}

# The per-request floor: the instruction block with an empty task, counted by the API's token counter.
function Get-Floor {
  $body = @{ model = (Get-ModelIdentity).model; system = $system; messages = @(@{ role = 'user'; content = '.' }) } | ConvertTo-Json -Depth 5 -Compress
  $h = @{ 'x-api-key' = (Get-ApiKey); 'anthropic-version' = '2026-10-21'; 'content-type' = 'application/json' }
  (Invoke-RestMethod -Uri 'https://api.anthropic.com/v1/messages/count_tokens' -Method Post -Headers $h -Body ([Text.Encoding]::UTF8.GetBytes($body))).input_tokens
}

if ($Summarize) {
  $all = Get-ChildItem $raw -Filter *.ndjson | ForEach-Object { Get-Content $_ | ConvertFrom-Json }
  $gross = { param($r) $r.usage.input_tokens + $r.usage.output_tokens }
  $adj = { param($r) $r.usage.input_tokens - $r.floor_tokens * $r.usage.requests + $r.usage.output_tokens }
  $cells = foreach ($g in ($all | Group-Object corpus, arm)) {
    $done = @($g.Group | Where-Object completed)
    [ordered]@{ corpus = $g.Group[0].corpus; arm = $g.Group[0].arm; attempts = $g.Count; completed = $done.Count; floor_tokens_per_request = $g.Group[0].floor_tokens
      median_gross_tokens = (Get-Median ($done | ForEach-Object { & $gross $_ })); median_floor_adjusted_tokens = (Get-Median ($done | ForEach-Object { & $adj $_ }))
      median_requests = (Get-Median ($g.Group | ForEach-Object { $_.usage.requests })) }
  }
  $ratios = foreach ($c in 'single', 'multi') {
    $x = $cells | Where-Object { $_.corpus -eq $c -and $_.arm -eq 'xax' }; $j = $cells | Where-Object { $_.corpus -eq $c -and $_.arm -eq 'java' }
    if ($x -and $j -and $j.median_gross_tokens) {
      [ordered]@{ corpus = $c; xax_over_java_gross = [Math]::Round($x.median_gross_tokens / $j.median_gross_tokens, 3); xax_over_java_floor_adjusted = [Math]::Round($x.median_floor_adjusted_tokens / $j.median_floor_adjusted_tokens, 3) }
    }
  }
  $reach = @($ratios | Where-Object { $_.xax_over_java_gross -le 0.55 -or $_.xax_over_java_floor_adjusted -le 0.55 } | ForEach-Object corpus)
  $result = [ordered]@{ issue = 'MrxSiN/XAX-MCP#7 (XAX OI-46)'; status = 'MEASURED'; model = (Get-ModelIdentity); client = 'direct Messages API, one fixed instruction block, no tool schemas'
    trials = @($all | ForEach-Object trial | Sort-Object -Unique); cells = @($cells); ratios = @($ratios); r5_target = '0.50-0.55 (XAX over the textual arm)'; corpora_reaching_target = $reach
    conclusion = $(if ('single' -notin $reach) { 'R5 is not reached for single-edit tasks under this client (option (c)); ' } else { '' }) + $(if ('multi' -in $reach) { 'the multi-file corpus reaches it' } else { 'the multi-file corpus does not reach it' })
    independent_audit = 'NOT RUN: needs a reviewer outside this run' }
  [IO.File]::WriteAllText($Summarize, (($result | ConvertTo-Json -Depth 8) -replace "`r`n", "`n") + "`n"); return
}

$null = Test-Seed; $null = Get-Javac
$corpus = Get-Content (Join-Path $PSScriptRoot 'corpus/corpus.json') -Raw | ConvertFrom-Json
$floor = Get-Floor
$javaFile = @{ single = @{ main = 'Main.java'; sum = 'Main.java'; scale = 'Main.java'; clamp = 'Main.java' }; multi = @{ main = 'Main.java'; sum = 'MathOps.java'; scale = 'MathOps.java'; clamp = 'Limits.java' } }
$order = @($tasks.Keys) | Get-Random -Count 100 -SetSeed $Trial
foreach ($c in $Corpora) {
  foreach ($arm in $Arms) {
    $file = Join-Path $raw "trial$Trial-$c-$arm.ndjson"
    foreach ($id in $order) {
      $role, $prompt = $tasks[$id]; $expect = ($corpus.tasks | Where-Object id -eq $id).exit
      if ($arm -eq 'xax') {
        $store = New-ScratchPath '.xax'; Copy-Item (Join-Path $repo $corpus.base.path) $store
        if ($c -eq 'multi') { $r = Submit-Batch $store (Expand-Batch $store (Get-Content (Join-Path $PSScriptRoot 'corpus/oi46-extras.batch') -Raw)); if (-not $r.ok) { throw $r.text } }
        # Roles are found in the base store and followed by CID: the extra functions would confuse the role patterns.
        $baseStore = Join-Path $repo $corpus.base.path; $cid = (Get-FunctionCids $baseStore)[(Get-RoleMap $baseStore)[$role]]
        $fn = (Get-FunctionCids $store).GetEnumerator() | Where-Object Value -eq $cid | ForEach-Object Key
        $context = (Get-View $store $fn).text
      } else {
        $dir = New-ScratchPath ''; New-Item -ItemType Directory $dir | Out-Null
        Copy-Item (Join-Path $PSScriptRoot "corpus/java-$c/*.java") $dir
        $context = "FILE $($javaFile[$c][$role])`n" + ([IO.File]::ReadAllText((Join-Path $dir $javaFile[$c][$role])) -replace "`r`n", "`n").TrimEnd()
      }
      $messages = [Collections.Generic.List[object]]::new(); $messages.Add(@{ role = 'user'; content = "Task: $prompt`n$context" })
      $usage = New-Usage; $log = [Collections.Generic.List[object]]::new(); $ok = $false
      foreach ($attempt in 1..3) {
        $resp = Invoke-Model $system $messages.ToArray() @() 4000; Add-Usage $usage $resp
        $reply = (($resp.content | Where-Object type -eq 'text' | ForEach-Object text) -join "`n") -replace '(?m)^```\w*\s*$', ''
        $messages.Add(@{ role = 'assistant'; content = $resp.content })
        if ($arm -eq 'xax') {
          $fail = ''
          foreach ($seg in ($reply.Trim() -split "(?m)^---\s*$")) { if (-not $seg.Trim()) { continue }; $s = Submit-Batch $store $seg.Trim(); if (-not $s.ok) { $fail = "Rejected: $($s.text)"; break } }
          if (-not $fail) { $code = Get-ExitCode $store; if ($code -eq $expect) { $ok = $true } else { $fail = "The program now exits $code; that is not the requested change." } }
        } else {
          $fail = Apply-Java $dir $reply
          if (-not $fail) { $x = Get-JavaExit $dir; if (-not $x.ok) { $fail = $x.text } elseif ($x.exit -eq $expect) { $ok = $true } else { $fail = "The program now exits $($x.exit); that is not the requested change." } }
        }
        $log.Add([ordered]@{ attempt = $attempt; usage = $resp.usage; reply = $reply; result = $(if ($ok) { 'completed' } else { $fail }) })
        if ($ok) { break }
        $messages.Add(@{ role = 'user'; content = $fail })
      }
      $rec = [ordered]@{ trial = $Trial; corpus = $c; arm = $arm; task = $id; completed = $ok; usage = $usage; floor_tokens = $floor; model = (Get-ModelIdentity); context = $context; transcript = $log }
      Add-Content $file ($rec | ConvertTo-Json -Depth 20 -Compress)
      Write-Output ("{0} {1} {2} {3}: completed={4} tokens={5}" -f $Trial, $c, $arm, $id, $ok, ($usage.input_tokens + $usage.output_tokens))
    }
  }
}
