@echo off
title Canon LBP2900 Receiver Status
echo === Port 9100 ===
netstat -ano | findstr ":9100" | findstr "LISTENING"
if %errorlevel% neq 0 echo NOT LISTENING - receiver is not running
echo.
echo === Last 20 lines of receiver.log ===
powershell -NoProfile -Command "$f = Join-Path $env:ProgramData 'LBP2900PrintBridge\receiver.log'; if (Test-Path -LiteralPath $f) { Get-Content -LiteralPath $f | Select-Object -Last 20 } else { echo Log not found }"
echo.
pause
