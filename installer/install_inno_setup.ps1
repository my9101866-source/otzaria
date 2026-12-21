# Install the pinned, official Inno Setup 6 release for GitHub Actions.
$ErrorActionPreference = 'Stop'

$innoSetupVersion = '6.7.4'
$innoSetupUrl = "https://github.com/jrsoftware/issrc/releases/download/is-6_7_4/innosetup-$innoSetupVersion.exe"
$expectedSha256 = 'a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c'
$installerFile = Join-Path $env:TEMP "innosetup-$innoSetupVersion.exe"

try {
    Write-Host "Downloading official Inno Setup $innoSetupVersion release from GitHub..."
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $innoSetupUrl -OutFile $installerFile -UseBasicParsing -TimeoutSec 180

    if (-not (Test-Path -LiteralPath $installerFile)) {
        throw "Inno Setup installer was not downloaded: $installerFile"
    }

    $download = Get-Item -LiteralPath $installerFile
    if ($download.Length -lt 1MB) {
        throw "Downloaded Inno Setup installer is unexpectedly small ($($download.Length) bytes)."
    }

    $actualSha256 = (Get-FileHash -LiteralPath $installerFile -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualSha256 -ne $expectedSha256) {
        throw "Inno Setup SHA-256 mismatch. Expected $expectedSha256 but received $actualSha256."
    }

    Write-Host "Download verified: $([math]::Round($download.Length / 1MB, 1)) MB; SHA-256 matches."
    Write-Host "Installing Inno Setup silently..."

    $arguments = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-')
    $process = Start-Process -FilePath $installerFile -ArgumentList $arguments -Wait -PassThru

    if ($process.ExitCode -ne 0) {
        throw "Inno Setup installer exited with code $($process.ExitCode)."
    }

    $possiblePaths = @(
        'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
        'C:\Program Files\Inno Setup 6\ISCC.exe'
    )
    $iscc = $possiblePaths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

    if (-not $iscc) {
        throw "Inno Setup installation completed, but ISCC.exe was not found."
    }

    $installDirectory = Split-Path -Parent $iscc
    $env:Path = "$installDirectory;$env:Path"
    Write-Host "Inno Setup installed successfully. ISCC: $iscc"
}
catch {
    Write-Error "Inno Setup installation failed: $($_.Exception.Message)"
    throw
}
finally {
    if (Test-Path -LiteralPath $installerFile) {
        Remove-Item -LiteralPath $installerFile -Force -ErrorAction SilentlyContinue
    }
}
