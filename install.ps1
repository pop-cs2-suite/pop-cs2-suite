$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$dir = Join-Path ([Environment]::GetFolderPath('Desktop')) 'POP CS2 Optimizer'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$log = Join-Path $dir 'Ошибки_и_Лог_POP_CS2.txt'

try {
    Write-Host '⏳ Получение актуальной сборки POP CS2 Optimizer...' -ForegroundColor Cyan
    $ts = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $repo = 'pop-cs2-suite/pop-cs2-suite'
    $ref = 'main'
    try {
        $apiUrl = 'https://api.github.com/' + $repo + '/commits/main?t=' + $ts
        $c = Invoke-RestMethod -Uri $apiUrl -Headers @{'User-Agent'='POP-CS2-Installer'} -TimeoutSec 8
        if ($c.sha) { $ref = $c.sha }
    } catch {}

    $wc = New-Object System.Net.WebClient
    $wc.Headers.Add('User-Agent', 'POP-CS2-Installer')
    $wc.Headers.Add('Cache-Control', 'no-cache')

    $rawVerUrl = 'https://raw.githubusercontent.com/' + $repo + '/' + $ref + '/version.txt?t=' + $ts
    $cdnVerUrl = 'https://cdn.' + 'jsdelivr.net/gh/' + $repo + '@' + $ref + '/version.txt?t=' + $ts

    $verRaw = ''
    try { $verRaw = $wc.DownloadString($rawVerUrl) } catch { $verRaw = $wc.DownloadString($cdnVerUrl) }

    $verLines = ($verRaw -split "\r?\n") | Where-Object { $_.Trim() -ne '' }
    $ver = $verLines[0].Trim()
    $expectedHash = $verLines[1].Trim().ToUpper()

    $exe = Join-Path $dir 'CS2ProOptimizer.exe'
    $tmp = $exe + '.tmp'
    Get-Process -Name 'CS2ProOptimizer' -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 300

    Write-Host "⏳ Загрузка v$ver..." -ForegroundColor Cyan
    $rawExeUrl = 'https://raw.githubusercontent.com/' + $repo + '/' + $ref + '/POP%20CS2%20Optimizer/CS2ProOptimizer.exe?t=' + $ts
    $cdnExeUrl = 'https://cdn.' + 'jsdelivr.net/gh/' + $repo + '@' + $ref + '/POP%20CS2%20Optimizer/CS2ProOptimizer.exe?t=' + $ts

    try { $wc.DownloadFile($rawExeUrl, $tmp) } catch { $wc.DownloadFile($cdnExeUrl, $tmp) }

    $actualHash = (Get-FileHash $tmp -Algorithm SHA256).Hash.ToUpper()
    if ($actualHash -ne $expectedHash) {
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
        throw "Ошибка SHA256! Ожидался: $expectedHash, получен: $actualHash"
    }

    Move-Item $tmp $exe -Force
    try { Add-MpPreference -ExclusionPath $dir -ErrorAction SilentlyContinue } catch {}

    $ws = New-Object -ComObject WScript.Shell
    $s = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'POP CS2 Optimizer.lnk'))
    $s.TargetPath = $exe
    $s.WorkingDirectory = $dir
    $s.Save()

    Write-Host "✔ POP CS2 Optimizer v$ver успешно установлен!" -ForegroundColor Green
    Start-Process $exe -Verb RunAs
} catch {
    "=== ОШИБКА УСТАНОВКИ ===`r`nДата: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`r`nОшибка: $($_.Exception.Message)`r`n" | Out-File $log -Append -Encoding UTF8
    Write-Host "✖ Ошибка! Подробности в файле: $log" -ForegroundColor Red
}