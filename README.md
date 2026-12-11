# Prinvesta

Application Flutter de finances personnelles privées : budgets, engagements,
dîme et dons, comptes bancaires multiples et devises.

## Devises et comptes

- Chaque compte possède sa propre devise : **FCFA**, **euro** ou **dollar**.
- Les comptes peuvent être rattachés à une banque (Société Générale,
  Boursorama, BNP Paribas, Crédit Agricole, Revolut, N26), à un service
  Mobile Money (Orange Money, MTN MoMo, Moov Money, Wave) ou à une caisse
  d'espèces / épargne.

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

## Expérience mobile

- Accueil simplifié : disponible, revenus, dépenses, ajout rapide
  **Revenu / Charge / Autre**, transfert, épargne et don.
- Navigation à trois onglets : **Accueil**, **Opérations**, **Plus**.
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

## Planification

- Un revenu, une charge ou un projet peut être planifié **sans entrer dans le
  solde** : la planification reste une intention, séparée du journal.
- Une planification peut être ponctuelle ou mensuelle. Le jour choisi est
  conservé chaque mois et une date de fin facultative arrête la répétition.
- Le tableau de bord affiche la projection du mois (revenus et paiements
  planifiés, solde projeté) sans la confondre avec les opérations réalisées.
- Quand l'échéance arrive, **Comptabiliser** crée la vraie opération dans le
  journal, avec le compte et la catégorie prévus. L'échéance disparaît alors
  des projections ; les opérations déjà comptabilisées restent intactes si la
  planification est supprimée.
- Les planifications sont incluses dans les sauvegardes et dans l'onglet
  **Planification** de l'export Excel.

## Vérifications

```powershell
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
flutter build linux --release
```

Pour l'installateur Windows et le MSIX avec le certificat de test :

```powershell
./tool/package_windows.ps1 -Version 0.1.0
```

Pour l'archive Linux :

```bash
bash tool/package_linux.sh 0.1.0
```

## GitHub Actions et releases

Le workflow `.github/workflows/prinvesta.yml` :

- vérifie le formatage, l'analyse statique et les tests sur chaque push ou
  pull request ;
- construit l'installateur Windows et le MSIX sur `windows-latest` ;
- construit l'archive Linux x64 sur `ubuntu-24.04` ;
- construit l'APK Android release sur un tag `v*` ou un lancement manuel ;
- publie une GitHub Release sur un tag `v*`, avec les paquets Windows et Linux
  puis l'APK Android.

Pour publier une version :

```powershell
# Mettre à jour version: dans pubspec.yaml, puis :
git add .
git commit -m "Prinvesta 0.1.0"
git tag v0.1.0
git push origin main --tags
```

Le workflow peut aussi être lancé depuis l'onglet **Actions** de GitHub. Les
artefacts restent téléchargeables même sans créer de tag.

L'installateur et le MSIX sont signés avec un certificat de test auto-signé au
nom de **Prince Gedeon GUEDJE**. Installez `Prinvesta-Release-Test.cer` pour
éviter l'avertissement « Éditeur inconnu ». Pour une diffusion publique,
utilisez un certificat de signature de code délivré par une autorité reconnue.
L'archive Linux n'est pas signée : elle contient le bundle Flutter et se lance
avec `./Prinvesta/Prinvesta` (GTK 3 et libsecret requis). L'APK est signé avec
la clé de débogage Flutter : il convient aux tests et à une installation
personnelle, pas au Play Store.

Le dépôt contient les plateformes Windows, Linux et Android. Le dossier `macos/`
n'est pas encore présent ; le workflow ne produit donc pas de paquet macOS.

`windows/CMakeLists.txt` définit
`_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS` car
`local_auth_windows` utilise encore `/await` avec les en-têtes coroutine
expérimentaux de MSVC.
