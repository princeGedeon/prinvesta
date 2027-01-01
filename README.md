# Prinvesta

Finances privées, hors cloud : budgets, comptes multi-devises, journal,
planification, pièces justificatives et rapports pour les particuliers comme
pour les entreprises. Application Flutter pour Windows, macOS, Linux et Android.

Version actuelle : **0.2.5**.

[**Télécharger Prinvesta**](https://princegedeon.github.io/prinvesta/) ·
[Dernière release](https://github.com/princeGedeon/prinvesta/releases/latest) ·
[Guide d'utilisation](docs/UTILISATION.md) ·
[Guide d'installation](docs/INSTALLATION.md)

## Ce qui compte

- **Profils Personnel et Entreprise** : aucun profil Association distinct.
  L’entreprise dispose de catégories adaptées (recettes clients, fournisseurs,
  personnel, fonctionnement, projets, impôts et taxes) et d’une identité avec
  logo repris dans les rapports PDF.
- **Catégories personnalisables par profil** : nom, fonction, rubrique, icône
  et couleur modifiables pour Personnel comme pour Entreprise ; les catégories
  archivées restent consultables.
- **Guide d’accueil au premier lancement** : quatre écrans courts expliquent
  l’essentiel (comptes, journal, budget, planification, pièces et rapports) et
  où ranger une dépense — Journal si elle est payée, Planification pour une
  date ou un rappel, Charges fixes pour un loyer ou un abonnement à suivre,
  Budget pour un plafond mensuel. Il reste ignorable avec « Passer ».
- **Pièces et justificatifs** : factures, reçus, contrats ou tout fichier local
  (5 Mo max par fichier, 20 Mo par profil), reliés au journal, aux fiches ou
  aux planifications, recherchables et exportables en copie.
- **Exports lisibles** : PDF, Excel et CSV avec période et devise au choix,
  montants originaux et convertis, identité et logo dans le PDF. Les nouveaux
  exports ne contiennent plus d’instantané caché ; la sauvegarde complète
  chiffrée `.prinvesta` reste le format de restauration.
- **Budget, compte, journal, planification** : quatre rôles distincts expliqués
  dans l’application par le bouton **?**, le clic droit, l’appui long ou une
  infobulle courte et colorée après 15 secondes de survol. Le panneau d’aide
  présente les exemples dans des blocs colorés.
- **Paramètres en blocs colorés** : identité, apparence, dons, rappels,
  devises, répartition, catégories, sécurité et sauvegarde sont séparés en
  cartes teintées avec un léger effet au survol.
- **Apparence** : thème **Pro** par défaut (papier pierre, ardoise et cuivre),
  quatre palettes travaillées clair/sombre — Pro, Afro · Indigo, Afro · Terre,
  Afro · Forêt — plus la palette personnalisée. Les anciennes palettes
  enregistrées restent appliquées. Motifs et couleurs du logo réglables ;
  affichage **Grand écran / TV** agrandissant ensemble textes, contrôles et
  icônes.
- **Logo et repères visuels** : marque P+ plus sobre et animée discrètement,
  logo du profil repris dans la barre latérale et les rapports PDF,
  Planification et Charges fixes distingués par icône et couleur.
- **Navigation au choix** : barre du haut, sidebar compacte ou repliable. Cinq
  entrées principales : Accueil, Journal, Planification, Comptes, Plus.
- **Planification sans doublon** : Manuel, Automatique ou Notification
  seulement, avec identifiant déterministe par échéance.
- **Données locales** : profils et bases SQLite chiffrés, session sécurisée,
  biométrie, sauvegarde `.prinvesta` incluant les pièces et le logo.

## Téléchargements

| Plateforme | Fichier |
| --- | --- |
| Windows | `Prinvesta-Setup-0.2.5.exe` ou `Prinvesta-0.2.5-x64.msix` |
| macOS | `Prinvesta-0.2.5-macos-*.dmg` (universel, arm64 ou x64 selon la détection du runner) |
| Linux | `Prinvesta-0.2.5-linux-x64.tar.gz` |
| Android | `Prinvesta-0.2.5.apk` |

Les boutons de la [page officielle](https://princegedeon.github.io/prinvesta/)
pointent automatiquement vers la dernière release GitHub. Le runner tente une
signature de distribution lorsque les secrets du dépôt sont configurés
(certificat Windows, Developer ID + notarisation macOS, keystore Android) ;
sinon il retombe sur un certificat de test Windows, une signature ad hoc macOS
et la clé de débogage Android. Les détails, noms des secrets, MSIX, Microsoft
Store et installation macOS sont dans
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

./tool/package_windows.ps1 -Version 0.2.5
bash tool/package_linux.sh 0.2.5
bash tool/package_macos.sh 0.2.5
```

La CI GitHub Actions construit Windows, Linux, macOS et Android, puis publie
les paquets dans une release sur un tag `v*`. Le tag doit correspondre à la
version de `pubspec.yaml` (par exemple `v0.2.5` pour `0.2.5+6`).

## Ressources de démarrage

- [Guide cookiecutter Flutter + Riverpod](docs/FLUTTER_RIVERPOD_COOKIECUTTER.md)
- [Prompt de base pour un nouveau projet](docs/FLUTTER_RIVERPOD_PROMPT_BASE.md)
- Kit externe réutilisable : `C:\Users\HP\Desktop\jeho\_templates\flutter-riverpod-cookiecutter`
- Skill OpenCode globale : `flutter-riverpod-cookiecutter`

## Auteur

Prince Gedeon GUEDJE.
