import 'package:material_ui/material_ui.dart';

import '../../app/app_theme.dart';
import '../widgets/motif_surface.dart';
import '../widgets/prinvesta_logo.dart';

class _GuidePage {
  const _GuidePage({
    required this.title,
    required this.text,
    required this.icon,
    required this.color,
    this.rows = const [],
  });

  final String title, text;
  final IconData icon;
  final Color color;
  final List<({String need, String tool, IconData icon, Color color})> rows;
}

const _guidePages = <_GuidePage>[
  _GuidePage(
    title: 'Bienvenue sur Prinvesta',
    text: 'Vos finances personnelles ou d’entreprise, simplement et en privé sur cet appareil.',
    icon: Icons.auto_awesome_rounded,
    color: Color(0xFF2D4857),
  ),
  _GuidePage(
    title: 'Notez ce qui est réel',
    text: 'Comptes pour les soldes, Journal pour les recettes et dépenses. Chaque pièce peut être jointe.',
    icon: Icons.receipt_long_outlined,
    color: Color(0xFFD97706),
  ),
  _GuidePage(
    title: 'Prévoyez sans confondre',
    text: 'Une dépense déjà payée se note dans Journal. Pour le reste, choisissez selon votre besoin.',
    icon: Icons.event_repeat_outlined,
    color: Color(0xFF7C5CC4),
    rows: [
      (
        need: 'Je paie aujourd’hui',
        tool: 'Journal',
        icon: Icons.receipt_long_outlined,
        color: Color(0xFFAE7416),
      ),
      (
        need: 'Je veux une date ou un rappel',
        tool: 'Planification',
        icon: Icons.event_repeat_outlined,
        color: Color(0xFF7C5CC4),
      ),
      (
        need: 'Loyer ou abonnement mensuel',
        tool: 'Charges fixes',
        icon: Icons.home_work_outlined,
        color: Color(0xFFD97706),
      ),
      (
        need: 'Je fixe un plafond du mois',
        tool: 'Budget',
        icon: Icons.donut_large_outlined,
        color: Color(0xFF0E7490),
      ),
    ],
  ),
  _GuidePage(
    title: 'Protégez et partagez',
    text: 'Pièces chiffrées sur l’appareil. Rapports PDF, Excel ou CSV lisibles. Sauvegarde complète .prinvesta.',
    icon: Icons.shield_outlined,
    color: Color(0xFF24745E),
  ),
];

/// Guide affiché une seule fois au premier lancement, avant de laisser
/// l'utilisateur accéder à son espace.
class WelcomeGuide extends StatefulWidget {
  const WelcomeGuide({required this.onDone, super.key});
  final VoidCallback onDone;

  @override
  State<WelcomeGuide> createState() => _WelcomeGuideState();
}

class _WelcomeGuideState extends State<WelcomeGuide> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _guidePages.length - 1) {
      widget.onDone();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final last = _page == _guidePages.length - 1;
    return Material(
      color: palette.background,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: MotifSurface(
          intensity: 0.7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  palette.background,
                  Color.alphaBlend(
                    palette.primary.withValues(alpha: .08),
                    palette.background,
                  ),
                  palette.background,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
                    child: Row(
                      children: [
                        const PrinvestaLogo(markSize: 32, textSize: 19),
                        const Spacer(),
                        if (!last)
                          TextButton(
                            onPressed: widget.onDone,
                            child: const Text('Passer'),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _guidePages.length,
                      onPageChanged: (index) => setState(() => _page = index),
                      itemBuilder: (context, index) => _GuidePageView(
                        page: _guidePages[index],
                        index: index,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Row(
                          children: [
                            Row(
                              children: [
                                for (var i = 0; i < _guidePages.length; i++)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    margin: const EdgeInsets.only(right: 6),
                                    width: i == _page ? 24 : 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: i == _page
                                          ? palette.primary
                                          : palette.line,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                              ],
                            ),
                            const Spacer(),
                            FilledButton.icon(
                              onPressed: _next,
                              icon: Icon(
                                last
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                              label: Text(last ? 'Commencer' : 'Suivant'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuidePageView extends StatelessWidget {
  const _GuidePageView({required this.page, required this.index});
  final _GuidePage page;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark
        ? Color.lerp(page.color, Colors.white, .34)!
        : page.color;
    Color rowColor(Color color) =>
        dark ? Color.lerp(color, Colors.white, .3)! : color;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 108,
                height: 108,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .13),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: accent.withValues(alpha: .28)),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: .16),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Icon(page.icon, size: 52, color: accent),
              ),
              const SizedBox(height: 28),
              Text(
                page.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                page.text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: palette.muted,
                ),
              ),
              if (page.rows.isNotEmpty) ...[
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 430),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.line),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: .10),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      for (final (i, row) in page.rows.indexed) ...[
                        if (i > 0) Divider(height: 1, color: palette.line),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: rowColor(row.color)
                                      .withValues(alpha: .14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  row.icon,
                                  size: 18,
                                  color: rowColor(row.color),
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      row.need,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      row.tool,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: rowColor(row.color),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Astuce : créez la fiche, puis liez chaque paiement depuis Journal.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: palette.muted),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                '${index + 1} / ${_guidePages.length}',
                style: TextStyle(fontSize: 11, color: palette.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
