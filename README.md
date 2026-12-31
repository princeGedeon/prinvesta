# Prinvesta

Finances privées, hors cloud : budgets, comptes multi-devises, journal,
planification, pièces justificatives et rapports pour les particuliers comme
pour les entreprises. Application Flutter pour Windows, macOS, Linux et Android.

Version actuelle : **0.2.3**.

[**Télécharger Prinvesta**](https://princegedeon.github.io/prinvesta/) ·
[Dernière release](https://github.com/princeGedeon/prinvesta/releases/latest) ·
[Guide d'utilisation](docs/UTILISATION.md) ·
[Guide d'installation](docs/INSTALLATION.md)

## Ce qui compte

- **Profils Personnel et Entreprise** : aucun profil Association distinct.
  L’entreprise dispose de catégories adaptées (recettes clients, fournisseurs,
  personnel, fonctionnement, projets, impôts et taxes) et d’une identité avec
  logo repris dans les rapports PDF.
- **Pièces et justificatifs** : factures, reçus, contrats ou tout fichier local
  (5 Mo max par fichier, 20 Mo par profil), reliés au journal, aux fiches ou
  aux planifications, recherchables et exportables en copie.
- **Exports lisibles** : PDF, Excel et CSV avec période et devise au choix,
  montants originaux et convertis, identité et logo dans le PDF. Les nouveaux
  exports ne contiennent plus d’instantané caché ; la sauvegarde complète
  chiffrée `.prinvesta` reste le format de restauration.
- **Budget, compte, journal, planification** : quatre rôles distincts expliqués
  dans l’application par le bouton **?**, le clic droit, l’appui long ou une
  infobulle après 15 secondes de survol.
- **Apparence** : thème **Pro** par défaut, palettes Afro et personnalisées,
  modes clair/sombre, motifs et couleurs du logo réglables ; affichage
  **Grand écran / TV** agrandissant ensemble textes, contrôles et icônes.
- **Navigation au choix** : barre du haut, sidebar compacte ou repliable. Cinq
  entrées principales : Accueil, Journal, Planification, Comptes, Plus.
- **Planification sans doublon** : Manuel, Automatique ou Notification
  seulement, avec identifiant déterministe par échéance.
- **Données locales** : profils et bases SQLite chiffrés, session sécurisée,
  biométrie, sauvegarde `.prinvesta` incluant les pièces et le logo.

## Téléchargements

| Plateforme | Fichier |
| --- | --- |
| Windows | `Prinvesta-Setup-0.2.3.exe` ou `Prinvesta-0.2.3-x64.msix` |
| macOS | `Prinvesta-0.2.3-macos-arm64.dmg` |
| Linux | `Prinvesta-0.2.3-linux-x64.tar.gz` |
| Android | `Prinvesta-0.2.3.apk` |

Les boutons de la [page officielle](https://princegedeon.github.io/prinvesta/)
pointent automatiquement vers la dernière release GitHub. Les paquets actuels
utilisent encore des signatures de test, ad hoc ou de débogage : ce ne sont pas
des signatures de distribution fiables. Les détails de signature, MSIX,
Microsoft Store et macOS sont dans
[docs/INSTALLATION.md](docs/INSTALLATION.md).

Prinvesta est un outil de suivi et de trésorerie. Pour une entreprise, il ne
remplace ni une comptabilité certifiée, ni les comptes annuels légaux, ni un
logiciel de paie ou de déclaration fiscale.

## Développement

```powershell
flutter pub get
flutter run -d windows
flutter analyze
flutter test
```

Builds locaux :

```powershell
flutter build windows --release
flutter build apk --release
flutter build linux --release
flutter build macos --release

./tool/package_windows.ps1 -Version 0.2.3
bash tool/package_linux.sh 0.2.3
bash tool/package_macos.sh 0.2.3
```

La CI GitHub Actions construit Windows, Linux, macOS et Android, puis publie
les paquets dans une release sur un tag `v*`. Le tag doit correspondre à la
version de `pubspec.yaml` (par exemple `v0.2.3` pour `0.2.3+4`).

## Auteur

Prince Gedeon GUEDJE.
