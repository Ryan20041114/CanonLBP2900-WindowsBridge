@echo off
setlocal
title Canon LBP2900 Print Receiver Setup

net session >nul 2>&1
if %errorlevel% neq 0 (
  echo Requesting administrator privileges...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)

set "ROOT=%ProgramData%\LBP2900PrintBridge"
set "SRC=%~dp0"

echo.
echo === Canon LBP2900 Print Receiver ===
echo Target folder: %ROOT%
echo.

if not exist "%ROOT%" mkdir "%ROOT%"
copy /Y "%SRC%SumatraPDF-3.6.1-64.exe" "%ROOT%\" >nul
copy /Y "%SRC%lbp2900_receiver.ps1" "%ROOT%\" >nul
copy /Y "%SRC%lbp2900_start.vbs" "%ROOT%\" >nul

echo [1/5] Configuring Windows Firewall for TCP 9100...
netsh advfirewall firewall delete rule name="LBP2900 Print Receiver 9100" >nul 2>&1
netsh advfirewall firewall add rule name="LBP2900 Print Receiver 9100" dir=in action=allow protocol=TCP localport=9100 >nul

echo [2/5] Granting all users access to the receiver folder...
icacls "%ROOT%" /grant "*S-1-5-32-545:(OI)(CI)M" /T /Q >nul 2>&1

echo [3/5] Stopping previous receiver (if any)...
powershell -NoProfile -ExecutionPolicy Bypass -Command "if (Get-Command Get-CimInstance -ErrorAction SilentlyContinue) { $p = Get-CimInstance Win32_Process } else { $p = Get-WmiObject Win32_Process }; $p | Where-Object { $_.Name -eq 'powershell.exe' -and $_.CommandLine -like '*lbp2900_receiver.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"

echo [4/5] Starting receiver in background...
wscript //nologo "%ROOT%\lbp2900_start.vbs"

echo [5/5] Checking port 9100...
timeout /t 3 /nobreak >nul
netstat -ano | findstr ":9100" | findstr "LISTENING"
if %errorlevel% neq 0 (
  echo.
  echo [ERROR] Port 9100 is NOT listening.
  echo Check log: %ROOT%\receiver.log
  if exist "%ROOT%\receiver.log" type "%ROOT%\receiver.log"
) else (
  echo.
  echo === DONE ===
  echo Receiver is running and will auto-start on Windows login.
  echo Log file: %ROOT%\receiver.log
  echo Now go back to the Mac and print a PDF.
)
echo.
pause
