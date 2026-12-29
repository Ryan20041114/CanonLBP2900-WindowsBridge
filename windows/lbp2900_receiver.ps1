# Canon LBP2900 raw-PDF print receiver (runs on the Windows PC that has the LBP2900 USB printer)
# Listens on TCP 9100, receives raw PDF bytes from Mac CUPS socket:// backend,
# and prints them via SumatraPDF using the installed Windows Canon LBP2900 driver.
# Compatible with Windows PowerShell 2.0 (Windows 7 and newer).
$ErrorActionPreference = 'Stop'

$Port = 9100
$PrinterName = 'Canon LBP2900'
$Root = Join-Path $env:ProgramData 'LBP2900PrintBridge'
$Log = Join-Path $Root 'receiver.log'
$Sumatra = Join-Path $Root 'SumatraPDF-3.6.1-64.exe'

if (-not (Test-Path -LiteralPath $Root)) { New-Item -ItemType Directory -Path $Root -Force | Out-Null }

function Write-Log([string]$Message) {
    $line = '[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    try { Add-Content -LiteralPath $Log -Value $line -Encoding UTF8 } catch {}
}

# Install all-users auto-start shortcut on first run
try {
    $startup = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Startup'
    if (-not (Test-Path -LiteralPath $startup)) { New-Item -ItemType Directory -Path $startup -Force | Out-Null }
    $lnk = Join-Path $startup 'LBP2900 Print Receiver.lnk'
    if (-not (Test-Path -LiteralPath $lnk)) {
        $wsh = New-Object -ComObject WScript.Shell
        $sc = $wsh.CreateShortcut($lnk)
        $sc.TargetPath = 'wscript.exe'
        $sc.Arguments = (Join-Path $Root 'lbp2900_start.vbs')
        $sc.Description = 'Canon LBP2900 PDF print receiver'
        $sc.Save()
        Write-Log 'Auto-start shortcut created (all users)'
    }
    # Remove old per-user shortcut from earlier versions to avoid duplicate listeners
    $oldLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'LBP2900 Print Receiver.lnk'
    if (Test-Path -LiteralPath $oldLnk) { Remove-Item -LiteralPath $oldLnk -Force -ErrorAction SilentlyContinue }
} catch { Write-Log ('Auto-start shortcut failed: ' + $_) }

if (-not (Test-Path -LiteralPath $Sumatra)) {
    Write-Log ('ERROR: missing ' + $Sumatra)
    exit 1
}

Write-Log ('Receiver started, port=' + $Port + ', printer=' + $PrinterName)

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $Port)
try {
    $listener.Start()
} catch {
    Write-Log ('ERROR: cannot bind port ' + $Port + ': ' + $_)
    exit 1
}

while ($true) {
    $client = $null
    try {
        $client = $listener.AcceptTcpClient()
        $client.ReceiveTimeout = 30000
        $stream = $client.GetStream()
        $ms = New-Object System.IO.MemoryStream
        $buf = New-Object byte[] 65536
        $sw = [System.Diagnostics.Stopwatch]::StartNew()

        while ($sw.Elapsed.TotalSeconds -lt 180) {
            try {
                $n = $stream.Read($buf, 0, $buf.Length)
            } catch {
                break
            }
            if ($n -le 0) { break }
            $ms.Write($buf, 0, $n)
            if ($ms.Length -gt 209715200) { Write-Log 'Job exceeds 200MB, aborting'; break }
        }
        $sw.Stop()
        $data = $ms.ToArray()
        $ms.Dispose()

        if ($data.Length -lt 100) {
            Write-Log ('Ignored short connection: ' + $data.Length + ' bytes')
            continue
        }

        $headLen = [Math]::Min(1024, $data.Length)
        $head = [System.Text.Encoding]::ASCII.GetString($data, 0, $headLen)
        $pdfPos = $head.IndexOf('%PDF')
        if ($pdfPos -lt 0) {
            $preview = ($head.Substring(0, [Math]::Min(40, $head.Length)) -replace '[^\x20-\x7E]', '.')
            Write-Log ('Ignored non-PDF job: ' + $data.Length + ' bytes, head=' + $preview)
            continue
        }

        $pdfPath = Join-Path $env:TEMP ('lbp2900_' + (Get-Date -Format 'yyyyMMdd_HHmmss_fff') + '.pdf')
        [System.IO.File]::WriteAllBytes($pdfPath, $data)
        Write-Log ('Received PDF: ' + $data.Length + ' bytes -> printing to "' + $PrinterName + '"')

        & $Sumatra -print-to $PrinterName -silent -print-settings 'paper=A4,fit' $pdfPath
        $rc = $LASTEXITCODE
        Write-Log ('SumatraPDF exit code=' + $rc)

        Start-Sleep -Milliseconds 500
        Remove-Item -LiteralPath $pdfPath -Force -ErrorAction SilentlyContinue
    } catch {
        Write-Log ('Job error: ' + $_)
    } finally {
        if ($client -ne $null) {
            try { $client.Close() } catch {}
        }
    }
}
