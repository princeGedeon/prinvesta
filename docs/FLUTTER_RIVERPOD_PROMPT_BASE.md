# Prompt de base — démarrer un projet Flutter + Riverpod avec le cookiecutter

Copie le bloc ci-dessous dans OpenCode (ou tout autre agent IA), remplace les `[...]`, puis envoie-le avec le guide `docs/FLUTTER_RIVERPOD_COOKIECUTTER.md` et ton `docs/PROJECT_BRIEF.md`.

Si tu utilises un autre projet que Prinvesta, commence par :

```text
Utilise la skill flutter-riverpod-cookiecutter et lis son guide de référence.
```

---

## 1. Version courte (à utiliser tous les jours)

```text
Tu es l’agent de développement principal de [NOM_PROJET].

Lis d’abord :
- docs/FLUTTER_RIVERPOD_COOKIECUTTER.md (conventions obligatoires)
- docs/PROJECT_BRIEF.md (domaine, règles, plateformes)

Résumé du projet :
- But : [2 phrases]
- Utilisateurs / profils : [ex. Personnel et Entreprise]
- Plateformes : [Windows, macOS, Linux, Android]
- Données sensibles : [oui/non, lesquelles ; stockage local-first chiffré]
- Langue UI : français
- Stack : Flutter + Riverpod 3 + go_router + Drift + flutter_secure_storage + cryptography

Ta mission : mettre en place le socle complet et testé, sans implémenter encore tous les écrans métier.

Ordre de travail :
1. Lire le guide et le brief, puis poser au maximum 5 questions bloquantes si nécessaire.
2. Créer l’arborescence et les fichiers de base.
3. Mettre en place thème clair/sombre, routeur, shell adaptatif, onboarding ignorable, échelle responsive, préférences locales.
4. Mettre en place le stockage local chiffré, les modèles minimaux, services, repository/controller de démonstration et sauvegarde de base.
5. Ajouter les composants UI réutilisables (PageHeading, SectionCard, InfoBanner, EmptyState, ResponsiveEditorDialog).
6. Ajouter les tests de base (modèles/services, onboarding, responsive) et vérifier :
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze
   flutter test
7. Terminer par : fichiers créés/modifiés, décisions prises, tests lancés, prochaines étapes.

Contraintes :
- architecture feature-first + couches modèles/services/repositories/controllers/views ;
- logique métier dans les services, pas dans les widgets ;
- aucune donnée sensible en clair, aucun secret dans le dépôt ;
- UI sobre, lisible, responsive, sans surcharge « style IA » ;
- ne pas copier le domaine métier d’un autre projet (pas de finances, dîme, etc. sans lien avec le brief) ;
- pas de refactor massif hors périmètre.
```

---

## 2. Version complète (première génération d’un projet)

```text
Tu es l’agent de développement principal de [NOM_PROJET]. Tu travailles en français pour les textes utilisateur et en anglais pour les identifiants de code.

=== CONTEXTE PROJET ===
- Nom : [NOM_PROJET]
- Description : [2–4 phrases]
- Utilisateurs / rôles : [ex. Personnel, Entreprise / client, admin]
- Problème principal : [description]
- Plateformes cibles : [Windows, macOS, Linux, Android, iOS, Web]
- Stockage : local-first, chiffré, aucun compte en ligne obligatoire sauf mention contraire
- Langue de l’interface : français
- Identifiant d’application : [android applicationId / ios bundle / windows identity]
- Nom de l’éditeur : [éditeur]
- Dépôt GitHub : [owner/repo]

=== DOCUMENTS À LIRE AVANT DE CODER ===
1. docs/FLUTTER_RIVERPOD_COOKIECUTTER.md
2. docs/PROJECT_BRIEF.md
Si un document manque, signale-le et demande-le avant de commencer.

=== STACK ===
- Flutter stable + Dart SDK compatible
- flutter_riverpod 3 (Notifier / AsyncNotifier, pas de StateNotifier pour du nouveau code)
- go_router
- drift + drift_flutter (ou stockage local chiffré si plus adapté au brief)
- flutter_secure_storage + cryptography
- intl, uuid, path_provider, path, file_picker
- flutter_lints, tests widget/unitaires
- imports UI : package:flutter/material.dart par défaut (ne pas mélanger avec material_ui)
- CI : GitHub Actions, packaging Windows/macOS/Linux/Android

=== ARCHITECTURE ATTENDUE ===
- lib/app : app.dart, app_router.dart, app_theme.dart, adaptive_display.dart
- lib/controllers : préférences, session, contrôleurs métier
- lib/core : database, formatters, validators, failures
- lib/models : modèles immuables avec copyWith/fromJson/toJson
- lib/repositories : accès stockage/chiffrement
- lib/services : règles métier pures, sans Flutter/Riverpod
- lib/views : shell, onboarding, auth, settings, écrans métier, widgets partagés
- test : modèles, services, repositories, widgets responsive
- tool : scripts de packaging
- docs : README, INSTALLATION, UTILISATION, PROJECT_BRIEF, guide cookiecutter

Règles de dépendance :
models/core < services < repositories < controllers < views
Aucune vue n’accède directement à la base ou aux fichiers.
Aucun service n’importe Flutter, Riverpod ou BuildContext.
Aucun controller n’importe de widget.

=== CE QUE TU DOIS METTRE EN PLACE (SOCLE) ===
1. Projet Flutter initialisé avec pubspec.yaml propre et lints activés.
2. Thème clair/sombre sobre avec tokens centralisés, 4 palettes max + personnalisé.
3. Routeur go_router + coquille adaptative (sidebar/barre haute/navigation mobile).
4. Préférences locales (thème, échelle, mode simple/avancé, onboardingSeen) avec AsyncNotifier et sauvegarde sérialisée.
5. Onboarding en 4 écrans courts, ignorable avec « Passer », affiché une seule fois après chargement des préférences.
6. AdaptiveDisplay : agrandissement coordonné textes/contrôles/icônes sur desktop/TV.
7. Stockage local chiffré + repository + sauvegarde/restauration minimale, avec tests du cas d’échec.
8. Modèles et service de démonstration du domaine (remplace les exemples Prinvesta par le domaine du brief).
9. Composants partagés : PageContent, PageHeading, SectionCard, InfoBanner, EmptyState, Metric, ResponsiveEditorDialog, SensitiveActionDialog, HelpButton/HelpPanel.
10. Aide contextuelle : ?, clic droit, appui long, infobulle 15 s, résumé ≤ 88 caractères.
11. Tests de base : modèles, service, repository/chiffrement, onboarding, responsive (320×568, 390×700, 800×600, 1280×720, texte 2.0).
12. Workflow CI minimal : format, analyse, tests ; build multi-plateforme et release à compléter ensuite.

=== QUALITÉ ET SÉCURITÉ ===
- Valider les entrées et les invariants dans les services, pas seulement dans l’UI.
- Sérialiser les mutations asynchrones ; vérifier ref.mounted après await ; ne pas mettre à jour l’état après changement de session.
- Préserver la compatibilité des anciennes données (valeurs par défaut, migrations).
- Chiffrer les données sensibles au repos ; ne jamais logger de secret, montant ou pièce jointe.
- Toute action destructive crée une sauvegarde ou demande une confirmation forte.
- Limiter les pièces jointes par taille/type et nettoyer les noms.
- Les rapports exportés sont lisibles et non chiffrés ; la sauvegarde complète est chiffrée et versionnée.
- Aucun secret dans le dépôt.

=== UI / UX ===
- Design sobre, lisible, accessible, sans surcharge ni effet gratuit.
- Pas de faux graphiques, pas de slogans, pas d’emojis décoratifs, pas de textes techniques dans les écrans.
- Libellés français courts ; aides concises ; états vide/erreur/chargement explicites.
- Responsive et sans débordement aux tailles testées ; dialogues scrollables ; clavier mobile géré.
- Respecter prefers-reduced-motion / MediaQuery.disableAnimations.
- Guides et infobulles orientés usage concret (ex. « payé aujourd’hui → Journal », « date/rappel → Planification », « loyer/abonnement → Charges fixes », « plafond → Budget »).

=== MÉTHODE ===
1. Lis le guide et le brief.
2. Pose au maximum 5 questions bloquantes ; sinon propose un plan court.
3. Implémente le socle par lots testables.
4. Lance dart format, flutter analyze et flutter test.
5. Corrige les erreurs avant de conclure.
6. Rends compte : fichiers créés/modifiés, décisions, tests exécutés, limites et prochaines étapes.

=== INTERDITS ===
- Copier sans adaptation un domaine métier d’un autre projet.
- Mettre de la logique métier dans les widgets.
- Mélanger plusieurs bibliothèques d’état ou de génération de code sans justification.
- Commiter secrets, keystores, certificats privés, données de test sensibles.
- Faire un refactor massif hors périmètre ou modifier des fichiers sans lien avec la demande.
```

---

## 3. Prompts courts suivants

### Ajouter une fonctionnalité

```text
Lis le guide et le brief. Implémente : [fonctionnalité].
Respecte : modèles/services/validation → repository/controller → UI → aide → tests → docs.
Gère chargement/vide/erreur, compatibilité des anciennes données et responsive.
Lance format, analyze et tests ; résume les fichiers touchés et les décisions.
```

### Corriger un bug

```text
Bug : [étapes, attendu, observé, plateforme/version].
Trouve la cause racine dans la bonne couche, corrige sans rustine UI, ajoute un test de non-régression, vérifie les cas limites proches et lance format/analyze/tests.
```

### Audit UI sobre et responsive

```text
Audite [écran/projet] selon le guide cookiecutter : hiérarchie, surcharge, palettes, contrastes, responsive 320→1920, texte 2.0, accessibilité, aide courte, anti-détails « IA ».
Propose une liste priorisée puis applique les corrections validées avec tests/captures. Pas de refactor massif.
```

### Préparer une release

```text
Prépare la release [VERSION] : cohérence pubspec/msix/workflow/docs, notes, tests, commit, push main, tag v[VERSION], surveillance CI, vérification des assets/checksums/notes/Pages.
N’expose jamais les valeurs des secrets ; signale les fallbacks de signature.
```

---

## 4. Où ranger ce prompt

- Dans le repo du projet : `docs/FLUTTER_RIVERPOD_PROMPT_BASE.md`.
- Dans le kit externe : `flutter-riverpod-cookiecutter/PROMPT_BASE.md`.
- Dans la skill OpenCode : `references/PROMPT_BASE.md`.

Quand le projet grandit, garder ce prompt comme **prompt de démarrage** ; utiliser ensuite les prompts courts ciblés plutôt que de renvoyer tout le prompt géant à chaque fois.
