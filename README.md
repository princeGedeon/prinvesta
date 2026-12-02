# Prinvesta

Application Flutter de finances personnelles privées : budgets, engagements,
dîme et dons, comptes bancaires multiples et devises.

## Marque

Le logo Prinvesta unit un « P » et une courbe de croissance.

- `assets/branding/prinvesta-logo.svg` : version horizontale avec le nom.
- `assets/branding/prinvesta-mark.svg` : version carrée pour l'application.
- `assets/branding/prinvesta-mark.png` : rendu 1024 px.
- `lib/views/widgets/prinvesta_logo.dart` : composant Flutter utilisé dans
  l'écran de déverrouillage, la configuration et la barre latérale.

Pour régénérer les PNG, l'icône Windows et les icônes Android à partir du SVG :

```powershell
python scripts/generate_brand_assets.py
```

Le script utilise Microsoft Edge en mode headless pour un rendu net du SVG,
puis Pillow pour les différentes tailles.

## Devises et comptes

- Chaque compte possède sa propre devise : **FCFA**, **euro** ou **dollar**.
- Les comptes peuvent être rattachés à une banque (Société Générale,
  Boursorama, BNP Paribas, Crédit Agricole, Revolut, N26), à un service
  Mobile Money (Orange Money, MTN MoMo, Moov Money, Wave) ou à une caisse
  d'espèces / épargne.
- Le nom de l'établissement est personnalisable librement : aucun compte ni
  opérateur n'est imposé par défaut.
- Les montants restent stockés dans la devise du compte. Les totaux du tableau
  de bord sont convertis en FCFA avec les taux définis dans les paramètres.
- Les transferts entre comptes de devises différentes sont convertis
  automatiquement.
- Mobile Money figure parmi les moyens de paiement, sans être sélectionné par
  défaut.

## Vérifications

```powershell
flutter analyze
flutter test
flutter build windows
```
"# prinvesta" 
