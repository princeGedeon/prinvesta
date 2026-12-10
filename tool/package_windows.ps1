param(
  [Parameter(Mandatory = $true)]
  [string]$Version,

  [string]$OutputDir = 'dist'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

if (Test-Path $OutputDir) {
  Remove-Item $OutputDir -Recurse -Force
}
New-Item -ItemType Directory -Force $OutputDir | Out-Null

# The MSIX must not be inside the Inno Setup payload.
Get-ChildItem 'build\windows\x64\runner\Release' -Filter '*.msix' -ErrorAction SilentlyContinue |
  Remove-Item -Force

Write-Host 'Building Windows release and Inno Setup installer...'
dart run inno_bundle:build --release
if ($LASTEXITCODE -ne 0) {
  throw 'La construction de l''installateur Inno Setup a échoué.'
}

$installer = Get-ChildItem 'build\windows\x64\installer\Release' -Filter '*Installer.exe' |
  Sort-Object LastWriteTime -Descending |
  Select-Object -First 1
if (-not $installer) {
  throw 'Installateur Inno Setup introuvable.'
}

$installerOut = Join-Path $OutputDir "Prinvesta-Setup-$Version.exe"
Copy-Item $installer.FullName $installerOut -Force

# A generated test certificate keeps the publisher identity coherent between
# the installer and the MSIX. It is not a replacement for a trusted CA.
$certificate = New-SelfSignedCertificate `
  -Type CodeSigningCert `
  -Subject 'CN=Prince Gedeon GUEDJE' `
  -FriendlyName "Prinvesta CI $Version" `
  -CertStoreLocation 'Cert:\CurrentUser\My' `
  -KeyExportPolicy Exportable `
  -KeyUsage DigitalSignature `
  -KeyLength 2048 `
  -HashAlgorithm sha256 `
  -NotAfter (Get-Date).AddYears(3)

$password = 'PrinvestaCI!'
$securePassword = ConvertTo-SecureString -String $password -Force -AsPlainText
$pfx = Join-Path ([System.IO.Path]::GetTempPath()) "prinvesta-$([guid]::NewGuid().ToString('N')).pfx"
$publicCertificate = Join-Path $OutputDir 'Prinvesta-Release-Test.cer'

Export-PfxCertificate -Cert $certificate -FilePath $pfx -Password $securePassword | Out-Null
Export-Certificate -Cert $certificate -FilePath $publicCertificate | Out-Null

$signtool = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin" `
  -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue |
  Where-Object { $_.FullName -match '\\x64\\' } |
  Sort-Object FullName -Descending |
  Select-Object -First 1 -ExpandProperty FullName

if ($signtool) {
  & $signtool sign /fd SHA256 /f $pfx /p $password `
    /tr 'http://timestamp.digicert.com' /td SHA256 $installerOut
  if ($LASTEXITCODE -ne 0) {
    & $signtool sign /fd SHA256 /f $pfx /p $password $installerOut
  }
  if ($LASTEXITCODE -ne 0) {
    throw 'La signature de l''installateur a échoué.'
  }
} else {
  Write-Warning 'signtool introuvable : l''installateur restera non signé.'
}

$msixBase = ($Version -split '-')[0]
if ($msixBase -notmatch '^\d+\.\d+\.\d+$') {
  throw "Version MSIX invalide : $Version"
}
$msixVersion = "$msixBase.0"

Write-Host 'Building MSIX with the same test certificate...'
Get-ChildItem 'build\windows\x64\runner\Release' -Filter '*.msix' -ErrorAction SilentlyContinue |
  Remove-Item -Force
dart run msix:create `
  --version $msixVersion `
  --output-name "Prinvesta-$Version-x64" `
  --certificate-path $pfx `
  --certificate-password $password `
  --install-certificate false
if ($LASTEXITCODE -ne 0) {
  throw 'La création du MSIX a échoué.'
}

$msix = Get-ChildItem 'build\windows\x64\runner\Release' -Filter '*.msix' |
  Sort-Object LastWriteTime -Descending |
  Select-Object -First 1
if (-not $msix) {
  throw 'Paquet MSIX introuvable.'
}
Copy-Item $msix.FullName (Join-Path $OutputDir "Prinvesta-$Version-x64.msix") -Force
Remove-Item $pfx -Force -ErrorAction SilentlyContinue

$files = Get-ChildItem $OutputDir -File |
  Where-Object { $_.Name -notmatch '^SHA256SUMS-' }
$sums = foreach ($file in $files) {
  $hash = (Get-FileHash $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
  "$hash  $($file.Name)"
}
$sums | Set-Content (Join-Path $OutputDir 'SHA256SUMS-windows.txt') -Encoding ascii

$readme = @"
Prinvesta $Version - Windows
================================

Contenu :
- Prinvesta-Setup-$Version.exe : installateur Inno Setup.
- Prinvesta-$Version-x64.msix : paquet MSIX.
- Prinvesta-Release-Test.cer : certificat public de test à installer pour
  faire confiance à l'éditeur sur cette machine.
- SHA256SUMS-windows.txt : empreintes SHA-256.

Les deux paquets sont signés avec un certificat de test auto-signé dont le
sujet est « CN=Prince Gedeon GUEDJE ». Windows affichera « Éditeur inconnu »
tant que Prinvesta-Release-Test.cer n'est pas approuvé. Pour une diffusion
publique, utilisez un certificat de signature de code délivré par une autorité
de certification reconnue.

L'installateur ne contient pas le MSIX : les deux fichiers sont indépendants.
"@
$readme | Set-Content (Join-Path $OutputDir 'LISEZMOI-Windows.txt') -Encoding utf8

Write-Host "Paquets Windows générés dans $OutputDir :"
Get-ChildItem $OutputDir -File | Format-Table Name, Length -AutoSize
