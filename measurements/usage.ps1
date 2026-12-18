# Token usage of one measured subagent, from its Claude Code transcript (JSONL): every model request once (by message
# id), with input, output and cache tokens and the model that served it. Prints one JSON object.
param([Parameter(Mandatory)][string]$Transcript)
$ErrorActionPreference = 'Stop'
$seen = @{}; $u = [ordered]@{ requests = 0; input_tokens = 0; output_tokens = 0; cache_read_input_tokens = 0; cache_creation_input_tokens = 0; models = @() }
foreach ($line in [IO.File]::ReadLines($Transcript)) {
  if ($line -notmatch '"usage"') { continue }
  $e = $line | ConvertFrom-Json
  $m = if ($e.PSObject.Properties['message']) { $e.message } else { $null }
  if (-not $m -or -not $m.PSObject.Properties['usage'] -or -not $m.PSObject.Properties['id']) { continue }
  # A streamed message can be written more than once; its last record carries the final usage.
  $seen[$m.id] = $m
}
foreach ($m in $seen.Values) {
  $u.requests++
  foreach ($k in 'input_tokens', 'output_tokens', 'cache_read_input_tokens', 'cache_creation_input_tokens') { $p = $m.usage.PSObject.Properties[$k]; if ($p -and $p.Value) { $u[$k] += [long]$p.Value } }
  if ($m.PSObject.Properties['model'] -and $m.model -notin $u.models) { $u.models += $m.model }
}
$u.total_tokens = $u.input_tokens + $u.output_tokens + $u.cache_read_input_tokens + $u.cache_creation_input_tokens
$u | ConvertTo-Json -Compress
