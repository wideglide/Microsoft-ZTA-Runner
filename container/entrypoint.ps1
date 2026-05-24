Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

function Get-RequiredEnvironmentValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    $value = [Environment]::GetEnvironmentVariable($Name)
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "Required environment variable '$Name' is not set."
    }

    return $value
}

function Get-OptionalEnvironmentValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [string]$Default = ""
    )

    $value = [Environment]::GetEnvironmentVariable($Name)
    if ([string]::IsNullOrWhiteSpace($value)) {
        return $Default
    }

    return $value
}

function Write-RunnerMessage {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [ValidateSet("INFO", "WARN", "ERROR")]
        [string]$Level = "INFO"
    )

    $timestamp = (Get-Date).ToUniversalTime().ToString("s")
    Write-Host "[$timestamp][$Level] $Message"
}

function Invoke-WithoutStrictMode {
    param(
        [Parameter(Mandatory = $true)]
        [scriptblock]$ScriptBlock
    )

    # ZeroTrustAssessment 2.2.0 reads a missing manifest property during dependency
    # initialization. Keep strict mode for this script, but isolate third-party
    # module execution in a child scope where that access resolves to $null.
    & {
        Set-StrictMode -Off
        & $ScriptBlock
    }
}

function Get-AciManagedIdentityToken {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Resource,

        [Parameter(Mandatory = $true)]
        [string]$PrincipalId
    )

    $identityEndpoint = Get-RequiredEnvironmentValue -Name "IDENTITY_ENDPOINT"
    $identityHeader = Get-RequiredEnvironmentValue -Name "IDENTITY_HEADER"

    $separator = if ($identityEndpoint.Contains("?")) { "&" } else { "?" }
    $tokenRequestUri = "{0}{1}resource={2}&principalId={3}" -f
        $identityEndpoint,
        $separator,
        [uri]::EscapeDataString($Resource),
        [uri]::EscapeDataString($PrincipalId)

    $response = Invoke-RestMethod `
        -Method Get `
        -Uri $tokenRequestUri `
        -Headers @{ secret = $identityHeader }

    if ([string]::IsNullOrWhiteSpace($response.access_token)) {
        throw "Managed identity token request for '$Resource' did not return an access token."
    }

    return $response.access_token
}

function Get-KeyVaultSecretValue {
    param(
        [Parameter(Mandatory = $true)]
        [string]$VaultName,

        [Parameter(Mandatory = $true)]
        [string]$SecretName,

        [Parameter(Mandatory = $true)]
        [string]$AccessToken
    )

    $secretUri = "https://{0}.vault.azure.net/secrets/{1}?api-version=7.4" -f $VaultName, $SecretName
    $response = Invoke-RestMethod `
        -Method Get `
        -Uri $secretUri `
        -Headers @{ Authorization = "Bearer $AccessToken" }

    if ([string]::IsNullOrWhiteSpace($response.value)) {
        throw "Key Vault secret '$SecretName' in vault '$VaultName' returned an empty value."
    }

    return $response.value
}

function Import-AssessmentCertificate {
    param(
        [Parameter(Mandatory = $true)]
        [string]$PfxBase64,

        [Parameter(Mandatory = $true)]
        [string]$DestinationDirectory,

        [string]$Password = ""
    )

    $pfxPath = Join-Path $DestinationDirectory "assessment-certificate.pfx"
    [System.IO.File]::WriteAllBytes($pfxPath, [Convert]::FromBase64String($PfxBase64))

    $importParams = @{
        FilePath          = $pfxPath
        CertStoreLocation = "Cert:\CurrentUser\My"
        Exportable        = $true
    }

    if (-not [string]::IsNullOrWhiteSpace($Password)) {
        $importParams.Password = ConvertTo-SecureString -String $Password -AsPlainText -Force
    }

    $imported = Import-PfxCertificate @importParams

    if (-not $imported) {
        throw "Import-PfxCertificate did not return a certificate object."
    }

    return $imported | Sort-Object NotAfter -Descending | Select-Object -First 1
}

function Upload-BlobFile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$StorageAccountName,

        [Parameter(Mandatory = $true)]
        [string]$ContainerName,

        [Parameter(Mandatory = $true)]
        [string]$BlobName,

        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter(Mandatory = $true)]
        [string]$AccessToken
    )

    $uploadUri = "https://{0}.blob.core.windows.net/{1}/{2}" -f
        $StorageAccountName,
        $ContainerName,
        $BlobName.Replace("\\", "/")

    Invoke-WebRequest `
        -Method Put `
        -Uri $uploadUri `
        -InFile $FilePath `
        -ContentType "application/octet-stream" `
        -Headers @{
            Authorization   = "Bearer $AccessToken"
            "x-ms-blob-type" = "BlockBlob"
            "x-ms-date"      = (Get-Date).ToUniversalTime().ToString("R")
            "x-ms-version"   = "2023-11-03"
        } | Out-Null
}

function Get-LatestHtmlReport {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RunDirectory
    )

    $report = Get-ChildItem -Path $RunDirectory -Filter "*.html" -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTimeUtc -Descending |
        Select-Object -First 1

    return $report
}

$tenantId = $null
$clientId = $null
$managedIdentityPrincipalId = $null
$vaultName = $null
$certificateSecretName = $null
$storageAccountName = $null
$storageContainerName = $null

$blobPrefix = ""
$pillar = "All"
$days = 30
$testIdsRaw = ""
$supportedConfigPath = "C:\app\assessment-config\supported-assessment.json"
$certificatePassword = ""

$runId = $null
$runRoot = $null
$runZtaVersion = $null
$transcriptPath = $null
$transcriptStarted = $false

try {
    Write-RunnerMessage -Message "Starting Zero Trust Assessment runner."

    $tenantId = Get-RequiredEnvironmentValue -Name "AZURE_TENANT_ID"
    $clientId = Get-RequiredEnvironmentValue -Name "AZURE_CLIENT_ID"
    $managedIdentityPrincipalId = Get-RequiredEnvironmentValue -Name "RUNNER_MANAGED_IDENTITY_PRINCIPAL_ID"
    $vaultName = Get-RequiredEnvironmentValue -Name "CERTIFICATE_VAULT_NAME"
    $certificateSecretName = Get-RequiredEnvironmentValue -Name "CERTIFICATE_SECRET_NAME"
    $storageAccountName = Get-RequiredEnvironmentValue -Name "RESULTS_STORAGE_ACCOUNT_NAME"
    $storageContainerName = Get-RequiredEnvironmentValue -Name "RESULTS_STORAGE_CONTAINER_NAME"

    $blobPrefix = Get-OptionalEnvironmentValue -Name "RESULTS_BLOB_PREFIX" -Default ""
    $pillar = Get-OptionalEnvironmentValue -Name "ZTA_PILLAR" -Default "All"
    $days = [int](Get-OptionalEnvironmentValue -Name "ZTA_DAYS" -Default "30")
    $testIdsRaw = Get-OptionalEnvironmentValue -Name "ZTA_TEST_IDS" -Default ""
    $supportedConfigPath = Get-OptionalEnvironmentValue -Name "ZTA_SUPPORTED_CONFIG_PATH" -Default "C:\app\assessment-config\supported-assessment.json"
    $certificatePassword = Get-OptionalEnvironmentValue -Name "CERTIFICATE_PASSWORD" -Default ""

    $runId = (Get-Date).ToUniversalTime().ToString("yyyyMMddTHHmmssZ")
    $runRoot = Join-Path "C:\app\artifacts" $runId
    $null = New-Item -Path $runRoot -ItemType Directory -Force

    $transcriptPath = Join-Path "C:\app\artifacts" "runner.log"
    try {
        Start-Transcript -Path $transcriptPath -Force | Out-Null
        $transcriptStarted = $true
    }
    catch {
        Write-RunnerMessage -Level "WARN" -Message "Failed to start transcript logging."
    }

    if ([string]::IsNullOrWhiteSpace($blobPrefix)) {
        $blobPrefix = "zta-results/{0}" -f (Get-Date).ToUniversalTime().ToString("yyyy/MM/dd")
    }

    if (Test-Path $supportedConfigPath) {
        $supportedConfig = Get-Content -Path $supportedConfigPath -Raw | ConvertFrom-Json
        $supportedPillars = @($supportedConfig.supportedPillars)
        if ($supportedPillars.Count -gt 0 -and $supportedPillars -notcontains $pillar) {
            throw "Requested pillar '$pillar' is outside the supported unattended scope: $($supportedPillars -join ', ')."
        }
    }

    $keyVaultToken = Get-AciManagedIdentityToken -Resource "https://vault.azure.net" -PrincipalId $managedIdentityPrincipalId
    $pfxBase64 = Get-KeyVaultSecretValue -VaultName $vaultName -SecretName $certificateSecretName -AccessToken $keyVaultToken
    $certificate = Import-AssessmentCertificate -PfxBase64 $pfxBase64 -DestinationDirectory $runRoot -Password $certificatePassword

    Write-RunnerMessage -Message ("Imported certificate thumbprint {0}." -f $certificate.Thumbprint)

    Invoke-WithoutStrictMode {
        Import-Module ZeroTrustAssessment -ErrorAction Stop
    }

    $connectParams = @{
        ClientId    = $clientId
        TenantId    = $tenantId
        Certificate = $certificate
        Service     = @('Graph', 'Azure', 'AipService', 'ExchangeOnline', 'SecurityCompliance', 'SharePointOnline')
    }

    Invoke-WithoutStrictMode {
        Connect-ZtAssessment @connectParams
    }

    $invokeParams = @{
        Path             = $runRoot
        Pillar           = $pillar
        Days             = $days
        DisableTelemetry = $true
        NoBrowser        = $true
    }

    if (-not [string]::IsNullOrWhiteSpace($testIdsRaw)) {
        $invokeParams.Tests = $testIdsRaw.Split(",", [System.StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { $_.Trim() }
    }

    Invoke-WithoutStrictMode {
        Invoke-ZtAssessment @invokeParams
    }

    $runZtaVersion = (Get-Command -Name "Invoke-ZtAssessment").Module.Version.ToString()
    $jsonReportPath = Join-Path $runRoot "zt-export\ZeroTrustAssessmentReport.json"
    $htmlReport = Get-LatestHtmlReport -RunDirectory $runRoot

    $metadataPath = Join-Path $runRoot "run-metadata.json"
    [pscustomobject]@{
        runId          = $runId
        ztaVersion     = $runZtaVersion
        tenantId       = $tenantId
        clientId       = $clientId
        pillar         = $pillar
        days           = $days
        resultsPrefix  = $blobPrefix
        executedAtUtc  = (Get-Date).ToUniversalTime().ToString("o")
        supportedScope = $supportedConfigPath
    } | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding utf8

    $bundleSources = @($metadataPath)
    if (Test-Path $jsonReportPath) {
        $bundleSources += $jsonReportPath
    }
    if ($htmlReport) {
        $bundleSources += $htmlReport.FullName
    }

    $logsDirectory = Join-Path $runRoot "zt-export\logs"
    if (Test-Path $logsDirectory) {
        $bundleSources += $logsDirectory
    }

    $bundlePath = Join-Path $runRoot "assessment-artifacts.zip"
    Compress-Archive -Path $bundleSources -DestinationPath $bundlePath -Force

    $storageToken = Get-AciManagedIdentityToken -Resource "https://storage.azure.com/" -PrincipalId $managedIdentityPrincipalId

    Upload-BlobFile -StorageAccountName $storageAccountName -ContainerName $storageContainerName -BlobName "$blobPrefix/run-metadata.json" -FilePath $metadataPath -AccessToken $storageToken
    Upload-BlobFile -StorageAccountName $storageAccountName -ContainerName $storageContainerName -BlobName "$blobPrefix/assessment-artifacts.zip" -FilePath $bundlePath -AccessToken $storageToken

    if (Test-Path $jsonReportPath) {
        Upload-BlobFile -StorageAccountName $storageAccountName -ContainerName $storageContainerName -BlobName "$blobPrefix/ZeroTrustAssessmentReport.json" -FilePath $jsonReportPath -AccessToken $storageToken
    }

    if ($htmlReport) {
        Upload-BlobFile -StorageAccountName $storageAccountName -ContainerName $storageContainerName -BlobName "$blobPrefix/$($htmlReport.Name)" -FilePath $htmlReport.FullName -AccessToken $storageToken
    }

    Write-RunnerMessage -Message "Assessment completed successfully."
}
catch {
    Write-RunnerMessage -Level "ERROR" -Message $_
    Start-Sleep -Seconds 1800
    throw
}
finally {
    try {
        if (Get-Command -Name "Disconnect-ZtAssessment" -ErrorAction SilentlyContinue) {
            Invoke-WithoutStrictMode {
                Disconnect-ZtAssessment -IncludeCleanup
            }
        }
    }
    catch {
        Write-RunnerMessage -Level "WARN" -Message "Disconnect-ZtAssessment failed during cleanup."
    }

    if ($transcriptStarted) {
        try {
            Stop-Transcript | Out-Null
        }
        catch {
        }
    }

    if (
        $transcriptPath -and
        (Test-Path $transcriptPath) -and
        -not [string]::IsNullOrWhiteSpace($managedIdentityPrincipalId) -and
        -not [string]::IsNullOrWhiteSpace($storageAccountName) -and
        -not [string]::IsNullOrWhiteSpace($storageContainerName)
    ) {
        try {
            $storageToken = Get-AciManagedIdentityToken -Resource "https://storage.azure.com/" -PrincipalId $managedIdentityPrincipalId
            Upload-BlobFile -StorageAccountName $storageAccountName -ContainerName $storageContainerName -BlobName "$blobPrefix/runner.log" -FilePath $transcriptPath -AccessToken $storageToken
        }
        catch {
            Write-RunnerMessage -Level "WARN" -Message "Failed to upload runner transcript during cleanup."
        }
    }
}
