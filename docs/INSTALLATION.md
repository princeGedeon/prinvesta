# Installation de Prinvesta 0.2.4

La page de téléchargement officielle est
<https://princegedeon.github.io/prinvesta/>. Les boutons pointent vers la
dernière release GitHub.

Le runner GitHub Actions signe automatiquement les paquets lorsqu'il trouve les
secrets de signature du dépôt. Sans ces secrets, il publie des paquets de test
clairement identifiés : certificat Windows auto-signé, signature ad hoc macOS
et clé de débogage Android.

## Windows

La release contient deux canaux distincts :

- `Prinvesta-Setup-0.2.4.exe` : installateur Inno Setup ;
- `Prinvesta-0.2.4-x64.msix` : paquet MSIX.

Un certificat public est joint à la release :

- `Prinvesta-Publisher.cer` lorsque `WINDOWS_PFX_BASE64` et
  `WINDOWS_PFX_PASSWORD` sont configurés : les deux paquets sont signés avec
  votre certificat de signature de code reconnu ;
- `Prinvesta-Release-Test.cer` sinon : certificat de test auto-signé
  `CN=Prince Gedeon GUEDJE`.

### Installateur `.exe`

Lancez le setup. Si le paquet est signé avec un certificat reconnu et approuvé
sur la machine, Windows installe normalement. Avec le certificat de test
uniquement, Windows affiche **Éditeur inconnu** : pour un usage personnel,
cliquez sur **Informations complémentaires**, puis **Exécuter quand même**.
Pour supprimer l'avertissement, approuvez d'abord le `.cer` joint ou utilisez
un certificat de signature de code reconnu.

### MSIX local

Le certificat public joint doit être approuvé avant le paquet. Dans un
PowerShell administrateur :

```powershell
Import-Certificate -FilePath .\Prinvesta-Release-Test.cer `
  -CertStoreLocation Cert:\LocalMachine\TrustedPeople

Add-AppxPackage -Path .\Prinvesta-0.2.4-x64.msix
```

Avec un certificat éditeur fourni par les secrets, remplacez le nom du fichier
par `Prinvesta-Publisher.cer`. Un certificat de test ne supprime pas
l'avertissement SmartScreen sur une autre machine.

### Microsoft Store

1. Créez une application dans
   [Microsoft Partner Center](https://partner.microsoft.com/dashboard) et
   réservez le nom **Prinvesta**.
2. Relevez **Identity Name**, **Publisher** et **Publisher display name**.
3. Recopiez-les exactement dans `msix_config` dans `pubspec.yaml`.
4. Générez le paquet Store :

   ```powershell
   dart run msix:create --store `
     --version 0.2.4.0 `
     --output-name Prinvesta-0.2.4-store
   ```

5. Ajoutez le MSIX à une soumission Partner Center, complétez la fiche Store,
   puis envoyez pour certification.

Le MSIX Store et l'installateur `.exe` sont deux canaux séparés. Pour chaque
nouvelle version, augmentez `msix_version` (par exemple `0.2.4.0`).

## macOS

Le runner détecte l'architecture réelle du binaire avec `lipo` et nomme les
fichiers en conséquence :

- `Prinvesta-0.2.4-macos-universal.dmg` et `.zip` pour Apple Silicon + Intel ;
- `Prinvesta-0.2.4-macos-arm64.dmg` et `.zip` pour Apple Silicon ;
- `Prinvesta-0.2.4-macos-x64.dmg` et `.zip` pour Intel.

### Installation recommandée

1. Ouvrez le fichier `.dmg` correspondant à votre Mac.
2. Double-cliquez sur **Installer Prinvesta.command**. Le script copie
   l'application dans **Applications** (ou `~/Applications` si le dossier
   système n'est pas modifiable), retire la quarantaine du seul dossier
   installé, puis lance Prinvesta. Si macOS demande une confirmation, faites un
   clic droit sur le script puis **Ouvrir**.
3. Lisez `LISEZMOI-macOS.txt` dans l'image disque : il indique l'architecture
   détectée et l'état exact de la signature.

Installation manuelle équivalente : glissez **Prinvesta** dans **Applications**,
puis au premier lancement faites un clic droit sur l'application et **Ouvrir**
si Gatekeeper affiche un avertissement.

### Signature et notarisation automatiques

Le script de paquetage conserve les droits `Release.entitlements` (bac à sable
et accès aux fichiers choisis par l'utilisateur) et ne remplace plus la
signature Xcode par un `codesign --deep --force` sans droits.

Si les secrets macOS sont présents, le runner importe le certificat
**Developer ID Application**, signe avec `--options runtime --timestamp`, puis
notarise et agrafe l'application et le `.dmg` avec `notarytool` et `stapler`.
Sans ces secrets, le paquet reste signé ad hoc et non notarié : c'est une build
de test, pas une diffusion publique. Une build signée Developer ID mais sans
secrets de notarisation reste elle aussi signalée dans le `LISEZMOI`.

Pour construire localement sur un Mac :

```bash
flutter build macos --release
bash tool/package_macos.sh 0.2.4
```

## Linux

```bash
tar -xzf Prinvesta-0.2.4-linux-x64.tar.gz
cd Prinvesta
./Prinvesta
```

Prérequis : GTK 3, `libsecret` et un environnement de bureau compatible.
L'archive n'est pas signée.

## Android

Installez `Prinvesta-0.2.4.apk` après avoir autorisé les sources inconnues.
Si les secrets Android sont configurés, l'APK est signé avec votre keystore de
release ; sinon il utilise la clé de débogage Flutter et convient aux tests ou
à une installation personnelle, pas au Play Store.

La synchronisation en arrière-plan utilise WorkManager. Android peut retarder
la tâche selon l'optimisation de la batterie ; les échéances sont rattrapées à
la prochaine exécution.

## Secrets de signature du runner

Tous les secrets sont facultatifs et se configurent dans
**Settings → Secrets and variables → Actions** du dépôt GitHub.

| Plateforme | Secrets | Effet |
| --- | --- | --- |
| Windows | `WINDOWS_PFX_BASE64`, `WINDOWS_PFX_PASSWORD` | Signe l’installateur et le MSIX avec le PFX fourni ; sinon certificat de test auto-signé |
| macOS | `MACOS_CERTIFICATE_P12`, `MACOS_CERTIFICATE_PASSWORD`, `MACOS_TEAM_ID`, `MACOS_KEYCHAIN_PASSWORD` (facultatif), `MACOS_NOTARY_APPLE_ID`, `MACOS_NOTARY_PASSWORD` | Importe le Developer ID, signe avec les droits, notarise et agrafe ; sinon signature ad hoc |
| Android | `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Signe l’APK de release ; sinon clé de débogage |

`MACOS_NOTARY_TEAM_ID` peut remplacer `MACOS_TEAM_ID` pour la notarisation si
nécessaire. Les valeurs encodées en base64 doivent l’être sans retour à la ligne
(`base64 -w0` ou `[Convert]::ToBase64String(...)`). Aucun keystore, certificat
privé ou mot de passe n’est stocké dans le dépôt.

Le runner construit Windows, Linux, macOS et Android, vérifie les architectures
et signatures disponibles, puis joint les fichiers et leurs empreintes
`SHA256SUMS-*.txt` à la release du tag.

## Vérifier l'intégrité

Chaque release contient des fichiers `SHA256SUMS-*.txt`. Sur Windows :

```powershell
Get-FileHash .\Prinvesta-Setup-0.2.4.exe -Algorithm SHA256
```

Sur macOS ou Linux :

```bash
shasum -a 256 Prinvesta-0.2.4-macos-universal.dmg
sha256sum Prinvesta-0.2.4-linux-x64.tar.gz
```
