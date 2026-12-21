# Install the current Inno Setup 6 release for GitHub Actions.
$ErrorActionPreference = 'Stop'

$innoSetupVersion = '6.7.4'
$innoSetupUrl = "https://files.jrsoftware.org/is/6/innosetup-$innoSetupVersion.exe"
$installerFile = Join-Path $env:TEMP "innosetup-$innoSetupVersion.exe"

try {
    Write-Host "Downloading Inno Setup $innoSetupVersion from the official JRSoftware download host..."
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $innoSetupUrl -OutFile $installerFile -UseBasicParsing -TimeoutSec 180

    if (-not (Test-Path -LiteralPath $installerFile)) {
        throw "Inno Setup installer was not downloaded: $installerFile"
    }

    $download = Get-Item -LiteralPath $installerFile
    if ($download.Length -lt 1MB) {
        throw "Downloaded Inno Setup installer is unexpectedly small ($($download.Length) bytes)."
    }

    Write-Host "Downloaded $([math]::Round($download.Length / 1MB, 1)) MB."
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
