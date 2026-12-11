# Prinvesta

Application Flutter de finances personnelles privées : budgets, engagements,
dîme et dons, comptes bancaires multiples, devises et planification.

Version actuelle : **0.2.0**.

## Nouveautés 0.2.0

- Trois dispositions de navigation sur ordinateur : **barre du haut**,
  **sidebar compacte** et **sidebar repliable** (par défaut).
- Mode **Simple** (par défaut) ou **Avancé** : les outils avancés restent
  regroupés dans **Plus** sans encombrer l’accueil.
- Thème **Système / Clair / Sombre** avec une palette centralisée.
- Planification avec trois traitements par échéance : **Manuel**,
  **Automatique** et **Notification seulement**.
- Comptabilisation automatique idempotente : une échéance ne peut jamais être
  comptée deux fois, même si l’application et le worker Android s’exécutent
  en même temps.
- Synchronisation Android en arrière-plan via **WorkManager** ; sur Windows,
  rattrapage à l’ouverture et au retour dans l’application.
- Notifications de planification avec heure, préavis, son et vibration
  réglables, plus une cloche de rappels dans l’en-tête.
- Le MSIX Windows reste produit et documenté pour l’installation locale et
  pour une publication sur le Microsoft Store.

## Devises et comptes

- Chaque compte possède sa propre devise : **FCFA**, **euro** ou **dollar**.
- Les comptes peuvent être rattachés à une banque (Société Générale,
  Boursorama, BNP Paribas, Crédit Agricole, Revolut, N26), à un service
  Mobile Money (Orange Money, MTN MoMo, Moov Money, Wave) ou à une caisse
  d'espèces / épargne.
- Les totaux sont calculés dans l’unité de base FCFA, puis affichés dans la
  devise principale choisie (EUR par défaut).

## Profils, session et biométrie

- Les profils restent stockés localement dans le dossier de support de
  l'application (`Prinvesta/profiles.json` et bases SQLite chiffrées).
- Une copie de secours du manifeste (`profiles.json.bak`) est maintenue pour
  résister à une écriture interrompue.
- L'option **Rester connecté** enregistre une session dans le coffre sécurisé
  du système. À la réouverture, le profil est retrouvé sans recréer de profil.
  La désactiver exige à nouveau le mot de passe et réactive le verrouillage
  après 10 minutes d'inactivité.
- Le déverrouillage biométrique utilise l'empreinte ou le visage
  (`local_auth`), avec le mot de passe comme secours. Sur Windows, cela passe
  par Windows Hello.
- **Se déconnecter** efface la session enregistrée ; les données du profil
  restent sur l'appareil.
- Une sauvegarde chiffrée `.prinvesta` peut être restaurée depuis l'écran de
  déverrouillage, même si le profil d'origine n'est plus listé.
- La synchronisation Android en arrière-plan utilise la clé de session
  enregistrée. Sans session enregistrée, elle ne peut pas ouvrir le profil :
  aucun écran ni aucune donnée n’est exposé.

## Navigation et apparence

- Sur mobile : **Accueil**, **Opérations**, **Planifier** et **Plus**.
- Sur ordinateur, le menu latéral ne contient que **Accueil**, **Journal**,
  **Planification**, **Comptes** et **Plus**. Le reste est dans **Plus**.
- **Paramètres → Apparence** permet de choisir :
  - le thème **Système**, **Clair** ou **Sombre** ;
  - la disposition **Barre du haut**, **Sidebar compacte** ou **Sidebar
    repliable** ;
  - le **mode simple** ou **avancé**.
- La cloche de l’en-tête ouvre les rappels et les échéances à traiter.

## Expérience mobile

- Accueil simplifié : disponible, revenus, dépenses, ajout rapide
  **Revenu / Charge / Autre**, transfert, épargne et don.
- Les outils avancés (budgets, charges fixes, engagements, rappels, imports)
  sont regroupés dans **Plus**.
- La fiche d'une opération s'ouvre en bas d'écran avec les détails, la
  modification, la suppression et le lien vers une fiche d'engagement.
- Le formulaire d'ajout utilise tout l'écran sur mobile, choisit la rubrique
  dans une grille colorée et regroupe les options facultatives dans une feuille
  « Options ».
- La devise principale est modifiable depuis le tableau de bord et les
  paramètres ; elle sert aux totaux et aux nouveaux comptes sans changer la
  devise de chaque compte existant.

## Planification et automatisation

- Un revenu, une charge ou un projet peut être planifié **sans entrer dans le
  solde** : la planification reste une intention, séparée du journal.
- Une planification peut être ponctuelle ou mensuelle. Le jour choisi est
  conservé chaque mois et une date de fin facultative arrête la répétition.
- Chaque planification choisit son traitement :
  - **Manuel** : vous vérifiez puis cliquez sur **Comptabiliser**.
  - **Automatique** : l’opération est créée dès que l’échéance est arrivée.
  - **Notification seulement** : Prinvesta vous prévient, sans jamais créer
    d’écriture automatiquement.
- Le tableau de bord affiche une carte des échéances à traiter et la projection
  du mois sans confondre planifié et réalisé.
- **Synchroniser** dans Planification comptabilise immédiatement les
  échéances automatiques arrivées à terme.
- La comptabilisation automatique est sûre :
  - chaque échéance reçoit un identifiant déterministe
    `plan-<plan>-<échéance>` ;
  - les échéances déjà confirmées sont ignorées ;
  - les anciens mois oubliés sont rattrapés ;
  - une panne entre l’écriture et la sauvegarde ne crée pas de doublon au
    prochain passage.
- Sur **Android**, un worker WorkManager toutes les six heures environ
  comptabilise les échéances automatiques, même application fermée. Android
  peut retarder la tâche selon l’optimisation de la batterie.
- Sur **Windows et macOS**, l’application ne peut pas s’exécuter quand elle est
  fermée : le rattrapage se fait à l’ouverture, au retour dans l’application et
  via **Synchroniser**. Une notification interne confirme les échéances
  comptées.
- Les planifications sont incluses dans les sauvegardes et dans l’onglet
  **Planification** de l’export Excel.

## Notifications

- **Paramètres → Rappels privés** permet d’activer les notifications, l’heure,
  le préavis, le son et la vibration.
- **Paramètres → Planification et son** permet de choisir le mode par défaut,
  la synchronisation Android en arrière-plan et les préférences de son.
- Android programme les rappels et les échéances ; macOS utilise également les
  notifications système. Windows et Linux affichent les échéances dans
  l’application et le centre de rappels.
- Une notification de test est disponible depuis les paramètres.

## Vérifications

```powershell
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
flutter build linux --release
flutter build macos --release
```

Pour l'installateur Windows et le MSIX avec le certificat de test :

```powershell
./tool/package_windows.ps1 -Version 0.2.0
```

Pour l'archive Linux :

```bash
bash tool/package_linux.sh 0.2.0
```

Pour l'application macOS (archive `.zip` + image `.dmg`) :

```bash
bash tool/package_macos.sh 0.2.0
```

## macOS

- La plateforme macOS est générée avec un bundle
  `com.princegedeon.prinvesta`, l’icône Prinvesta et les droits Keychain
  nécessaires au stockage sécurisé de la session.
- `tool/package_macos.sh` produit `Prinvesta-0.2.0-macos-x64.zip` (ou
  `arm64`) et un `.dmg` avec le raccourci Applications.
- La CI construit macOS sur `macos-latest` lors d’un tag `v*` ou d’un
  lancement manuel. Comme le runner standard est Intel, le paquet est en
  `x64` ; Apple Silicon le lance via Rosetta 2.
- Le paquet CI est signé ad hoc, pas notarié. Pour une diffusion publique,
  signez avec un certificat **Developer ID Application** et notarisez avec
  `notarytool`, puis agrafez le ticket avec `xcrun stapler staple`.

## MSIX : installation locale et Microsoft Store

Le projet conserve la génération MSIX. Deux cas différents :

### 1. Installer le MSIX sur votre PC (hors Store)

Le workflow produit :

- `Prinvesta-Setup-0.2.0.exe` : installateur Inno Setup ;
- `Prinvesta-0.2.0-x64.msix` : paquet MSIX signé avec le certificat de test ;
- `Prinvesta-Release-Test.cer` : certificat public de test.

Pour faire confiance au paquet de test, installez d’abord le certificat dans
**Autorités de certification racines de confiance** ou **Personnes de
confiance** de l’ordinateur, puis installez le MSIX :

```powershell
# À exécuter dans un PowerShell en administrateur pour le certificat.
Import-Certificate -FilePath .\Prinvesta-Release-Test.cer `
  -CertStoreLocation Cert:\LocalMachine\TrustedPeople

Add-AppxPackage -Path .\Prinvesta-0.2.0-x64.msix
```

Le certificat de test ne remplace pas un certificat public : Windows peut
afficher « Éditeur inconnu » tant qu’il n’est pas approuvé. Pour une diffusion
publique hors Store, utilisez un certificat de signature de code délivré par
une autorité de certification reconnue.

### 2. Publier sur le Microsoft Store

La publication Store demande un compte **Microsoft Partner Center** et un nom
d’application réservé. Les valeurs du manifeste MSIX doivent correspondre
exactement à celles du tableau de bord Partner Center :

| Champ Partner Center | Champ `pubspec.yaml` | Exemple |
| --- | --- | --- |
| Nom du package / Identity Name | `msix_config.identity_name` | `PrinceGedeon.Prinvesta` |
| Éditeur / Publisher | `msix_config.publisher` | `CN=...` fourni par Partner Center |
| Nom d’affichage de l’éditeur | `msix_config.publisher_display_name` | `Prince Gedeon GUEDJE` |
| Version du package | `msix_config.msix_version` | `0.2.0.0` |

Étapes :

1. Créez ou connectez-vous à un compte **Microsoft Partner Center**
   (<https://partner.microsoft.com/dashboard>).
2. Créez une nouvelle application Windows/MSIX, réservez le nom **Prinvesta**
   et notez les valeurs **Identity Name**, **Publisher** et **Publisher
   display name** affichées dans **Product identity**.
3. Recopiez ces valeurs dans `msix_config` dans `pubspec.yaml`. Le champ
   `publisher` doit être le `CN=...` exact du Store, pas le certificat de test.
4. Générez un paquet destiné au Store. Le mode `--store` signe le paquet pour
   la soumission et n’utilise pas le certificat auto-signé local :

   ```powershell
   dart run msix:create --store `
     --version 0.2.0.0 `
     --output-name Prinvesta-0.2.0-store
   ```

   Le fichier produit se trouve dans `build/windows/x64/runner/Release/`.
   Vous pouvez aussi ajouter `store: true` dans `msix_config` et lancer
   `dart run msix:create`.

5. Dans Partner Center, ouvrez la soumission, ajoutez le paquet MSIX, complétez
   la fiche du Store (description, captures, catégorie, pays, prix), puis
   soumettez pour certification.
6. Après validation, le Store signe et distribue le paquet. Les utilisateurs
   l’installent depuis la fiche Microsoft Store ; les mises à jour passent par
   le Store.

Pour chaque nouvelle version Store, augmentez `msix_version` (par exemple
`0.2.1.0`) : le Store refuse un numéro déjà publié.

> Le MSIX Store et l’installateur Inno Setup sont deux canaux distincts. Le
> Store n’installe pas l’`.exe` Inno Setup et l’installateur local n’installe
> pas le MSIX. Les deux peuvent coexister sur une machine de test, mais il
> vaut mieux désinstaller l’un avant de tester l’autre.

## GitHub Actions et releases

Le workflow `.github/workflows/prinvesta.yml` :

- vérifie le formatage, l'analyse statique et les tests sur chaque push ou
  pull request ;
- construit l'installateur Windows et le MSIX sur `windows-latest` ;
- construit l'archive Linux x64 sur `ubuntu-24.04` ;
- construit l'application macOS `.zip` + `.dmg` sur `macos-latest` ;
- construit l'APK Android release sur un tag `v*` ou un lancement manuel ;
- publie une GitHub Release sur un tag `v*`, avec les paquets Windows et Linux
  puis l'APK Android.

Pour publier une version :

```powershell
# Mettre à jour version: dans pubspec.yaml, puis :
git add .
git commit -m "Prinvesta 0.2.0"
git tag v0.2.0
git push origin main --tags
```

Le workflow peut aussi être lancé depuis l'onglet **Actions** de GitHub. Les
artefacts restent téléchargeables même sans créer de tag.

## Page de téléchargement GitHub Pages

La page officielle se trouve dans `docs/index.html` (Tailwind CDN, responsive,
thème sombre). Elle interroge l’API GitHub et met automatiquement à jour les
boutons vers la dernière release :

- installateur Windows `.exe` ;
- paquet Windows `.msix` ;
- image macOS `.dmg` (ou archive `.zip`) ;
- archive Linux `.tar.gz` ;
- APK Android.

Le workflow `.github/workflows/pages.yml` déploie `docs/` à chaque push sur
`main`. Pour l’activer la première fois :

1. Ouvrir **Settings → Pages** du dépôt GitHub.
2. Choisir **Source : GitHub Actions**.
3. Lancer le workflow **Deploy Prinvesta page** (ou pousser une modification
   dans `docs/`).

URL attendue : <https://princegedeon.github.io/prinvesta/>.

Si aucun asset n’est encore publié, les boutons ouvrent la page
`/releases/latest` au lieu de pointer vers un fichier inexistant.

L'installateur et le MSIX de test sont signés avec un certificat auto-signé au
nom de **Prince Gedeon GUEDJE**. Installez `Prinvesta-Release-Test.cer` pour
éviter l'avertissement « Éditeur inconnu ». Pour une diffusion publique,
utilisez un certificat de signature de code délivré par une autorité reconnue
ou passez par le Microsoft Store. L'archive Linux n'est pas signée : elle
contient le bundle Flutter et se lance avec `./Prinvesta/Prinvesta` (GTK 3 et
libsecret requis). L'APK est signé avec la clé de débogage Flutter : il
convient aux tests et à une installation personnelle, pas au Play Store.

Le dépôt contient les plateformes Windows, Linux, macOS et Android. Le dossier
`macos/` est désormais présent ; la CI produit un paquet macOS non notarié.

`windows/CMakeLists.txt` définit
`_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` car
`local_auth_windows` utilise encore `/await` avec les en-têtes coroutine
expérimentaux de MSVC.
