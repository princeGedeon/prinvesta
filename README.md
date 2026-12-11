# Prinvesta

Finances personnelles privées, hors cloud : budgets, engagements, comptes
multi-devises, planification et rappels. Application Flutter pour Windows,
macOS, Linux et Android.

Version actuelle : **0.2.1**.

[**Télécharger Prinvesta**](https://princegedeon.github.io/prinvesta/) ·
[Dernière release](https://github.com/princeGedeon/prinvesta/releases/latest) ·
[Guide d'installation](docs/INSTALLATION.md)

## Ce qui compte

- **Navigation au choix** : barre du haut, sidebar compacte ou sidebar
  repliable. Cinq entrées seulement : Accueil, Journal, Planification,
  Comptes, Plus.
- **Simple ou avancé** : le mode simple masque les outils de spécialiste ;
  ils restent disponibles dans Plus.
- **Apparence personnelle** : cinq palettes afro, thèmes clair/sombre,
  couleurs du logo et motifs réglables dans Paramètres.
- **Planification utile** : Manuel, Automatique ou Notification seulement.
  Une échéance ne peut jamais être comptée deux fois.
- **Android en arrière-plan** : WorkManager rattrape les échéances
  automatiques. Sur Windows et macOS, le rattrapage se fait à l'ouverture.
- **Rappels réglables** : heure, préavis, son, vibration et cloche dans
  l'en-tête.
- **Données locales** : profils et bases SQLite chiffrés, session sécurisée,
  biométrie, sauvegarde `.prinvesta`.

## Téléchargements

| Plateforme | Fichier |
| --- | --- |
| Windows | `Prinvesta-Setup-0.2.1.exe` ou `Prinvesta-0.2.1-x64.msix` |
| macOS | `Prinvesta-0.2.1-macos-arm64.dmg` |
| Linux | `Prinvesta-0.2.1-linux-x64.tar.gz` |
| Android | `Prinvesta-0.2.1.apk` |

Les boutons de la [page officielle](https://princegedeon.github.io/prinvesta/)
pointent automatiquement vers la dernière release GitHub. Les détails de
signature, MSIX, Microsoft Store et macOS sont dans
[docs/INSTALLATION.md](docs/INSTALLATION.md).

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

./tool/package_windows.ps1 -Version 0.2.1
bash tool/package_linux.sh 0.2.1
bash tool/package_macos.sh 0.2.1
```

La CI GitHub Actions construit Windows, Linux, macOS et Android, puis publie
les paquets dans une release sur un tag `v*`.

## Auteur

Prince Gedeon GUEDJE.
