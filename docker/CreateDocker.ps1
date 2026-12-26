# 1. Tillad afvikling af lokale scripts og installer/opdater BcContainerHelper
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process -Force
Install-Module -Name BcContainerHelper -Force -AllowClobber
Import-Module BcContainerHelper

# 2. Konfigurer container-indstillinger
$containerName = "bc292"
$version       = "29.2"
$type          = "Sandbox"  # "OnPrem" 
$country       = "dk" # Brug "w1" for international version

$licenseFile   = "C:\WorkPrivate\License\7554642.bclicense" # <-- Ret til stien på din licensfil
$username      = "LAM"
$password      = "LAM"

# Tjek at licensfilen eksisterer, før containeren bygges
if (-not (Test-Path -Path $licenseFile)) {
    Write-Error "Licensfilen blev ikke fundet på stien: $licenseFile"
    exit
}

# Opret credentials
$securePassword = ConvertTo-SecureString -String $password -AsPlainText -Force
$credential     = New-Object System.Management.Automation.PSCredential($username, $securePassword)

# 3. Hent Artifact URL for Business Central 29.2 Sandbox
$artifactUrl = Get-BcArtifactUrl -type $type -country $country -version $version -select Latest

if (-not $artifactUrl) {
    Write-Error "Kunne ikke finde en artifact URL for version $version ($country)."
    exit
}

# 4. Opret og start Docker-containeren med din licensfil
New-BcContainer `
    -accept_eula `
    -containerName $containerName `
    -artifactUrl $artifactUrl `
    -licenseFile $licenseFile `
    -auth UserPassword `
    -Credential $credential `
    -updateHosts `
    -memoryLimit 8G `
    -assignPremiumPlan `
    -includeAL