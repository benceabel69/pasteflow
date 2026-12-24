# Some checks of the running app only: the ones with "history" in their name, with the build named in probe.json.
$out = Join-Path $PWD 'probe-out'
New-Item -ItemType Directory -Force $out | Out-Null
$run = Get-Content probe.json | ConvertFrom-Json
curl.exe -sSfL -H "Authorization: Bearer $env:GH_TOKEN" -H "Accept: application/octet-stream" -o "$env:RUNNER_TEMP\build.zip" $run.asset
if ($LASTEXITCODE -ne 0) { exit 1 }
Expand-Archive "$env:RUNNER_TEMP\build.zip" .
Add-Content "$env:SystemRoot\System32\drivers\etc\hosts" "`n127.0.0.1 pasteflow.ai`n127.0.0.1 www.pasteflow.ai"
$env:PF_ARTIFACTS = $out
$env:PASTEFLOW_DEV = '1'
windows\ci\prepare.ps1
windows\ci\e2e.ps1 -App windows\src\PasteFlow\bin\Release\net48\PasteFlow.exe -Only 'history'
exit $LASTEXITCODE
