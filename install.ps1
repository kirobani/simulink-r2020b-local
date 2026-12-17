$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot 'plugins\simulink-r2020b'
$exe=(Get-Command python -CommandType Application|Select-Object -First 1).Source
$mat=(Get-Command matlab -CommandType Application|Select-Object -First 1).Source
$spec=@{mcpServers=@{sl20=@{command=$exe;args=@('-I','-B',(Join-Path $root 'server\sl20_server.py'));env=@{SL20_MATLAB=$mat};startup_timeout_sec=15;tool_timeout_sec=900}}}
[IO.File]::WriteAllText((Join-Path $root '.mcp.json'),($spec|ConvertTo-Json -Depth 6),(New-Object System.Text.UTF8Encoding($false)))
codex plugin marketplace add $PSScriptRoot --json
if ($LASTEXITCODE -ne 0){throw 'Marketplace registration failed'}
codex plugin add simulink-r2020b@sl20-local --json
if ($LASTEXITCODE -ne 0){throw 'Plugin installation failed'}
codex mcp get sl20 --json
if ($LASTEXITCODE -ne 0){throw 'MCP configuration verification failed'}