# Cookiecutter Flutter + Riverpod

**Guide de référence pour démarrer, structurer, sécuriser, tester et livrer un projet Flutter desktop/mobile sans repartir de zéro.**

- Version du guide : 1.0
- Dernière mise à jour : 2026-01-01
- Projet de référence : Prinvesta (Flutter + Riverpod 3 + Drift + go_router)
- Public : développeur solo ou petite équipe utilisant OpenCode / un agent IA
- Usage : copier ce document dans `docs/` d’un nouveau projet, puis suivre les prompts fournis.

> Important : ce document décrit un **socle réutilisable**. Les exemples citent Prinvesta pour montrer une implémentation réelle, mais un nouveau projet ne doit pas hériter automatiquement de son domaine métier (finances, dîme, profils, etc.). Remplacez toujours les noms, règles et catégories par ceux du projet courant.

---

## Sommaire

1. [Comment utiliser ce guide](#1-comment-utiliser-ce-guide)
2. [Principes directeurs](#2-principes-directeurs)
3. [Stack standard](#3-stack-standard)
4. [Arborescence recommandée](#4-arborescence-recommandée)
5. [Règles de dépendance entre couches](#5-règles-de-dépendance-entre-couches)
6. [Conventions de code](#6-conventions-de-code)
7. [Riverpod : architecture et recettes](#7-riverpod--architecture-et-recettes)
8. [Données locales, chiffrement et sauvegardes](#8-données-locales-chiffrement-et-sauvegardes)
9. [Bootstrap, navigation et cycle de vie](#9-bootstrap-navigation-et-cycle-de-vie)
10. [Design system et UX sobre](#10-design-system-et-ux-sobre)
11. [Onboarding et aide contextuelle](#11-onboarding-et-aide-contextuelle)
12. [Responsive, desktop, TV et accessibilité](#12-responsive-desktop-tv-et-accessibilité)
13. [Ajouter une fonctionnalité : workflow](#13-ajouter-une-fonctionnalité--workflow)
14. [Tests et qualité](#14-tests-et-qualité)
15. [CI/CD multi-plateforme et signatures](#15-cicd-multi-plateforme-et-signatures)
16. [Documentation et site vitrine](#16-documentation-et-site-vitrine)
17. [Prompts IA réutilisables](#17-prompts-ia-réutilisables)
18. [Checklists](#18-checklists)
19. [Anti-patterns et pièges connus](#19-anti-patterns-et-pièges-connus)
20. [Décisions par défaut et glossaire](#20-décisions-par-défaut-et-glossaire)
21. [Annexes : squelettes de fichiers](#21-annexes--squelettes-de-fichiers)

---

## 1. Comment utiliser ce guide

### 1.1 Nouveau projet

1. Créer le dépôt et le projet Flutter avec le bon identifiant d’application (bundle id / applicationId).
2. Copier ce fichier dans `docs/FLUTTER_RIVERPOD_COOKIECUTTER.md`.
3. Créer un fichier projet `docs/PROJECT_BRIEF.md` contenant :
   - le problème résolu et les utilisateurs cibles ;
   - les profils ou rôles éventuels ;
   - les entités métier principales ;
   - les règles de calcul et les invariants ;
   - les données sensibles et le niveau de sécurité attendu ;
   - les plateformes cibles (Windows, macOS, Linux, Android, iOS, Web) ;
   - les imports/exports attendus ;
   - les contraintes visuelles et de langue.
4. Remplir les placeholders du prompt de démarrage (`PROMPT_BASE.md`).
5. Demander à l’agent de générer d’abord le socle, sans écran métier, puis de valider `flutter analyze` et les tests.
6. Ajouter les fonctionnalités une par une avec le prompt « ajouter une feature ».
7. Ne jamais copier un modèle ou un service d’un autre projet sans l’adapter au domaine.

### 1.2 Projet existant

Demander d’abord un **audit d’écart** par rapport à ce guide :

- arborescence et dépendances entre couches ;
- gestion d’état Riverpod ;
- validation et persistance ;
- sécurité et sauvegardes ;
- responsive, accessibilité et aide ;
- tests et CI/CD ;
- documentation et versionnement.

L’audit doit produire une liste priorisée, pas un refactor massif. On corrige ensuite par lots testables.

### 1.3 Règle d’or

Le guide est la **source de vérité des conventions**. Si une décision change, mettre à jour :

1. le code ;
2. les tests ;
3. ce document ou le journal de décisions du projet ;
4. éventuellement le prompt ou la skill.

---

## 2. Principes directeurs

### 2.1 Local-first et confidentialité

- Les données par défaut restent sur l’appareil.
- Aucun compte en ligne obligatoire sauf besoin explicite.
- Les secrets ne sont jamais commités ni loggés.
- Les sauvegardes locales sont chiffrées ; les exports lisibles sont explicitement non chiffrés.
- Toute suppression destructrice crée d’abord une sauvegarde ou demande une confirmation forte.

### 2.2 Feature-first, mais couches claires

Organiser par fonctionnalité ou par domaine, tout en gardant des couches identifiables :

- `models` : données pures ;
- `services` : règles métier sans UI ;
- `repositories` : lecture/écriture et stockage ;
- `controllers` : orchestration Riverpod et état ;
- `views` : widgets et interactions.

### 2.3 Une seule direction de dépendance

Une vue ne parle jamais directement à SQLite ou au système de fichiers. Elle appelle un controller/provider. Le controller appelle des services et un repository. Le repository est le seul à connaître le stockage.

### 2.4 Sobriété de l’interface

- Une action principale par zone.
- Des libellés compris par un utilisateur non technique.
- Pas de textes techniques dans les écrans principaux ; les détails vont dans l’aide.
- Pas de décoration gratuite, pas d’effets partout, pas de faux graphiques.
- Les exemples et données de démonstration sont réalistes et signalés comme fictifs si nécessaire.
- Les animations servent la compréhension et respectent « réduire les animations ».

### 2.5 Tout est testable

- Les règles métier vivent dans des services testables sans Flutter.
- Les controllers sont testables via des overrides de providers.
- Les widgets sont testés aux tailles critiques (320, 390, 800, 1280, grand écran).
- Les erreurs et cas limites sont testés avant les cas heureux.

### 2.6 Livraison reproductible

- Une seule commande vérifie le formatage, l’analyse et les tests.
- Le runner construit et signe chaque plateforme selon les secrets disponibles.
- Une version publiée correspond à un tag et à un `pubspec.yaml` cohérent.
- Les notes de version et la documentation sont mises à jour avant le tag.

---

## 3. Stack standard

Les versions ci-dessous correspondent à Prinvesta au moment de la rédaction. Pour un nouveau projet, vérifier les dernières versions compatibles avec le SDK Flutter installé (`flutter pub outdated`, `flutter pub upgrade --major-versions`) plutôt que de recopier aveuglément.

### 3.1 Dépendances principales

| Besoin | Package recommandé | Rôle | Notes |
| --- | --- | --- | --- |
| État | `flutter_riverpod` | Providers, `Notifier`, `AsyncNotifier` | Riverpod 3 ; pas de `StateNotifier` pour du nouveau code |
| Navigation | `go_router` | Routes déclaratives et deep links | Un routeur central, pas de navigation sauvage dans les services |
| Base locale | `drift` + `drift_flutter` | SQLite typé, migrations | Le repository masque Drift au reste de l’app |
| Stockage sécurisé | `flutter_secure_storage` | Secrets, session, mots de passe locaux | Ne pas confondre avec la base métier |
| Cryptographie | `cryptography` | AES-GCM, dérivation de clé | Chiffrer les données sensibles au repos |
| Fichiers | `file_picker`, `path_provider`, `path` | Sélection, dossiers, chemins | Limiter taille et type, valider les noms |
| Documents | `pdf`, `excel`, `archive`, `xml` | Rapports PDF/XLSX/CSV, archives | Toujours échapper et valider |
| Notifications | `flutter_local_notifications`, `timezone`, `flutter_timezone` | Rappels locaux | Vérifier les permissions par plateforme |
| Tâches de fond | `workmanager` | Synchronisation Android | Toujours rattraper les échéances au retour |
| Biométrie | `local_auth` | Déverrouillage local | Fallback mot de passe obligatoire |
| Formatage | `intl` | Dates, nombres, langues | Centraliser dans `core/formatters.dart` |
| Identifiants | `uuid` | IDs stables | Préférer UUID v4 pour les entités créées localement |

### 3.2 Outils de développement

| Besoin | Package / outil | Rôle |
| --- | --- | --- |
| Lints | `flutter_lints` | Règles de qualité par défaut |
| Génération Drift | `drift_dev`, `build_runner` | Génération de la base typée |
| Installation Windows | `inno_bundle` | Installateur Inno Setup |
| MSIX Windows | `msix` | Paquet MSIX et configuration Store |
| Tests | `flutter_test`, `integration_test` (si besoin) | Widgets, unitaires, intégration |
| CI | GitHub Actions | Build, tests, packaging, release |
| Site statique | HTML/CSS/JS sans framework | Page de téléchargement légère et lisible |

### 3.3 Packages à éviter par défaut

- Deux bibliothèques de state management mélangées.
- Deux générateurs de code concurrents pour les mêmes modèles.
- Des packages de graphiques lourds pour afficher trois nombres.
- Des animations complexes sans réel bénéfice d’usage.
- Des dépendances réseau pour le fonctionnement de base.
- Des bibliothèques qui imposent un compte cloud ou une télémétrie.

### 3.4 UI : `flutter/material.dart` ou `material_ui` ?

Prinvesta importe l’UI via `package:material_ui/material_ui.dart`. Pour un nouveau projet, le choix par défaut le plus portable est `package:flutter/material.dart`. Ne reprendre `material_ui` que si le projet a une raison explicite (uniformisation d’imports, environnement de build spécifique). Ne jamais mélanger deux points d’entrée UI dans le même projet.

---

## 4. Arborescence recommandée

```text
mon_projet/
├── .github/
│   └── workflows/
│       └── release.yml                 # tests, builds, release, signatures
├── android/
│   └── app/build.gradle.kts             # signing config release + fallback debug
├── assets/
│   ├── branding/                        # logos SVG/PNG/ICO/app icons
│   ├── fonts/                           # polices embarquées
│   └── demo/                            # données de démonstration, si utiles
├── docs/
│   ├── FLUTTER_RIVERPOD_COOKIECUTTER.md # ce guide
│   ├── PROJECT_BRIEF.md                 # spécification du projet
│   ├── INSTALLATION.md                  # installation par plateforme
│   ├── UTILISATION.md                   # guide utilisateur
│   ├── index.html                       # site vitrine / téléchargement
│   └── assets/                          # ressources du site
├── lib/
│   ├── main.dart                        # bootstrap minimal : runApp(ProviderScope(...))
│   ├── app/
│   │   ├── app.dart                     # MaterialApp.router, thème, onboarding
│   │   ├── app_router.dart              # routes et garde de session
│   │   ├── app_theme.dart               # ThemeData, tokens, palettes
│   │   └── adaptive_display.dart        # mise à l’échelle coordonnée TV/desktop
│   ├── controllers/
│   │   ├── app_preferences_controller.dart
│   │   ├── session_controller.dart
│   │   └── <domaine>_controller.dart
│   ├── core/
│   │   ├── database/
│   │   │   ├── app_database.dart        # définition Drift
│   │   │   └── app_database.g.dart      # généré, versionné
│   │   ├── formatters.dart              # dates, montants, téléphone, etc.
│   │   ├── validators.dart              # validation réutilisable
│   │   ├── failures.dart                # erreurs typées si nécessaire
│   │   └── extensions.dart              # extensions contrôlées
│   ├── models/
│   │   ├── enums.dart
│   │   ├── <entite>_model.dart          # modèle immuable + JSON
│   │   ├── app_preferences.dart
│   │   └── <domaine>_data.dart          # agrégat racine si modèle local-first
│   ├── repositories/
│   │   └── <domaine>_repository.dart    # chargement/sauvegarde, chiffrement, migration
│   ├── services/
│   │   ├── encryption_service.dart
│   │   ├── backup_service.dart
│   │   ├── export_service.dart
│   │   ├── document_service.dart
│   │   ├── notification_service.dart
│   │   └── <domaine>_service.dart       # règles métier pures
│   └── views/
│       ├── shell/
│       │   ├── app_shell.dart           # Scaffold adaptatif, navigation
│       │   ├── destinations.dart        # destinations + visuels
│       │   ├── mode_switch.dart         # simple/avancé
│       │   └── more_view.dart           # menu « Plus »
│       ├── onboarding/
│       │   └── welcome_guide.dart
│       ├── auth/
│       │   ├── setup_view.dart
│       │   └── unlock_view.dart
│       ├── settings/
│       │   ├── settings_view.dart
│       │   ├── appearance_dialog.dart
│       │   ├── category_editor.dart
│       │   └── data_safety_settings.dart
│       ├── <domaine>/
│       │   ├── <domaine>_view.dart
│       │   ├── <domaine>_editor.dart
│       │   └── <domaine>_details.dart
│       └── widgets/
│           ├── page_widgets.dart        # PageContent, PageHeading, SectionCard, etc.
│           ├── context_help.dart        # aide, tooltips, panneau
│           ├── responsive_editor_dialog.dart
│           ├── sensitive_action_dialog.dart
│           └── ...
├── test/
│   ├── helpers/
│   │   └── fixtures.dart
│   ├── models/
│   ├── services/
│   ├── repositories/
│   ├── controllers/
│   └── widgets/
├── tool/
│   ├── package_windows.ps1
│   ├── package_macos.sh
│   └── package_linux.sh
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

### 4.1 Ce qui est généré et ce qui est versionné

- `*.g.dart` générés par Drift/build_runner : **versionnés** si le projet les utilise pour des builds reproductibles sans étape de génération en CI, sinon générés avant build et ignorés. Choisir une règle et l’appliquer partout.
- `build/`, `.dart_tool/`, fichiers temporaires, keystores, PFX, certificats privés : **jamais versionnés**.
- Assets de marque : versionnés, avec une source vectorielle unique et des tailles générées.

---

## 5. Règles de dépendance entre couches

| Couche | Peut importer | Ne doit jamais importer |
| --- | --- | --- |
| `models` | Dart pur, autres modèles | Flutter UI, services, controllers, vues |
| `core` | Dart, packages utilitaires | Vues, controllers, repositories |
| `services` | `models`, `core`, autres services purs | `views`, widgets, `BuildContext` |
| `repositories` | `models`, `core`, base de données, chiffrement | `views`, controllers |
| `controllers` | Riverpod, `services`, `repositories`, `models` | widgets, `BuildContext` |
| `views` | Flutter, Riverpod, controllers, widgets, thème | accès direct base/fichier/chiffrement |
| `app` | controllers, vues, router, thème | logique métier lourde |

### 5.1 Règles pratiques

- Une vue peut `ref.watch` un provider et `ref.read(...notifier)` pour les actions.
- Un controller ne connaît pas les couleurs, les routes ou les widgets.
- Un service ne connaît ni Riverpod ni Flutter.
- Un repository ne valide pas les règles métier complexes : il garantit l’intégrité du stockage. La validation métier appartient au service et/ou à la validation avant sauvegarde du controller.
- Les modèles restent sérialisables et ne contiennent pas de `BuildContext`, de contrôleur de texte ni d’objets UI.

---

## 6. Conventions de code

### 6.1 Nommage

| Élément | Convention | Exemple |
| --- | --- | --- |
| Fichier Dart | `snake_case.dart` | `transaction_model.dart` |
| Classe | `PascalCase` | `TransactionModel` |
| Modèle | suffixe `Model` ou nom métier clair | `BudgetModel`, `DocumentModel` |
| Service | suffixe `Service` | `FinanceService`, `ExportService` |
| Repository | suffixe `Repository` | `FinanceRepository` |
| Controller | suffixe `Controller` | `FinanceController` |
| Provider | suffixe `Provider` | `financeControllerProvider` |
| Vue | suffixe `View` | `BudgetsView` |
| Éditeur/dialogue | suffixe `Editor` / `Dialog` | `TransactionEditor`, `ExportDialog` |
| Booléen | question claire | `isSavings`, `active`, `hasError` |
| Enum | `camelCase` pour les valeurs | `OperationType.expense` |
| Test | phrase comportementale | `une fiche liée est refusée si la catégorie ne correspond pas` |

### 6.2 Langue

- Code (identifiants, noms de fichiers, commentaires techniques) : anglais.
- Textes utilisateur, messages d’erreur, docs : français si le produit est francophone.
- Ne pas mélanger les deux dans un même libellé.
- Les messages d’exception destinés à l’utilisateur sont des phrases complètes, sans jargon (`FormatException: ...` retiré à l’affichage).

### 6.3 Modèles immuables

Sans générateur, un modèle doit être :

- `final` sur tous les champs ;
- constructeur `const` si possible ;
- `copyWith` explicite ;
- `fromJson` tolérant aux anciennes données (valeurs par défaut) ;
- `toJson` stable ;
- égalité/hash si utilisé dans des collections ou comparaisons (sinon documenter pourquoi non).

Si `freezed` est choisi, l’utiliser partout pour les modèles concernés et ne pas mélanger avec des modèles manuels dans le même domaine sans raison.

### 6.4 Montants et dates

- **Montants** : centraliser le stockage et les calculs. Si le domaine est monétaire, préférer des entiers en unités mineures (centimes) pour éviter les erreurs d’arrondi. À défaut, utiliser `double` partout avec des formateurs/arrondis centralisés, jamais de calculs ad hoc dans les widgets.
- **Devises** : un compte ou une opération connaît sa devise ; les conversions passent par un service et un taux documenté.
- **Dates** : normaliser les dates métier sans heure (`DateTime(y, m, d)`) ; stocker les dates/heures en UTC seulement si nécessaire ; ne jamais dépendre du fuseau pour comparer deux jours métier.
- **Formatage** : `intl` et `core/formatters.dart` uniquement ; pas de `toStringAsFixed` dispersé dans l’UI.

### 6.5 Validation et erreurs

- Valider les entrées au niveau du formulaire (feedback immédiat) et dans le service (invariants).
- Ne jamais faire confiance à une donnée relue depuis un stockage ou un import.
- Utiliser des exceptions métier claires (`FormatException` ou type `AppFailure`) et les convertir en message lisible au niveau de la vue.
- Les erreurs attendues (solde insuffisant, doublon, fiche utilisée) ne doivent jamais faire planter l’app.
- En cas d’échec de sauvegarde, l’état UI ne doit pas laisser croire que l’opération est enregistrée.

### 6.6 Concurrency et ordre des écritures

Pour les opérations qui modifient un agrégat local :

1. sérialiser les mutations avec une file (`_pending = _pending.then(...)`) ;
2. lire l’état courant, appliquer la transformation, valider ;
3. sauvegarder ;
4. mettre à jour l’état Riverpod seulement après succès ;
5. vérifier `ref.mounted` après chaque `await` avant de toucher à l’état.

---

## 7. Riverpod : architecture et recettes

Riverpod 3 fournit `Notifier`, `AsyncNotifier`, `NotifierProvider`, `AsyncNotifierProvider`, `Provider`, `FutureProvider`, etc. Rester sur ces primitives et éviter l’ancien `StateNotifier` pour du nouveau code.

### 7.1 Types de providers

| Type | Usage | Exemple |
| --- | --- | --- |
| `Provider` | Service immuable, dépendance | `final financeServiceProvider = Provider((ref) => const FinanceService());` |
| `AsyncNotifierProvider` | État asynchrone mutable global | préférences, données du profil, session |
| `NotifierProvider` | État synchrone mutable léger | mois sélectionné, filtre, onglet |
| `FutureProvider` | Lecture dérivée sans mutation | liste filtrée, statistiques |
| `Provider.family` | Paramétré par un id ou une clé | données d’une entité précise |
| `provider.select` | Limiter les rebuilds | `ref.watch(controllerProvider.select((s) => s.value?.activeProfile))` |

### 7.2 Provider de service

```dart
final projectServiceProvider = Provider<ProjectService>(
  (ref) => const ProjectService(),
);
final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  final session = ref.watch(sessionControllerProvider).value;
  return ProjectRepository(session: session);
});
```

Un service pur ne doit pas capter d’état global. Si un service dépend d’une préférence, injecter la valeur ou un provider dédié.

### 7.3 Controller préférences avec file d’écriture

```dart
final appPreferencesServiceProvider = Provider(
  (ref) => AppPreferencesService(),
);

final appPreferencesProvider =
    AsyncNotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );

class AppPreferencesController extends AsyncNotifier<AppPreferences> {
  Future<void> _pendingSave = Future.value();

  @override
  Future<AppPreferences> build() =>
      ref.read(appPreferencesServiceProvider).load();

  Future<void> setThemeMode(ThemeMode mode) =>
      _update((value) => value.copyWith(themeMode: mode));

  Future<void> completeOnboarding() =>
      _update((value) => value.copyWith(onboardingSeen: true));

  Future<void> _update(
    AppPreferences Function(AppPreferences) update,
  ) async {
    final current = state.value ?? const AppPreferences();
    final next = update(current);
    state = AsyncData(next);
    final service = ref.read(appPreferencesServiceProvider);
    final save = _pendingSave.then((_) => service.save(next));
    _pendingSave = save.catchError((Object _) {});
    await save;
  }
}
```

Points clés :

- l’état est mis à jour immédiatement pour l’UI, mais les écritures sont sérialisées ;
- une erreur de sauvegarde n’empêche pas les écritures suivantes grâce à `_pendingSave = save.catchError(...)` ;
- `build()` charge les préférences ; l’app attend `hasValue` avant d’afficher l’onboarding.

### 7.4 Controller de données avec validation avant sauvegarde

```dart
final financeControllerProvider =
    AsyncNotifierProvider<FinanceController, FinanceData?>(
      FinanceController.new,
    );

class FinanceController extends AsyncNotifier<FinanceData?> {
  Future<void> _pending = Future.value();

  @override
  Future<FinanceData?> build() async {
    final repository = ref.watch(sessionControllerProvider).value?.repository;
    return repository?.load();
  }

  Future<void> mutate(
    FinanceData Function(FinanceData) update,
  ) {
    final repository = ref.read(sessionControllerProvider).value?.repository;
    final operation = _pending.then((_) async {
      if (repository == null ||
          repository != ref.read(sessionControllerProvider).value?.repository) {
        throw StateError('Déverrouillez votre profil.');
      }
      final previous = state.requireValue;
      if (previous == null) throw StateError('Aucune donnée chargée.');
      final next = update(previous);
      ref.read(financeServiceProvider).validate(next);
      await repository.save(next);
      if (ref.mounted &&
          repository ==
              ref.read(sessionControllerProvider).value?.repository) {
        state = AsyncData(next);
      }
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }
}
```

Règles :

- capturer le repository avant l’`await` et vérifier qu’il n’a pas changé après (changement de profil/session) ;
- valider avant d’écrire ;
- ne pas mettre à jour `state` si le widget/provider est démonté ;
- les mutations métier spécifiques (`saveTransaction`, `deleteTransaction`, etc.) doivent passer par `mutate`.

### 7.5 État léger avec `Notifier`

```dart
final selectedMonthProvider = NotifierProvider<MonthController, DateTime>(
  MonthController.new,
);

class MonthController extends Notifier<DateTime> {
  @override
  DateTime build() => monthOf(DateTime.now());

  void move(int delta) => state = DateTime(state.year, state.month + delta);

  void select(DateTime month) => state = monthOf(month);
}
```

### 7.6 Bonnes pratiques Riverpod

- `ref.watch` dans `build` pour les dépendances réactives.
- `ref.read` dans les callbacks/actions pour éviter les rebuilds inutiles.
- Ne jamais créer un provider dans une méthode `build` de widget.
- Ne pas stocker un `BuildContext` dans un provider.
- Éviter les providers qui exposent directement des objets mutables complexes ; exposer des modèles immuables ou des méthodes.
- Utiliser `AsyncValue.when` / pattern matching en gérant explicitement chargement, erreur, vide et données.
- `ref.invalidate` seulement quand on veut forcer un rechargement complet ; préférer une mutation ciblée sinon.
- Tester un controller en créant un `ProviderContainer` avec des overrides de services/repositories.

---

## 8. Données locales, chiffrement et sauvegardes

### 8.1 Deux stratégies de stockage local

**A. Agrégat local sérialisé et chiffré (adapté aux petits/moyens volumes et au local-first strict)**

- Un profil = un document JSON complet stocké chiffré dans SQLite (ou un fichier chiffré).
- Le repository `load()` déchiffre et convertit en modèles validés.
- `save(data)` valide puis rechiffre et écrit.
- Simple à sauvegarder/restaurer, mais il faut découper les écritures lourdes et limiter la taille.

C’est le modèle utilisé par Prinvesta pour les données du profil : la base SQLite ne reçoit que des charges chiffrées, jamais le JSON en clair.

**B. Tables normalisées**

- Tables Drift pour entités, relations, index, requêtes.
- Chiffrer les colonnes sensibles ou le fichier de base selon le modèle de menace.
- Plus performant pour de gros volumes, plus complexe à migrer et à sauvegarder de façon cohérente.

Choisir explicitement dans `PROJECT_BRIEF.md` ; ne pas mélanger les deux sans raison.

### 8.2 Chiffrement

- Dériver la clé à partir du mot de passe avec un KDF adapté (Argon2id/PBKDF2 selon package et paramètres documentés). Ne jamais stocker le mot de passe.
- Utiliser AES-256-GCM avec nonce aléatoire unique par chiffrement ; stocker nonce + tag + ciphertext avec un format versionné.
- Chiffrer les pièces jointes/fichiers individuellement ou dans une archive chiffrée.
- Les secrets de session (token, clé dérivée temporaire) vont dans `flutter_secure_storage`, pas dans les préférences JSON.
- Ne jamais logguer de montant, de contenu de pièce, de mot de passe ou de clé.
- Prévoir la rotation/version du format de chiffrement pour les migrations futures.

### 8.3 Fichiers et pièces jointes

- Limites explicites par fichier et par profil (Prinvesta : 5 Mo par fichier, 20 Mo par profil) vérifiées avant stockage.
- Valider type MIME/extension, neutraliser les noms dangereux (`..`, séparateurs, caractères de contrôle), refuser doublons ou noms vides.
- Stocker le contenu chiffré et les métadonnées dans le profil ; ne pas laisser un fichier temporaire en clair après import.
- L’export d’une copie de pièce est en clair : prévenir l’utilisateur.
- Les rapports (PDF/Excel/CSV) ne contiennent pas les fichiers joints ; la sauvegarde complète `.prinvesta` les inclut.
- Toute pièce orpheline ou lien cassé doit être détecté à la validation/au chargement.

### 8.4 Sauvegarde et restauration

- Une sauvegarde complète est un fichier unique versionné et chiffré (ex. `.prinvesta`), incluant données, pièces et logo.
- Le format de sauvegarde est stable et versionné ; prévoir les migrations à la restauration.
- Avant toute remise à zéro ou opération destructive : créer une sauvegarde locale ; si elle échoue, ne rien effacer.
- Tester explicitement le chemin d’échec de la sauvegarde (test unitaire/service).
- Les rapports exportés sont lisibles et non chiffrés ; ne pas y mettre d’instantané caché de restauration.

### 8.5 Profils, sessions et verrouillage

- Un profil possède ses données, ses catégories, ses préférences et ses documents.
- Changer de profil décharge le repository précédent, recharge le nouveau et vérifie la session avant chaque écriture.
- Verrouillage automatique après inactivité configurable ; verrouillage au retour d’arrière-plan si nécessaire.
- Le déverrouillage peut utiliser mot de passe et/ou biométrie ; toujours conserver un fallback.
- Ne pas afficher de données sensibles dans les aperçus de tâches récentes si la plateforme le permet.

---

## 9. Bootstrap, navigation et cycle de vie

### 9.1 `main.dart` minimal

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
}
```

Le bootstrap lourd (chargement DB, préférences, notifications) se fait via les providers au démarrage, pas dans un `main` bloquant géant.

### 9.2 `app.dart` : thème, onboarding, échelle

```dart
class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});
  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  // timer d’inactivité, synchronisation notifications/planifications au resume

  @override
  Widget build(BuildContext context) {
    final preferencesAsync = ref.watch(appPreferencesProvider);
    final preferences = preferencesAsync.value ?? const AppPreferences();
    final showGuide =
        preferencesAsync.hasValue && !preferences.onboardingSeen;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => AdaptiveDisplay(
        scale: preferences.interfaceScale,
        child: Stack(
          fit: StackFit.expand,
          children: [
            child ?? const SizedBox.shrink(),
            if (showGuide)
              WelcomeGuide(
                onDone: () => ref
                    .read(appPreferencesProvider.notifier)
                    .completeOnboarding(),
              ),
          ],
        ),
      ),
      theme: buildTheme(brightness: Brightness.light, ...),
      darkTheme: buildTheme(brightness: Brightness.dark, ...),
      themeMode: preferences.themeMode,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
```

Règles :

- l’onboarding ne s’affiche qu’une fois les préférences chargées (`hasValue`) et tant que `onboardingSeen == false` ;
- le guide bloque l’accès à l’app mais reste ignorable ;
- réinitialiser l’apparence ne doit pas réafficher l’onboarding ;
- le thème et l’échelle sont dérivés des préférences via un provider, pas lus directement dans un fichier au milieu d’un widget.

### 9.3 Cycle de vie

- `WidgetsBindingObserver` pour `resumed` : rafraîchir les rappels, synchroniser les échéances automatiques, recalculer les notifications.
- Timer périodique d’inactivité : verrouiller après N minutes sans interaction (souris, clavier, tactile).
- Sérialiser les synchronisations asynchrones pour éviter les doubles écritures au retour d’arrière-plan.
- Les erreurs de synchronisation non critiques ne bloquent pas l’ouverture ; elles remontent un avertissement non intrusif.

### 9.4 Navigation

- `go_router` avec routes nommées et constantes de chemins.
- Garde de session : rediriger vers déverrouillage/création de profil si nécessaire.
- Destinations principales: 4 ou 5 maximum ; le reste dans « Plus ».
- Une destination possède un libellé, une icône et un visuel dédié (couleur) pour éviter la confusion entre écrans proches.
- Le shell adaptatif affiche barre latérale, barre du haut ou navigation mobile selon la largeur.
- Ne pas dupliquer la logique de navigation dans les vues ; centraliser les chemins et visuels.

---

## 10. Design system et UX sobre

### 10.1 Tokens de thème

Définir des tokens centralisés dans `app_theme.dart` :

- couleurs : `background`, `surface`, `ink`, `muted`, `primary`, `accent`, `line`, `danger`, `amber`, `green` ;
- palettes clair/sombre : 4 palettes travaillées maximum + palette personnalisée ;
- couleurs sémantiques pour les catégories/destinations ;
- rayons, espacements, ombres, durées d’animation.

### 10.2 Palettes

- Un thème par défaut sobre pour les nouvelles préférences (Prinvesta : « Pro »).
- Éviter le blanc pur et le bleu générique en thème clair ; préférer des neutres chauds et une couleur principale maîtrisée.
- Proposer un nombre limité de palettes finies (4) + personnalisé ; ne pas afficher 12 presets expérimentaux.
- Les anciennes préférences enregistrées restent lisibles et appliquées ; les presets retirés du sélecteur peuvent rester dans l’enum pour compatibilité.
- Tester le contraste des textes et des états désactivés en clair et sombre.

### 10.3 Typographie et mise en page

- Une police display pour les titres, une police texte très lisible pour le corps.
- Échelle typographique fluide mais bornée (`clamp` en CSS, `TextTheme` + échelle adaptative en Flutter).
- Grille d’espacement 4/8 px.
- Cartes avec bordure discrète, peu d’ombres, animations courtes (150–250 ms).
- Éviter les dégradés partout, les néons, les emojis décoratifs et les titres criards.

### 10.4 Composants de base à créer une fois

- `PageContent` : largeur max, padding, scroll uniforme.
- `PageHeading` : titre, description courte, action(s), bouton d’aide.
- `SectionCard` : bloc coloré avec icône, titre, description, contenu ; **envelopper le contenu interne dans `Material(type: MaterialType.transparency)`** si le parent a une décoration et contient des `ListTile`/`InkWell`, sinon assertion Flutter.
- `InfoBanner` : information ou avertissement court, lisible, pas un mur de texte.
- `EmptyState` : titre, phrase utile, action principale.
- `Metric` : libellé + valeur + couleur sémantique.
- `Surface` : conteneur standard avec bordure/rayon.
- `ResponsiveEditorDialog` : dialogue plein écran ou centré selon taille, scrollable, clavier mobile géré.
- `ConfirmationDialog` / `SensitiveActionDialog` : action destructrice = confirmation explicite, éventuellement saisie d’un mot.
- `HelpButton` et `HelpPanel` : voir section 11.

### 10.5 Ton des textes

- Phrases courtes, verbes d’action, pas de jargon.
- Expliquer ce que fait l’action et ce qu’elle ne fait pas (« Une fiche ne crée aucun paiement »).
- Les exemples concrets valent mieux que les définitions abstraites.
- Ne pas promettre de certification comptable, fiscale ou de paie si ce n’est pas le cas.
- Éviter les slogans ampoulés et les mots creux.

### 10.6 Marque et logo

- Une source vectorielle unique (`assets/branding/mark.svg`), puis générer PNG/ICO/icônes Android/iOS/Windows.
- Décliner une marque compacte + un logotype ; tailles cohérentes dans sidebar, barre du haut, paramètres, aperçus et rapports PDF.
- Animation discrète uniquement (reflet/légère transformation), respecter `MediaQuery.disableAnimations` / reduced motion.
- Pas de son d’interface par défaut sauf feedback utilisateur explicite et option pour le couper.
- Tester la lisibilité du logo en clair, sombre et à petite taille.

---

## 11. Onboarding et aide contextuelle

### 11.1 Guide d’accueil au premier lancement

- S’affiche avant l’accès à l’application, après chargement des préférences.
- 4 écrans courts maximum : bienvenue, action principale, où ranger quoi, protection/partage.
- Bouton **Passer** visible dès le premier écran, sauf sur le dernier.
- Progression visible (points ou « 2 / 4 »).
- Stocker `onboardingSeen` dans les préférences ; ne pas le réinitialiser avec l’apparence.
- Contenu responsive : sur 320×568 et 390×700, le contenu défile et les boutons restent accessibles.
- Pour un outil avec plusieurs sections proches (ex. Journal, Planification, Charges fixes, Budget), inclure un tableau de décision simple :

| Besoin utilisateur | Où aller |
| --- | --- |
| Dépense déjà payée | Journal |
| Dépense future avec date/rappel | Planification |
| Loyer/abonnement mensuel à suivre | Charges fixes (fiche) |
| Plafond mensuel | Budget |

Et une astuce courte : « Créez la fiche, puis liez chaque paiement depuis Journal. »

### 11.2 Aide contextuelle

- Bouton **?** en haut ou dans l’en-tête de page.
- Clic droit et appui long sur les entrées de menu ouvrent l’aide ou l’infobulle.
- Survol prolongé (15 s) affiche une infobulle courte et colorée.
- Chaque sujet d’aide contient : titre, résumé, exemple concret, confusion à éviter, étapes.
- L’infobulle n’affiche que le titre + une phrase essentielle (≤ 88 caractères, sans retour à la ligne).
- Le panneau complet ouvre des blocs colorés : étapes, exemple, avertissement.
- Ne pas masquer l’essentiel dans des textes de 10 lignes ; les écrans doivent rester utilisables sans lire l’aide.

### 11.3 Catégories et termes adaptés au profil

Si l’app gère plusieurs contextes (personnel/entreprise, etc.) :

- les catégories, libellés et règles par défaut s’adaptent au contexte ;
- les catégories utilisées ne peuvent pas changer de type sans migration ;
- les catégories archivées restent consultables ;
- les informations d’historique liées à l’ancien contexte sont conservées ;
- ne pas créer de profil séparé si un simple contexte suffit ;
- les règles spécifiques (taux, taxes, dons, etc.) sont explicites et désactivées par défaut si non pertinentes.

---

## 12. Responsive, desktop, TV et accessibilité

### 12.1 Points de rupture de test

Tester au minimum :

- 320 × 568 (très petit téléphone) ;
- 390 × 700 (téléphone courant) ;
- 600 × 480 (petite fenêtre desktop) ;
- 800 × 600 (desktop compact) ;
- 1280 × 720 (desktop standard) ;
- 1440/1920 × 1080 et ultra-large (TV/écran 4K) ;
- échelle de texte 1.0, 1.5 et 2.0 ;
- clavier mobile ouvert.

### 12.2 Mise à l’échelle coordonnée

Sur desktop/TV, agrandir **ensemble** textes, contrôles et icônes via un coordinateur unique (Prinvesta : `AdaptiveDisplay`) qui applique une échelle de coordonnées plutôt que des tailles dispersées. Prévoir un mode manuel (Normal, Grand écran/TV) en plus de l’automatique.

- Breakpoints UI : `600`, `760`, `820/900`, `960`, `1080`, `1100`, `1280`, `1440`.
- La sidebar peut être fixe, repliable ou remplacée par une barre mobile.
- Les grilles « Plus » ajustent le nombre de colonnes à la largeur disponible.
- Les dialogues deviennent plein écran ou défilants sur petit écran.
- Aucun débordement (`RenderFlex overflow`) toléré aux tailles testées.

### 12.3 Accessibilité

- Contraste suffisant (WCAG AA visé pour les textes).
- Cibles tactiles ≥ 44–48 px.
- Semantics/labels sur les boutons-icônes, interrupteurs et actions non textuelles.
- Navigation clavier et focus visible.
- Ne pas dépendre uniquement de la couleur pour distinguer un état ou une destination.
- Respecter `prefers-reduced-motion` / `MediaQuery.disableAnimations`.
- Textes qui ne se coupent pas brutalement : `Flexible`, `Expanded`, `overflow: ellipsis`, validation aux tailles extrêmes.

### 12.4 Tests visuels

- Utiliser un navigateur headless (Edge/Chrome) pour vérifier le site statique à plusieurs largeurs.
- Pour Flutter, créer des tests widget temporaires ou permanents aux tailles critiques, vérifier `tester.takeException() == null`.
- Attention : une capture headless avec `--window-size=390` peut avoir une largeur de layout minimale supérieure sur Windows ; utiliser une iframe de 390 px ou un émulateur pour vérifier réellement le mobile.

---

## 13. Ajouter une fonctionnalité : workflow

### 13.1 Avant de coder

1. Lire `PROJECT_BRIEF.md` et les conventions du guide.
2. Identifier les modèles/services/controllers/vues existants à réutiliser.
3. Écrire ou mettre à jour les règles et invariants dans le service avant l’UI.
4. Prévoir la compatibilité des données existantes (JSON, migrations, valeurs par défaut).
5. Lister les tests nécessaires (cas heureux, erreurs, limites, responsive).

### 13.2 Ordre d’implémentation

1. **Modèle(s)** : champs, enums, `copyWith`, JSON.
2. **Service** : calculs, validations, cas limites.
3. **Controller/Repository** : opérations atomiques, persistance, gestion d’erreur.
4. **UI** : vue, éditeur, dialogues, états chargement/vide/erreur.
5. **Aide** : sujet d’aide contextuelle et libellés courts.
6. **Tests** : service, controller, widget, responsive.
7. **Documentation** : `UTILISATION.md`, `README.md`, notes de version si livraison.
8. **Vérification** : format, analyse, tests, build si possible.

### 13.3 Exemple : nouvelle entité « Projet »

1. `models/project_model.dart` : id, nom, montant cible, date, statut, `copyWith`, JSON.
2. Ajouter la liste au modèle agrégat (ex. `FinanceData`) avec valeur par défaut vide pour les anciennes données.
3. `services/project_service.dart` : validation du nom unique, calcul de progression, interdiction de suppression si lié.
4. `controllers/finance_controller.dart` : `saveProject`, `deleteProject` via `mutate`.
5. `views/projects/projects_view.dart`, `project_editor.dart` avec `ResponsiveEditorDialog`.
6. Ajouter un sujet dans `context_help.dart` et un visuel de destination si menu.
7. Tests : JSON rétrocompatible, validation, suppression liée, widget petite taille.
8. Docs + release.

### 13.4 Definition of Done

- [ ] `dart format` appliqué.
- [ ] `flutter analyze` sans erreur ni warning.
- [ ] Tests ajoutés et suite complète verte.
- [ ] Aucune régression de données anciennes.
- [ ] Responsive testé aux tailles critiques.
- [ ] Textes français courts et sans jargon.
- [ ] Aide mise à jour si l’écran est complexe.
- [ ] Docs mises à jour si comportement visible.
- [ ] Pas de secret ajouté au dépôt.

---

## 14. Tests et qualité

### 14.1 Pyramide de tests

- **Unitaires modèles/services** : conversions, calculs, validations, JSON, cas limites.
- **Services de stockage/chiffrement** : aller-retour, mauvaise clé, corruption, limites de taille, sauvegarde avant reset.
- **Controllers** : overrides de services/repositories, sérialisation des mutations, changement de session.
- **Widgets** : onboarding, dialogues, éditeurs, sélections, tailles critiques.
- **Rapports** : génération PDF/XLSX/CSV valide et lisible, période/devise respectées.
- **Intégration** (si utile) : parcours setup → déverrouillage → création → export.

### 14.2 Outils de test

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

- Test ciblé rapide : `flutter test test/widgets/onboarding_test.dart`.
- Fixtures partagées dans `test/helpers/fixtures.dart` ; ne pas dupliquer des données valides dans chaque test.
- Les tests ne doivent pas dépendre de l’horloge réelle : injecter `DateTime` ou utiliser une date fixe.
- Les tests de widgets doivent fixer `tester.view.physicalSize` et `devicePixelRatio`, puis les restaurer dans `tearDown`.

### 14.3 Tests de régression clés à avoir

- Anciennes préférences lisibles avec valeurs par défaut.
- Catégorie utilisée : interdiction de changer son type.
- Changement de contexte : archivage sans perte d’historique.
- Document orphelin / lien cassé refusé.
- Sauvegarde avant reset : échec sans effacement.
- Export : période, devise, montants lisibles, pas de snapshot caché.
- Onboarding : se parcourt, se saute, ne bloque pas après validation.
- Responsive : 320×568, 390×700, 800×600, 1280×720, texte 1.5/2.0.

### 14.4 Qualité continue

- Corriger les warnings plutôt que les ignorer.
- Limiter les `// ignore:` avec justification.
- Revoir les diffs avant commit (`git diff --check`).
- Ne pas laisser de tests temporaires ou de fichiers de debug.
- Nettoyer les captures/temp locaux avant commit.

---

## 15. CI/CD multi-plateforme et signatures

### 15.1 Structure du workflow

Un workflow GitHub Actions déclenché sur :

- `push` sur `main` (build/test + déploiement de la page) ;
- tags `v*` (build complet + release GitHub) ;
- `workflow_dispatch` si besoin.

Jobs type :

1. **quality** : format, analyse, tests.
2. **windows** : build Windows, installateur Inno Setup, MSIX, signature conditionnelle.
3. **linux** : build Linux, archive `.tar.gz`.
4. **macos** : build macOS, détection d’architecture via `lipo`, `.app`/`.zip`/`.dmg`, signature/notarisation conditionnelle.
5. **android** : build APK release, signature keystore ou fallback debug.
6. **release** : crée la release sur le tag, joint Windows/Linux et notes initiales.
7. **publish_extra_assets** : joint Android/macOS, met à jour les notes.
8. **deploy-pages** : publie `docs/` sur GitHub Pages.

### 15.2 Règles de versions

Avant de taguer :

- `pubspec.yaml` : `version: x.y.z+build` ;
- `msix_config.msix_version` : `x.y.z.0` ;
- `msix_config.output_name` : `MonApp-x.y.z-x64` ;
- workflow : notes de version et noms mis à jour si codés en dur ;
- `README.md`, `INSTALLATION.md`, `UTILISATION.md`, `index.html` : version/liens mis à jour ;
- tag Git `vx.y.z` aligné avec `pubspec.yaml`.

Ne jamais déplacer un tag pendant qu’une release CI est en cours : cela peut créer deux runs concurrents et des assets incohérents. Si une correction arrive après le début de la release, publier une version suivante.

### 15.3 Windows

- Installateur Inno Setup : icône, nom, éditeur, langue, bannière/logo si disponible.
- MSIX : `identity_name`, `publisher`, `publisher_display_name`, logo, version.
- Signature conditionnelle :
  - si `WINDOWS_PFX_BASE64` et `WINDOWS_PFX_PASSWORD` existent : signer installateur + MSIX avec le PFX fourni et exporter `MonApp-Publisher.cer` ;
  - sinon : certificat de test auto-signé au nom de l’éditeur, exporté `MonApp-Release-Test.cer`.
- Ne jamais commiter PFX, mot de passe ou clé privée.
- Documenter l’approbation du certificat dans `TrustedPeople` pour MSIX local.
- Vérifier que le MSIX et l’installateur portent la même version que le tag.

### 15.4 macOS

- Conserver les droits `Release.entitlements` de Xcode (sandbox, fichiers choix utilisateur).
- **Ne pas** remplacer la signature Xcode par un `codesign --deep --force` inconditionnel : cela écrase les entitlements.
- Détecter l’architecture réelle du binaire avec `lipo` (`universal`, `arm64`, `x64`) et nommer les fichiers `${APP}-${VERSION}-macos-${ARCH}.dmg/.zip`.
- Signature conditionnelle :
  - si `MACOS_CERTIFICATE_P12`, `MACOS_CERTIFICATE_PASSWORD`, `MACOS_TEAM_ID` : importer le certificat Developer ID, signer avec `--options runtime --timestamp` ;
  - si `MACOS_NOTARY_APPLE_ID` + `MACOS_NOTARY_PASSWORD` (et `MACOS_NOTARY_TEAM_ID` éventuel) : notariser et agrafer app + DMG via `notarytool`/`stapler` ;
  - sinon : signature ad hoc, build de test clairement signalée.
- DMG : inclure `Installer MonApp.command` (copie vers Applications, retire la quarantaine du dossier installé) et `LISEZMOI-macOS.txt` (architecture détectée, état de signature).
- Tester le script sur le runner macOS à chaque évolution ; ne pas supposer qu’il fonctionne sans CI.

### 15.5 Linux

- Bundle Flutter + archive `.tar.gz` x64.
- Indiquer les prérequis (GTK 3, `libsecret`, etc.) dans `INSTALLATION.md`.
- Archive non signée par défaut ; fournir SHA-256.

### 15.6 Android

- `android/app/build.gradle.kts` : configuration de signature release lisant les secrets/keystore si présents, sinon fallback clé de débogage.
- Ne jamais commiter keystore ou mots de passe.
- Documenter que le fallback debug convient aux tests/personnel, pas au Play Store.
- Vérifier permissions, nom de fichier `MonApp-x.y.z.apk`, taille et checksum.

### 15.7 Secrets de signature (exemples de noms)

| Plateforme | Secrets | Effet |
| --- | --- | --- |
| Windows | `WINDOWS_PFX_BASE64`, `WINDOWS_PFX_PASSWORD` | Signature éditeur ; sinon certificat de test |
| macOS | `MACOS_CERTIFICATE_P12`, `MACOS_CERTIFICATE_PASSWORD`, `MACOS_TEAM_ID`, `MACOS_KEYCHAIN_PASSWORD` (optionnel), `MACOS_NOTARY_APPLE_ID`, `MACOS_NOTARY_PASSWORD`, `MACOS_NOTARY_TEAM_ID` (optionnel) | Developer ID + notarisation ; sinon ad hoc |
| Android | `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | APK release signé ; sinon debug |

- Les secrets sont configurés dans GitHub **Settings → Secrets and variables → Actions**.
- Encoder les fichiers en base64 sans retours à la ligne (`base64 -w0` / `[Convert]::ToBase64String(...)`).
- Documenter dans le README/INSTALLATION que sans secrets, les paquets sont des builds de test.

### 15.8 Checksums et release

- Générer `SHA256SUMS-windows.txt`, `SHA256SUMS-macos.txt`, `SHA256SUMS-linux.txt`, `SHA256SUMS-android.txt`.
- Joindre les certificats publics `.cer` et fichiers d’aide (`LISEZMOI-Windows.txt`, etc.).
- Notes de version : nouveautés courtes, noms exacts des fichiers, résultats des jobs, rappel des secrets.
- Vérifier après publication via API/gh : assets attendus, release non draft, notes à jour, page déployée.

---

## 16. Documentation et site vitrine

### 16.1 Fichiers de documentation

- `README.md` : présentation, téléchargements, développement, CI, auteur, limites.
- `docs/INSTALLATION.md` : par plateforme, prérequis, signature, secrets, vérification d’intégrité.
- `docs/UTILISATION.md` : guide utilisateur par contexte, onboarding, concepts, imports/exports, sécurité.
- `docs/PROJECT_BRIEF.md` : spécification du projet (non fourni par défaut).
- `docs/index.html` : page de téléchargement statique.

### 16.2 Site statique

- HTML/CSS/JS autonome, sans CDN lourd si possible (ex. retirer Tailwind CDN et écrire un CSS propre).
- Design sobre : typographie lisible, palette maîtrisée, pas d’effets « IA » (motifs à outrance, ombres dures, néon, faux graphiques).
- Section héros avec un aperçu honnête de l’interface (« données fictives » si besoin).
- Cartes de téléchargement générées depuis l’API GitHub Releases ; fallback vers la dernière release si l’API échoue.
- Liens de notes de version, installation, GitHub, thème clair/sombre/système.
- Responsive vérifié à 320, 390, 600, 900, 1280, 1440, 1920 et ultra-large ; pas de débordement horizontal.
- Accessibilité : contrastes, focus visible, alt, aria, `prefers-reduced-motion`, navigation clavier.
- Le JS ne doit pas dépendre d’un framework ; rester simple et testable.
- Mettre à jour les placeholders/version lors de chaque release ; les liens pointent vers la dernière release GitHub plutôt qu’un numéro figé.

### 16.3 Rédaction

- Français clair, phrases courtes, tutoiement ou vouvoiement cohérent (choisir et tenir).
- Décrire ce que fait l’app, ce qu’elle ne fait pas, et les limites.
- Pas de certifications ou superlatifs non prouvés.
- Les exemples chiffrés doivent être cohérents avec le domaine.
- Mettre à jour la doc dans le même commit que le comportement.

---

## 17. Prompts IA réutilisables

> Ces prompts sont fournis pour être copiés dans OpenCode ou un autre agent. Adapter les placeholders `[...]`. Toujours demander à l’agent de lire le guide et le brief avant de coder.

### 17.1 Prompt de démarrage complet (nouveau projet)

Voir aussi `PROMPT_BASE.md` fourni à côté de ce guide.

```text
Tu es l’agent de développement principal du projet [NOM_PROJET].

Contexte :
- Plateformes cibles : [Windows/macOS/Linux/Android/iOS/Web]
- Domaine : [décrire en 2–4 phrases]
- Utilisateurs : [qui]
- Données sensibles : [oui/non, lesquelles]
- Langue de l’interface : [français]
- Stockage : local-first, chiffré, sans compte en ligne obligatoire
- Stack imposée : Flutter, Riverpod 3, go_router, Drift, flutter_secure_storage, cryptography
- Guide de référence : docs/FLUTTER_RIVERPOD_COOKIECUTTER.md
- Brief : docs/PROJECT_BRIEF.md

Avant de coder :
1. Lis le guide et le brief.
2. Liste les questions bloquantes éventuelles (maximum 5) ; si aucune, propose un plan court.
3. Ne copie aucun domaine métier d’un autre projet (pas de finances, dîme, etc. sans lien avec le brief).

Travail demandé (étape 1 — socle uniquement) :
- initialiser l’architecture de dossiers du guide ;
- mettre en place les thèmes clair/sombre, le routeur, le shell adaptatif et les composants de base ;
- mettre en place les préférences locales, l’onboarding ignorable et l’échelle responsive ;
- créer les modèles et services minimaux du domaine, sans écrans métier complexes ;
- ajouter les tests de base (modèles/services, onboarding, responsive) ;
- vérifier dart format, flutter analyze et flutter test.

Contraintes :
- UI sobre, lisible, sans surcharge décorative ni jargon ;
- aucune donnée sensible en clair ;
- pas de secret dans le dépôt ;
- pas de refactor massif hors périmètre ;
- termine par un résumé des fichiers créés/modifiés, des tests exécutés et des points restants.
```

### 17.2 Prompt « ajouter une fonctionnalité »

```text
Contexte : projet [NOM_PROJET]. Lis docs/FLUTTER_RIVERPOD_COOKIECUTTER.md et docs/PROJECT_BRIEF.md.

Fonctionnalité demandée :
[description utilisateur]

Contraintes :
- respecte l’arborescence et les règles de dépendance du guide ;
- commence par les modèles et règles métier + validation, puis repository/controller, puis UI ;
- préserve la compatibilité des données existantes (valeurs par défaut, migrations) ;
- gère chargement, vide, erreur et succès ;
- ajoute ou mets à jour les tests (règles, cas limites, widget responsive) ;
- mets à jour l’aide contextuelle et la documentation si le comportement est visible ;
- ne modifie pas les fichiers hors périmètre sans justification ;
- exécute dart format, flutter analyze et flutter test avant de conclure.

Rends compte des décisions prises, des fichiers touchés et des vérifications.
```

### 17.3 Prompt « corriger un bug »

```text
Contexte : projet [NOM_PROJET]. Lis le guide et le brief.

Bug observé :
- Étapes de reproduction : [...]
- Comportement attendu : [...]
- Comportement actuel : [...]
- Plateforme/version : [...]

Consignes :
1. Reproduis ou identifie la cause racine dans la couche appropriée (modèle/service/repository/controller/UI).
2. Corrige au bon niveau, sans rustine UI si la cause est métier ou données.
3. Ajoute un test de non-régression.
4. Vérifie les cas limites proches et la compatibilité des données existantes.
5. Lance format, analyze et tests.
6. Explique brièvement la cause et la correction.
```

### 17.4 Prompt « audit UI sobre et responsive »

```text
Audit de l’interface [NOM_PROJET] par rapport au guide docs/FLUTTER_RIVERPOD_COOKIECUTTER.md.

Vérifie :
- lisibilité et hiérarchie visuelle : pas de surcharge, pas d’effet gratuit, pas de texte technique inutile ;
- cohérence des palettes clair/sombre et contrastes ;
- responsive 320, 390, 600, 800, 1280, 1440, 1920 et échelle texte 2.0 sans débordement ;
- accessibilité (focus, semantics, cibles tactiles, reduced motion) ;
- aide contextuelle courte et utile ;
- cohérence des libellés français et des états vides/erreur ;
- absence de détails « IA » : faux graphiques, slogans, motifs à outrance, emojis décoratifs.

Ne fais pas de refactor massif. Propose d’abord une liste priorisée, puis applique les corrections validées avec tests/captures.
```

### 17.5 Prompt « préparer une release »

```text
Prépare la release [VERSION] du projet [NOM_PROJET].

1. Vérifie la cohérence de version : pubspec.yaml, msix_config, workflow, README, INSTALLATION, UTILISATION, docs/index.html, notes de version.
2. Mets à jour les notes de version avec les nouveautés courtes et les noms exacts des fichiers.
3. Vérifie que le tag v[VERSION] correspond à pubspec.yaml ([version+build]).
4. Lance dart format --output=none --set-exit-if-changed lib test, flutter analyze, flutter test.
5. Vérifie le workflow CI (Windows, Linux, macOS, Android, release, Pages) et les secrets attendus sans exposer leur valeur.
6. Commit, push sur main, crée et pousse le tag v[VERSION] uniquement après validation.
7. Surveille le run GitHub Actions jusqu’au succès, vérifie les assets, checksums, notes et le déploiement de la page.
8. Signale clairement toute limitation de signature (certificats de test, absence de secrets).
```

### 17.6 Prompt « revue de code »

```text
Relis le diff actuel du projet [NOM_PROJET] selon docs/FLUTTER_RIVERPOD_COOKIECUTTER.md.

Cherche :
- logique métier dans les vues ;
- accès direct au stockage/chiffrement hors repository ;
- erreurs Riverpod (ref.read dans build, absence de ref.mounted après await, mutations non sérialisées) ;
- régressions de compatibilité des données/JSON ;
- cas limites non testés ;
- secrets, données sensibles ou logs dangereux ;
- débordements UI et tailles non testées ;
- incohérences de version/doc.

Classe par gravité (bloquant, important, mineur) avec références de fichiers et correctifs proposés. Ne réécris pas tout sans demande.
```

---

## 18. Checklists

### 18.1 Nouveau projet

- [ ] `PROJECT_BRIEF.md` rédigé (domaine, profils, données sensibles, plateformes).
- [ ] Identifiants d’application (Android/iOS/Windows/macOS) définis.
- [ ] Arborescence du guide créée.
- [ ] `analysis_options.yaml` et lints activés.
- [ ] Thème clair/sombre + palette par défaut.
- [ ] `go_router` + shell adaptatif + 4/5 destinations max.
- [ ] `AdaptiveDisplay` et bornes de test responsive.
- [ ] `AppPreferences` + onboarding ignorable.
- [ ] Repository + chiffrement + sauvegarde locale testés dès le socle.
- [ ] Composants de base (`PageHeading`, `SectionCard`, `InfoBanner`, `EmptyState`, `ResponsiveEditorDialog`).
- [ ] Tests unitaires et widgets de base verts.
- [ ] Workflow CI minimal (format/analyze/test).
- [ ] README initial avec limites et commandes.

### 18.2 Avant chaque commit

- [ ] `dart format` passé.
- [ ] `flutter analyze` sans issue.
- [ ] Tests ciblés ajoutés/mis à jour et suite verte.
- [ ] Pas de fichier temporaire, capture, `.env`, certificat ou secret.
- [ ] Pas de refactor hors périmètre.
- [ ] Message de commit clair (quoi + pourquoi).

### 18.3 Avant release

- [ ] Version cohérente partout et tag aligné.
- [ ] Docs et notes de version à jour.
- [ ] `index.html` vérifié aux tailles critiques.
- [ ] Assets de marque et icônes régénérés si modifiés.
- [ ] Workflow testé (ou relu) avec les éventuels secrets.
- [ ] `git diff --check` propre.
- [ ] Commit push sur `main`, puis tag poussé.
- [ ] Run CI surveillé jusqu’au bout ; assets et checksums vérifiés.
- [ ] Limitations de signature transparentes dans la release.

### 18.4 Sécurité et confidentialité

- [ ] Aucun secret dans le dépôt (PFX, keystore, mot de passe, token).
- [ ] Données sensibles chiffrées au repos.
- [ ] Fichiers joints limités, noms validés, temporaires nettoyés.
- [ ] Export/sauvegarde : distinction clair/chiffré expliquée.
- [ ] Suppression destructive : confirmation + sauvegarde préalable.
- [ ] Logs sans données sensibles.
- [ ] Fallback mot de passe si biométrie indisponible.

### 18.5 Responsive et accessibilité

- [ ] 320×568, 390×700, 600×480, 800×600, 1280×720, 1440+ testés.
- [ ] Texte 1.5 et 2.0 sans débordement.
- [ ] Clavier mobile ouvert géré.
- [ ] Contrastes clair/sombre vérifiés.
- [ ] Focus visible, labels semantics, cibles tactiles.
- [ ] Reduced motion respecté.
- [ ] Aucun `RenderFlex overflow` / assertion.

---

## 19. Anti-patterns et pièges connus

### 19.1 Riverpod

- `ref.watch` dans un callback ou `ref.read` dans `build` pour une dépendance réactive.
- Créer un provider dans une méthode de widget ou un provider local non scopé.
- Mettre à jour `state` après un `await` sans `ref.mounted`.
- Laisser deux mutations concurrentes écrire l’agrégat dans le désordre.
- Mélanger `StateNotifier` et `AsyncNotifier` sans raison.
- Mettre un `BuildContext`, un `TextEditingController` ou un `GlobalKey` dans un provider.
- Faire d’un provider un dieu qui gère tout le métier et le stockage.

### 19.2 Flutter / UI

- `ListTile` dans un `Container`/`Card` décoré sans `Material(type: MaterialType.transparency)` : assertion `No Material widget found` ou `DecoratedBox` inattendue.
- Calculer des montants formatés dans les widgets (`toStringAsFixed`, concaténations de devises).
- Dialogues non scrollables qui débordent avec clavier ou texte agrandi.
- `Row`/`Column` avec enfants larges non `Flexible`/`Expanded`.
- Dépendre du `BuildContext` après un `await` sans vérifier `context.mounted`.
- Effets visuels tape-à-l’œil qui nuisent à la lisibilité ou imitent un template générique.
- Textes d’aide de 8 lignes dans une infobulle.

### 19.3 Données / métier

- Stocker ou logger des données sensibles en clair.
- Modifier un modèle ancien sans valeur par défaut → crash JSON au chargement.
- Supprimer une fiche référencée par l’historique au lieu de la désactiver/archiver.
- Compter deux fois un même mouvement (planification + saisie manuelle non liée).
- Confondre budget, compte, journal, planification et engagement : chaque outil a une question propre.
- Exporter un rapport avec des totaux non filtrés par période/devise.
- Mettre un instantané caché de restauration dans un rapport lisible ; la restauration complète appartient à la sauvegarde dédiée.
- Faire confiance aux noms de fichiers importés sans nettoyage.

### 19.4 CI/CD et signatures

- Recopier les fichiers Signing/secrets dans le dépôt.
- Remplacer la signature macOS avec `codesign --deep --force` sans conserver les entitlements.
- Supposer une architecture macOS unique : détecter via `lipo`.
- Déplacer un tag pendant un run de release.
- Oublier `msix_version` ou `output_name` lors d’un bump de version.
- Publier un fallback debug Android comme build de production sans le dire.
- Oublier de vérifier les assets finaux et les notes de version après le run.
- Tester un script shell macOS uniquement par lecture : le faire tourner sur le runner macOS.

### 19.5 Site / documentation

- Dépendre d’un CDN pour le rendu principal ou d’un script tiers non maîtrisé.
- Laisser des versions figées dans le HTML alors que les boutons pointent vers « latest ».
- Textes marketing avec promesses légales/comptables non tenues.
- Site non testé sur mobile 320/390 et ultra-large.
- Captures headless prises pour un viewport mobile alors que la largeur de layout est contrainte par la fenêtre Windows (vérifier via iframe/émulation).

---

## 20. Décisions par défaut et glossaire

### 20.1 Décisions par défaut

| Sujet | Décision par défaut |
| --- | --- |
| Architecture | Feature-first + couches modèles/services/repositories/controllers/views |
| State management | Riverpod 3 (`Notifier`, `AsyncNotifier`) |
| Navigation | `go_router` |
| Stockage local | Chiffré, local-first ; agrégat JSON chiffré ou tables Drift selon volume |
| Thème par défaut | Sobre, clair chaud + sombre, sans blanc pur |
| Palettes | 4 palettes + personnalisé ; presets legacy conservés si déjà enregistrés |
| Onboarding | 4 écrans, ignorable, affiché une seule fois, flag préservé |
| Aide | Bouton `?`, clic droit, appui long, infobulle 15 s, résumé ≤ 88 caractères |
| Échelle grand écran | Échelle coordonnée via `AdaptiveDisplay` |
| Tests | Unitaires services + controllers + widgets responsive ; suite verte avant commit |
| Documentation | README + INSTALLATION + UTILISATION + site statique + notes de version |
| Signature | Automatique si secrets, sinon fallback test/ad hoc/debug clairement signalé |
| Sécurité | Aucun secret dans le dépôt, chiffrement au repos, sauvegarde avant destruction |

### 20.2 Glossaire

- **Agrégat** : objet racine contenant toutes les données d’un profil/domaine (ex. `FinanceData`), sérialisé et chiffré.
- **Controller** : objet Riverpod qui expose l’état et les actions ; ne contient pas d’UI.
- **Repository** : couche d’accès au stockage (base, fichiers, chiffrement).
- **Service** : règles métier pures, sans dépendance UI ni Riverpod.
- **Provider** : déclaration Riverpod d’une dépendance ou d’un état.
- **Onboarding** : guide de premier lancement.
- **AdaptiveDisplay** : coordinateur d’échelle UI pour desktop/TV.
- **Fallback** : solution de repli quand un secret ou une permission manque.
- **Checksum** : empreinte SHA-256 d’un fichier publié.

---

## 21. Annexes : squelettes de fichiers

### 21.1 `lib/controllers/example_controller.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/example_data.dart';
import '../services/example_service.dart';

final exampleServiceProvider = Provider<ExampleService>(
  (ref) => const ExampleService(),
);

final exampleControllerProvider =
    AsyncNotifierProvider<ExampleController, ExampleData?>(
      ExampleController.new,
    );

class ExampleController extends AsyncNotifier<ExampleData?> {
  Future<void> _pending = Future.value();

  @override
  Future<ExampleData?> build() async {
    // Charger depuis le repository/session si nécessaire.
    return null;
  }

  Future<void> updateItem(ExampleData Function(ExampleData) update) {
    final operation = _pending.then((_) async {
      final current = state.requireValue;
      if (current == null) throw StateError('Données non chargées.');
      final next = update(current);
      ref.read(exampleServiceProvider).validate(next);
      // await repository.save(next);
      if (ref.mounted) state = AsyncData(next);
    });
    _pending = operation.catchError((Object _) {});
    return operation;
  }
}
```

### 21.2 `lib/services/example_service.dart`

```dart
import '../models/example_data.dart';

class ExampleService {
  const ExampleService();

  void validate(ExampleData data) {
    final seen = <String>{};
    for (final item in data.items) {
      final name = item.name.trim();
      if (name.isEmpty) {
        throw const FormatException('Le nom est obligatoire.');
      }
      if (!seen.add(name.toLowerCase())) {
        throw const FormatException('Ce nom existe déjà.');
      }
      if (item.amount < 0) {
        throw const FormatException('Le montant doit être positif.');
      }
    }
  }
}
```

### 21.3 `test/widgets/responsive_smoke_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('l’écran ne déborde pas sur les tailles critiques', (
    tester,
  ) async {
    for (final size in const [
      Size(320, 568),
      Size(390, 700),
      Size(800, 600),
      Size(1280, 720),
    ]) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SizedBox.shrink())),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Taille $size');
    }
  });
}
```

### 21.4 `PROJECT_BRIEF.md` — modèle minimal

```markdown
# Brief projet — [NOM]

## Problème
[En 2–3 phrases]

## Utilisateurs et contextes
- [Profil 1] : ...
- [Profil 2] : ...

## Entités principales
- [Entité] : champs, règles, relations

## Règles métier / invariants
- ...

## Sécurité et confidentialité
- Données sensibles : ...
- Chiffrement : ...
- Sauvegardes : ...

## Plateformes et distribution
- ...

## Imports / exports
- ...

## Ton et contraintes UI
- ...

## Hors périmètre
- ...
```

### 21.5 Rappel des commandes

```powershell
flutter pub get
flutter pub outdated
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run -d windows
flutter build windows --release
flutter build apk --release
flutter build linux --release
flutter build macos --release
```

### 21.6 Arborescence du kit réutilisable

Le kit fourni avec ce guide contient :

```text
flutter-riverpod-cookiecutter/
├── FLUTTER_RIVERPOD_COOKIECUTTER.md   # ce document
├── PROMPT_BASE.md                     # prompt prêt à copier
└── README.md                          # mode d’emploi rapide
```

La skill OpenCode associée est installée globalement sous :

```text
~/.config/opencode/skills/flutter-riverpod-cookiecutter/
├── SKILL.md
└── references/
    ├── FLUTTER_RIVERPOD_COOKIECUTTER.md
    └── PROMPT_BASE.md
```

Elle peut être invoquée avec `@flutter-riverpod-cookiecutter` ou chargée automatiquement lorsqu’on demande de démarrer un projet Flutter/Riverpod.
