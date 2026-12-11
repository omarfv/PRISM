# PRISM - direct launcher. Review the repository before running as administrator.
& {
    $ErrorActionPreference = 'Stop'
    $head = Invoke-RestMethod -Uri 'https://api.github.com/repos/omarfv/PRISM/commits/main' -Headers @{'User-Agent'='PRISM'}
    $commit = [string]$head.sha
    if ($commit -notmatch '^[0-9a-fA-F]{40}$') { throw 'Invalid PRISM commit SHA.' }
    $launcher = Join-Path $env:TEMP ('PRISM-Start-' + [guid]::NewGuid().ToString('N') + '.ps1')
    try {
        Invoke-WebRequest -UseBasicParsing -Uri "https://raw.githubusercontent.com/omarfv/PRISM/$commit/Start-Remote.ps1" -OutFile $launcher
        $ps = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
        & $ps -NoProfile -ExecutionPolicy Bypass -File $launcher -Commit $commit -Direct
        if ($LASTEXITCODE -ne 0) { throw "PRISM launcher exited with code $LASTEXITCODE." }
    } finally {
        Remove-Item -LiteralPath $launcher -Force -ErrorAction SilentlyContinue
    }
}
