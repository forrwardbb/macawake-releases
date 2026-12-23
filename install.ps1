#Requires -Version 5.1
# WinAwake installer. Run it with the command you received from the maintainer.
# Everything is inside one function called from the last line: a download cut off halfway does nothing.
# There is no signature on Windows: this script only checks that the download is not corrupted.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Install-WinAwake {
    $repo = 'forrwardbb/macawake-releases'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $headers = @{ 'User-Agent' = 'WinAwake-installer'; 'Accept' = 'application/vnd.github+json' }

    $release = Invoke-RestMethod -UseBasicParsing -Headers $headers -Uri "https://api.github.com/repos/$repo/releases/latest"
    $tag = [string]$release.tag_name
    # The tag is the only field taken from the answer, and only in this exact shape.
    if ($tag -notmatch '^v[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$') { throw 'WinAwake installer: unexpected release tag.' }
    $version = $tag.Substring(1)
    $zipName = "WinAwake-$version-x64.zip"
    $base = "https://github.com/$repo/releases/download/$tag"

    $tmp = Join-Path $env:TEMP ('winawake-install-' + [guid]::NewGuid().ToString())
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp $zipName
        $sums = Join-Path $tmp 'SHA256SUMS'
        Invoke-WebRequest -UseBasicParsing -Uri "$base/$zipName" -OutFile $zip
        Invoke-WebRequest -UseBasicParsing -Uri "$base/SHA256SUMS" -OutFile $sums

        $want = $null
        foreach ($line in Get-Content -Path $sums) {
            $parts = $line -split '\s+', 2
            if ($parts.Count -eq 2 -and $parts[1].TrimStart('*') -eq $zipName -and $parts[0] -match '^[0-9a-fA-F]{64}$') {
                $want = $parts[0]
            }
        }
        if (-not $want) { throw "WinAwake installer: SHA256SUMS has no line for $zipName." }
        $got = (Get-FileHash -Algorithm SHA256 -Path $zip).Hash
        if ($got -ne $want) { throw 'WinAwake installer: the download is corrupted (SHA-256 mismatch). Nothing was installed.' }

        $unpacked = Join-Path $tmp 'unpacked'
        Expand-Archive -Path $zip -DestinationPath $unpacked
        $new = Join-Path $unpacked 'winawake.exe'
        if (-not (Test-Path $new)) { throw 'WinAwake installer: winawake.exe is missing from the download.' }

        $dir = Join-Path $env:LOCALAPPDATA 'Programs\WinAwake'
        $installed = Join-Path $dir 'winawake.exe'
        New-Item -ItemType Directory -Force -Path $dir | Out-Null

        if (Get-Process -Name winawake -ErrorAction SilentlyContinue) {
            if (Test-Path $installed) { & $installed --quit }
            $deadline = (Get-Date).AddSeconds(5)
            while ((Get-Process -Name winawake -ErrorAction SilentlyContinue) -and ((Get-Date) -lt $deadline)) {
                Start-Sleep -Milliseconds 200
            }
            Get-Process -Name winawake -ErrorAction SilentlyContinue | Stop-Process -Force
            Start-Sleep -Milliseconds 300
        }

        $staged = "$installed.new"
        Copy-Item -Path $new -Destination $staged -Force
        Move-Item -Path $staged -Destination $installed -Force

        $lnkPath = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\WinAwake.lnk'
        $shell = New-Object -ComObject WScript.Shell
        $lnk = $shell.CreateShortcut($lnkPath)
        $lnk.TargetPath = $installed
        $lnk.WorkingDirectory = $dir
        $lnk.Description = 'WinAwake'
        $lnk.Save()

        Write-Output "Installed WinAwake $version in $dir (red tray icon = off)."
        $launched = $false
        for ($attempt = 1; $attempt -le 20 -and -not $launched; $attempt++) {
            try {
                Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList "`"$installed`""
                $launched = $true
            } catch {
                if ($attempt -eq 20) { throw }
                Start-Sleep -Seconds 3
            }
        }
    } finally {
        Remove-Item -Recurse -Force -Path $tmp -ErrorAction SilentlyContinue
    }
}

Install-WinAwake
