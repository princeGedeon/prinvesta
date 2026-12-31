# Installation de Prinvesta 0.2.3

La page de téléchargement officielle est
<https://princegedeon.github.io/prinvesta/>. Les boutons pointent vers la
dernière release GitHub.

## Windows

La release contient deux canaux distincts :

- `Prinvesta-Setup-0.2.3.exe` : installateur Inno Setup ;
- `Prinvesta-0.2.3-x64.msix` : paquet MSIX signé avec le certificat de test.

### Installateur `.exe`

Lancez le setup. Windows peut afficher **Éditeur inconnu** tant que le
certificat de test n'est pas approuvé. Pour un usage personnel, cliquez sur
**Informations complémentaires**, puis **Exécuter quand même**.

### MSIX local

Le certificat `Prinvesta-Release-Test.cer` doit être approuvé avant le paquet.
Dans un PowerShell administrateur :

```powershell
Import-Certificate -FilePath .\Prinvesta-Release-Test.cer `
  -CertStoreLocation Cert:\LocalMachine\TrustedPeople

Add-AppxPackage -Path .\Prinvesta-0.2.3-x64.msix
```

Pour une diffusion publique hors Store, utilisez un certificat de signature de
code reconnu. Le certificat de test ne supprime pas l'avertissement SmartScreen
sur une autre machine.

### Microsoft Store

1. Créez une application dans
   [Microsoft Partner Center](https://partner.microsoft.com/dashboard) et
   réservez le nom **Prinvesta**.
2. Relevez **Identity Name**, **Publisher** et **Publisher display name**.
3. Recopiez-les exactement dans `msix_config` dans `pubspec.yaml`.
4. Générez le paquet Store :

   ```powershell
   dart run msix:create --store `
     --version 0.2.3.0 `
     --output-name Prinvesta-0.2.3-store
   ```

5. Ajoutez le MSIX à une soumission Partner Center, complétez la fiche Store,
   puis envoyez pour certification.

Le MSIX Store et l'installateur `.exe` sont deux canaux séparés. Pour chaque
nouvelle version, augmentez `msix_version` (par exemple `0.2.4.0`).

## macOS

1. Ouvrez `Prinvesta-0.2.3-macos-arm64.dmg`.
2. Glissez **Prinvesta** dans **Applications**.
3. Au premier lancement, faites un clic droit sur l'application puis
   **Ouvrir** si Gatekeeper affiche un avertissement.

Le paquet CI est signé ad hoc, pas notarié. Le runner GitHub actuel produit
une version **arm64** pour Apple Silicon. Sur un Mac Intel, construisez
localement avec `flutter build macos --release`. Pour une diffusion publique,
signez avec un certificat **Developer ID Application**, notarisez avec
`notarytool`, puis agrafez le ticket avec `xcrun stapler staple`.

## Linux

```bash
tar -xzf Prinvesta-0.2.3-linux-x64.tar.gz
cd Prinvesta
./Prinvesta
```

Prérequis : GTK 3, `libsecret` et un environnement de bureau compatible.
L'archive n'est pas signée.

## Android

Installez `Prinvesta-0.2.3.apk` après avoir autorisé les sources inconnues.
L'APK est signé avec la clé de débogage Flutter : il convient aux tests et à
une installation personnelle, pas au Play Store.

La synchronisation en arrière-plan utilise WorkManager. Android peut retarder
la tâche selon l'optimisation de la batterie ; les échéances sont rattrapées à
la prochaine exécution.

## Vérifier l'intégrité

Chaque release contient des fichiers `SHA256SUMS-*.txt`. Sur Windows :

```powershell
Get-FileHash .\Prinvesta-Setup-0.2.3.exe -Algorithm SHA256
```

Sur macOS ou Linux :

```bash
shasum -a 256 Prinvesta-0.2.3-macos-arm64.dmg
sha256sum Prinvesta-0.2.3-linux-x64.tar.gz
```

