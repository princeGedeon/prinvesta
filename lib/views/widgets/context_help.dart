import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../shell/destinations.dart';

String conciseHelpText(String text, {int maxLength = 88}) {
  final clean = text.replaceAll('\n', ' ').trim();
  final end = clean.indexOf(RegExp(r'[.!?]'));
  var sentence = end == -1 ? clean : clean.substring(0, end + 1);
  if (sentence.length > maxLength) {
    sentence = '${sentence.substring(0, maxLength - 1).trimRight()}…';
  }
  return sentence;
}

class HelpTopic {
  const HelpTopic(
    this.title,
    this.purpose,
    this.example,
    this.difference,
    this.steps,
  );
  final String title, purpose, example, difference, steps;

  /// Version courte pour les infobulles : une phrase essentielle seulement.
  String get summary => conciseHelpText(purpose);
}

/// Infobulle colorée et concise, partagée par les menus et l'aide.
Tooltip helpTooltip(
  BuildContext context,
  String path, {
  required Widget child,
  String? label,
}) {
  final palette = context.appColors;
  final visual = destinationVisual(path, Icons.help_outline);
  final topic = helpFor(path);
  final foreground = palette.ink.computeLuminance() > .45
      ? Colors.black
      : Colors.white;
  return Tooltip(
    message: '${label ?? topic.title}\n${topic.summary}',
    waitDuration: const Duration(seconds: 15),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
    margin: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      color: palette.ink,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: visual.color.withValues(alpha: .78),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .22),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    textStyle: TextStyle(
      color: foreground,
      fontSize: 12,
      height: 1.35,
      fontWeight: FontWeight.w500,
    ),
    child: child,
  );
}

const helpTopics = <String, HelpTopic>{
  '/': HelpTopic(
    'Accueil',
    'Résumer ce qui est enregistré : argent courant, dépenses, engagements et échéances.',
    'Un solde positif ne signifie pas que tout est libre : certaines sommes sont déjà destinées aux charges, dettes ou projets.',
    'Les montants réels proviennent des comptes et du journal. Une prévision n’est pas une recette encaissée.',
    '1. Choisissez le mois.\n2. Vérifiez les comptes et le journal.\n3. Consultez les échéances.\n4. Ajustez le budget avant de dépenser.',
  ),
  '/budgets': HelpTopic(
    'Budget mensuel : prévoir et comparer',
    'Une enveloppe est un montant prévu pour une catégorie, pas un compte. Pour une dépense, c’est un plafond ; pour une recette, une attente ; pour une réserve, un objectif.',
    'Courses personnelles : plafond 50 000 FCFA, achats enregistrés 20 000 FCFA, budget restant 30 000 FCFA.\n\nEntreprise : frais de personnel prévus 1 000 EUR, paiements notés 600 EUR, reste prévu 400 EUR. Aucun argent n’est bloqué ou versé automatiquement.',
    'Budget = combien prévoir ?\nCompte = où est l’argent ?\nJournal = qu’est-ce qui a réellement eu lieu ?\nPlanification = quand faut-il agir ?\n\n« Reste à répartir » compare les revenus attendus aux budgets prévus. Ce n’est pas le solde bancaire. Chaque mois garde son propre budget.',
    '1. Choisissez le mois.\n2. Définissez les recettes attendues.\n3. Fixez les plafonds et objectifs par catégorie.\n4. Notez les paiements réels dans le Journal.\n5. Comparez prévu et réalisé.\n6. Utilisez Planification si vous avez besoin d’une date et d’un rappel.',
  ),
  '/accounts': HelpTopic(
    'Comptes : où se trouve l’argent ?',
    'Suivre les soldes des banques, espèces, Mobile Money et réserves. Chaque compte possède sa devise et un solde de départ daté.',
    'Banque : 1 200 EUR. Caisse : 50 000 FCFA. Les deux restent dans leur devise ; les totaux sont convertis avec les taux enregistrés.',
    'Un compte représente de l’argent. Un budget représente une intention. Un transfert entre deux de vos comptes ne constitue ni un revenu ni une dépense supplémentaire. Le solde initial est un repère de départ, pas une recette de la période.',
    '1. Ajoutez un compte et sa devise.\n2. Indiquez le solde réel à la date de départ.\n3. Enregistrez les opérations dans le Journal.\n4. Comparez régulièrement avec votre relevé bancaire.\n5. Réglez les taux de conversion dans Paramètres.',
  ),
  '/transactions': HelpTopic(
    'Journal : ce qui s’est réellement passé',
    'Enregistrer une recette, une dépense, un transfert ou un remboursement effectué. Les soldes sont recalculés depuis ces écritures.',
    'Entreprise : règlement fournisseur de 250 EUR, catégorie Achats fournisseurs, compte Banque, nom du fournisseur et facture jointe.\nPersonnel : courses payées en espèces, catégorie Courses et ticket joint.',
    'Un paiement prévu mais non réalisé va dans Planification. Une facture jointe prouve ou documente une écriture, mais son ajout seul ne crée aucun paiement bancaire.',
    '1. Choisissez la date et la catégorie.\n2. Saisissez le montant dans la devise du compte.\n3. Précisez le tiers si utile.\n4. Joignez la pièce.\n5. Enregistrez.\n6. Associez les remboursements à la bonne fiche de dette ou de prêt.',
  ),
  '/planning': HelpTopic(
    'Planification : quand faut-il agir ?',
    'Prévoir une opération datée, unique ou mensuelle, sans la compter immédiatement comme réalisée.',
    'Loyer ou salaire prévu chaque mois : indiquez la catégorie, le compte, le montant, la date et le mode de traitement.',
    'Manuel : vous comptabilisez quand c’est réalisé.\nAutomatique : Prinvesta crée l’écriture due, pas un paiement bancaire.\nNotification seulement : aucun ajout automatique au journal.\n\nAndroid/macOS : notifications système sous réserve des permissions. Windows/Linux : rappels dans l’application. Pas de relance quotidienne garantie jusqu’au règlement.',
    '1. Créez une planification.\n2. Choisissez une récurrence et une fin si nécessaire.\n3. Activez les rappels dans Paramètres.\n4. Vérifiez le Journal avant de comptabiliser manuellement.\n5. Désactivez la planification pour arrêter les prochaines échéances.',
  ),
  '/commitments/fixedCharge': HelpTopic(
    'Charges fixes : vos engagements récurrents',
    'Décrire une charge régulière : loyer, abonnement, assurance ou frais de fonctionnement. Une fiche permet de suivre les échéances et les paiements associés.',
    'Loyer : 500 EUR par mois. La fiche décrit l’engagement ; le paiement du mois est noté dans le Journal et lié à cette fiche.',
    'Fiche = engagement et suivi. Budget = plafond du mois. Journal = paiement réel. Planification = écriture prévue. Évitez de comptabiliser le même paiement à la fois manuellement et par une planification non associée.',
    '1. Créez la fiche.\n2. Précisez montant et fréquence.\n3. Enregistrez les paiements avec le lien vers la fiche.\n4. Consultez le reste à financer et les rappels.\n5. Désactivez au lieu de supprimer si la fiche a un historique.',
  ),
  '/commitments/debt': HelpTopic(
    'Dettes : ce que vous devez',
    'Suivre une somme due à une autre personne ou organisation : emprunt bancaire, dette fournisseur ou dette personnelle.',
    'Vous empruntez 2 000 EUR puis remboursez 300 EUR : la dette restante est de 1 700 EUR si aucun autre mouvement n’est enregistré.',
    'Emprunt reçu = argent reçu et dette accrue, pas chiffre d’affaires. Remboursement de dette = dette diminuée, pas une nouvelle recette. Les intérêts et frais se notent séparément en dépenses. Pour une somme que quelqu’un vous doit, utilisez Prêts accordés.',
    '1. Créez une fiche de dette avec le créancier.\n2. Renseignez le solde antérieur uniquement si la dette existait avant le suivi.\n3. Notez l’emprunt reçu ou les remboursements dans le Journal en liant la fiche.\n4. Ne doublez pas un solde antérieur par une seconde écriture initiale.',
  ),
  '/commitments/loan': HelpTopic(
    'Prêts accordés : ce qu’on vous doit',
    'Suivre les sommes prêtées à un tiers et les remboursements reçus.',
    'Vous avancez 400 EUR ; le tiers rembourse 100 EUR : votre créance restante est de 300 EUR.',
    'Une créance n’est pas l’argent actuellement sur votre compte. Un remboursement du capital n’est pas une vente. Si c’est vous qui devez rembourser, utilisez Dettes.',
    '1. Créez la fiche du débiteur.\n2. Notez le prêt accordé dans le Journal avec la bonne fiche.\n3. Notez chaque remboursement reçu et associez-le à la même fiche.\n4. Vérifiez l’échéance et le solde restant.',
  ),
  '/commitments/savingsGoal': HelpTopic(
    'Épargne, réserves et projets',
    'Définir un objectif à financer et suivre les montants mis de côté. En entreprise, cela peut être une réserve de trésorerie ou un projet d’équipement.',
    'Objectif matériel : 1 500 EUR. Vous mettez 200 EUR par mois sur un compte de réserve. L’objectif est une intention ; le solde du compte est de l’argent réel.',
    'Épargne = somme mise de côté, pas charge supplémentaire. Le paiement final du matériel est une dépense distincte quand il a lieu. Un compte de réserve, un objectif et un budget ne sont pas trois dépenses.',
    '1. Créez l’objectif et sa date cible.\n2. Précisez le compte source et le compte épargne pour les mouvements.\n3. Liez les versements à l’objectif.\n4. Pour un retrait, utilisez le mouvement d’épargne négatif prévu dans le formulaire.\n5. Notez l’achat réel seulement au paiement.',
  ),
  '/documents': HelpTopic(
    'Pièces et justificatifs',
    'Conserver et classer les factures, reçus, contrats et documents liés aux opérations, planifications ou fiches.',
    'Facture fournisseur : titre, numéro de facture, date, type Facture et lien vers le paiement ou la fiche concernée. Recherchez ensuite le fournisseur ou la référence.',
    'Ajouter une pièce n’ajoute aucun montant au Journal. Les pièces appartiennent au profil et à sa sauvegarde complète. Un rapport PDF/Excel ne transporte pas les fichiers joints. Une copie exportée est en clair.',
    '1. Ajoutez un fichier (5 Mo maximum).\n2. Classez-le avec une référence.\n3. Associez-le à un élément si nécessaire.\n4. Utilisez recherche, type ou mois pour le retrouver.\n5. Exportez le fichier pour le consulter dans un outil externe.',
  ),
  '/import-export': HelpTopic(
    'Exports : rapport ou sauvegarde ?',
    'Créer un rapport lisible PDF, Excel ou CSV avec période et devise au choix ; ou sauvegarder intégralement le profil.',
    'Rapport entreprise du 1er janvier au 31 mars en EUR, avec nom, logo et journal détaillé. Les recettes et dépenses ne couvrent que la période demandée.',
    'PDF = document à lire ou partager. Excel = tableaux exploitables. CSV = journal tabulaire. .prinvesta = sauvegarde complète chiffrée pour restaurer, avec les pièces. Les rapports ne sont ni des comptes annuels certifiés ni un logiciel de paie.',
    '1. Choisissez le format.\n2. Sélectionnez mois, période ou tout le journal.\n3. Choisissez la devise.\n4. Vérifiez les taux enregistrés.\n5. Choisissez le détail et le logo pour le PDF.\n6. Enregistrez dans un dossier privé.',
  ),
};

HelpTopic helpFor(String path) =>
    helpTopics[path] ??
    const HelpTopic(
      'Comprendre Prinvesta',
      'Séparer argent réel, budget prévu, échéances et justificatifs.',
      'Commencez par vos comptes, notez les mouvements réels, puis définissez un budget et des échéances.',
      'Le mode Simple masque des outils ; il ne supprime aucune donnée. Personnel et Entreprise utilisent le même moteur financier mais des catégories adaptées.',
      'Choisissez un sujet ci-dessous. Les explications sont aussi accessibles par le bouton ?, un clic droit ou un appui long sur les menus.',
    );

Future<void> showContextHelp(BuildContext context, String path) =>
    showDialog<void>(
      context: context,
      builder: (_) => _HelpPanel(initialPath: path),
    );

class HelpButton extends StatelessWidget {
  const HelpButton({required this.path, super.key});
  final String path;
  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final visual = destinationVisual(path, Icons.help_outline);
    return helpTooltip(
      context,
      path,
      label: 'Aide',
      child: IconButton(
        onPressed: () => showContextHelp(context, path),
        icon: Icon(Icons.help_outline, color: visual.color),
        style: IconButton.styleFrom(
          backgroundColor: palette.surface,
          side: BorderSide(color: visual.color.withValues(alpha: .28)),
        ),
      ),
    );
  }
}

class _HelpPanel extends StatefulWidget {
  const _HelpPanel({required this.initialPath});
  final String initialPath;
  @override
  State<_HelpPanel> createState() => _HelpPanelState();
}

class _HelpPanelState extends State<_HelpPanel> {
  late String _path = widget.initialPath;
  @override
  Widget build(BuildContext context) {
    final topic = helpFor(_path);
    final palette = context.appColors;
    final accent = destinationVisual(_path, Icons.help_outline).color;
    final narrow = MediaQuery.sizeOf(context).width < 760;
    return Align(
      alignment: Alignment.centerRight,
      child: Dialog(
        insetPadding: EdgeInsets.all(narrow ? 8 : 20),
        constraints: BoxConstraints(maxWidth: narrow ? 700 : 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 10),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.help_outline, color: accent, size: 20),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Text(
                      'Comprendre et bien utiliser',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer l’aide',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      key: ValueKey(_path),
                      initialValue: helpTopics.containsKey(_path)
                          ? _path
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Sujet'),
                      items: [
                        for (final entry in helpTopics.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              entry.value.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _path = value);
                      },
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Color.alphaBlend(
                          accent.withValues(alpha: .08),
                          palette.surface,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accent.withValues(alpha: .25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(topic.purpose),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _section(
                      'Exemple concret',
                      topic.example,
                      Icons.lightbulb_outline,
                      palette.positive,
                    ),
                    _section(
                      'À ne pas confondre',
                      topic.difference,
                      Icons.compare_arrows_rounded,
                      palette.warning,
                    ),
                    _section(
                      'Comment faire',
                      topic.steps,
                      Icons.checklist_rounded,
                      palette.primary,
                    ),
                    Text(
                      'Montants illustratifs. Aucun conseil fiscal, juridique ou de placement personnalisé.',
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, String body, IconData icon, Color color) {
    final palette = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            color.withValues(alpha: .06),
            palette.surface,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: .20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(body, style: const TextStyle(height: 1.4)),
          ],
        ),
      ),
    );
  }
}
