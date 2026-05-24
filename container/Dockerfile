# escape=`
ARG POWERSHELL_IMAGE_TAG=7.4-windowsservercore-ltsc2022
FROM mcr.microsoft.com/powershell:${POWERSHELL_IMAGE_TAG}

SHELL ["pwsh", "-NoLogo", "-Command"]

WORKDIR C:\app

RUN $ErrorActionPreference = 'Stop'; `
    $installerPath = 'C:\vc_redist.x64.exe'; `
    try { `
        Invoke-WebRequest -Uri 'https://aka.ms/vs/17/release/vc_redist.x64.exe' -OutFile $installerPath; `
        $process = Start-Process -FilePath $installerPath -ArgumentList '/install', '/quiet', '/norestart' -Wait -PassThru; `
        if ($process.ExitCode -notin 0, 1638, 3010) { throw "vc_redist installation failed with exit code $($process.ExitCode)." } `
    } finally { `
        if (Test-Path $installerPath) { Remove-Item $installerPath -Force } `
    }

ARG ZTA_VERSION=2.2.58-preview
ARG ALLOW_PRERELEASE=false

RUN if ($env:ALLOW_PRERELEASE -eq 'true') { `
        $pr = @{ Prerelease = $true; Version = $env:ZTA_VERSION } `
    } else { `
        $pr = @{} `
    }; `
    Set-PSRepository -Name PSGallery -InstallationPolicy Trusted; `
    Install-PSResource -Name ZeroTrustAssessment -Scope AllUsers -TrustRepository -AcceptLicense @pr; `
    Install-PSResource -Name Az.Accounts -Scope AllUsers -TrustRepository -AcceptLicense; `
    Import-Module ZeroTrustAssessment; `
    Get-Command Connect-ZtAssessment | Out-Null; `
    Get-Module -Name ZeroTrustAssessment | Select Name, Version, PreRelease

COPY entrypoint.ps1 C:\app\entrypoint.ps1
COPY assessment-config\supported-assessment.json C:\app\assessment-config\supported-assessment.json

ENTRYPOINT ["pwsh", "-NoLogo", "-File", "C:\\app\\entrypoint.ps1"]
