import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:calistenia_app/core/theme/theme.dart';
import 'package:calistenia_app/core/widgets/calistry_mark.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:calistenia_app/core/constants/app_pitch_steps.dart';
import 'package:calistenia_app/core/router/route_paths.dart';

/// Usa la tipografía global también en la portada.
TextStyle _landingStyle(
  BuildContext context, {
  required double fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
  double? letterSpacing,
}) {
  final base = Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
  return base.copyWith(
    fontSize: fontSize,
    fontWeight: fontWeight ?? FontWeight.w500,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

TextStyle _landingDisplay(BuildContext context, double fontSize) {
  final base = Theme.of(context).textTheme.displaySmall ?? const TextStyle();
  return base.copyWith(
    fontSize: fontSize,
    fontFamily: AppTheme.heroFont,
    fontWeight: AppTheme.heroWeight,
    color: Colors.white,
    letterSpacing: kIsWeb ? -fontSize * .035 : null,
    height: kIsWeb ? 1.1 : 1.05,
  );
}

/// Landing pública (pensada para Flutter Web). Marca: Calistry — calistenia + planning.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  static const _accent = Color(0xFF36F59A);
  static const _accentDim = Color(0xFF183D2D);
  static const _bg = Color(0xFF080D0B);
  static const _surface = Color(0xFF141C18);

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _scroll = ScrollController();
  final _featuresKey = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToFeatures() {
    final ctx = _featuresKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final split = width >= 760;
    final isNarrow = (split ? width * .60 : width) < 720;
    final content = SelectionArea(
      child: CustomScrollView(
        controller: _scroll,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(child: _LandingNav(isNarrow: isNarrow)),
          if (split)
            SliverToBoxAdapter(
                child: Padding(
                    padding: EdgeInsets.fromLTRB(
                        isNarrow ? 22 : 52, 36, isNarrow ? 22 : 52, 12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Kicker(),
                          const SizedBox(height: 14),
                          Text('Planifica tu semana.\nRegistra cada serie.',
                              style: _landingDisplay(
                                  context, kIsWeb ? (width * .038).clamp(30, 64) : (width * .035).clamp(30, 58))),
                          const SizedBox(height: 14),
                          Text(
                              'Crea rutinas de calistenia y consulta tus marcas para decidir cómo avanzar en la próxima sesión.',
                              style: _landingStyle(context,
                                  fontSize: kIsWeb && width >= 1200 ? 18 : 16,
                                  fontWeight: kIsWeb ? FontWeight.w400 : FontWeight.w500,
                                  height: 1.55,
                                  color: Colors.white70))
                        ])))
          else
            SliverToBoxAdapter(
                child: _Hero(
                    isNarrow: isNarrow, onScrollToFeatures: _scrollToFeatures)),
          SliverToBoxAdapter(
            key: _featuresKey,
            child: _LandingPitchSteps(isNarrow: isNarrow),
          ),
          SliverToBoxAdapter(child: _TrainingGallery(isNarrow: isNarrow)),
          SliverToBoxAdapter(
            child: _FeatureGrid(isNarrow: isNarrow),
          ),
          SliverToBoxAdapter(child: _ClosingCta(isNarrow: isNarrow)),
          const SliverToBoxAdapter(child: _Footer()),
        ],
      ),
    );
    return Scaffold(
        backgroundColor: LandingScreen._bg,
        body: SafeArea(
            child: split
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                        const Expanded(flex: 40, child: _TrainingPhoto()),
                        Expanded(flex: 60, child: content),
                      ])
                : content));
  }
}

class _TrainingPhoto extends StatelessWidget {
  const _TrainingPhoto();
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        Image.asset('assets/branding/training.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true),
        const DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xeb080D0B)],
                    stops: [.45, 1])),
            child: Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: FittedBox(
                        fit: BoxFit.scaleDown, child: _Headline(size: 60))))),
      ]);
}

class _Kicker extends StatelessWidget {
  const _Kicker();
  @override
  Widget build(BuildContext context) => const Text('CALISTENIA',
      style: TextStyle(
          color: LandingScreen._accent,
          fontSize: 12,
          letterSpacing: kIsWeb ? 1.8 : 3,
          fontWeight: FontWeight.w800));
}

class _Headline extends StatelessWidget {
  const _Headline({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Text.rich(
      const TextSpan(text: 'Tu cuerpo.\nTu ritmo.\n', children: [
        TextSpan(
            text: 'Tu progreso.',
            style: TextStyle(color: LandingScreen._accent))
      ]),
      style: _landingDisplay(context, size).copyWith(letterSpacing: -1.3));
}

class _LandingNav extends StatelessWidget {
  const _LandingNav({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 22 : 52,
        isNarrow ? 20 : 28,
        isNarrow ? 22 : 52,
        12,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(
            children: [
              Expanded(
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: const CalistryMark())),
              TextButton(
                onPressed: () => context.go('/login'),
                child: Text(
                  'Iniciar sesión',
                  style: _landingStyle(
                    context,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ),
              if (MediaQuery.sizeOf(context).width >= 760) ...[
                const SizedBox(width: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: LandingScreen._accent,
                      foregroundColor: const Color(0xFF04210F),
                      minimumSize: const Size(140, 48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  onPressed: () => context.go('/login?mode=signup'),
                  child: Text(
                    'Crear cuenta',
                    style: _landingStyle(
                      context,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF04210F),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.isNarrow,
    required this.onScrollToFeatures,
  });

  final bool isNarrow;
  final VoidCallback onScrollToFeatures;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    final inset = isNarrow ? 20.0 : 48.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Stack(alignment: Alignment.bottomLeft, children: [
        SizedBox(
            height: (width * .86).clamp(300, 440),
            width: double.infinity,
            child: Image.asset('assets/branding/training.png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                excludeFromSemantics: true)),
        const Positioned.fill(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
              Colors.transparent,
              Color(0x99080D0B),
              LandingScreen._bg
            ],
                        stops: [
              .26,
              .66,
              1
            ])))),
        Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Kicker(),
                      const SizedBox(height: 10),
                      _Headline(size: (width * .125).clamp(38, 60))
                    ])))
      ]),
      Padding(
          padding: EdgeInsets.fromLTRB(inset, 16, inset, 22),
          child: Text(
              'Diseña tu rutina de calistenia, planifica la semana y registra cada serie.',
              style: _landingStyle(context,
                  fontSize: 16, height: 1.5, color: Colors.white70))),
      Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: _HeroActions(onScrollToFeatures: onScrollToFeatures))
    ]);
  }
}

class _HeroActions extends StatelessWidget {
  const _HeroActions({required this.onScrollToFeatures});

  final VoidCallback onScrollToFeatures;

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < 520;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: LandingScreen._accent,
                foregroundColor: const Color(0xFF04210F),
                padding: EdgeInsets.symmetric(
                  horizontal: isNarrow ? 20 : 28,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => context.go('/login?mode=signup'),
              child: Text(
                'Crear cuenta',
                style: _landingStyle(
                  context,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF04210F),
                ),
              ),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white.withValues(alpha: 0.85),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                padding: EdgeInsets.symmetric(
                  horizontal: isNarrow ? 18 : 24,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: onScrollToFeatures,
              child: Text(
                'Cómo funciona',
                style: _landingStyle(
                  context,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LandingPitchSteps extends StatelessWidget {
  const _LandingPitchSteps({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    const steps = kAppPitchStepsList;
    return Center(
        child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 22 : 52, vertical: 32),
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: LayoutBuilder(builder: (context, box) {
                  final horizontal = box.maxWidth >= 650 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 18;
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tu calistenia en 5 pasos',
                            style:
                                _landingDisplay(context, isNarrow ? 24 : 30)),
                        const SizedBox(height: 24),
                        Wrap(children: [
                          for (final (i, step) in steps.indexed)
                            Container(
                                width: horizontal
                                    ? (box.maxWidth / steps.length)
                                        .floorToDouble()
                                    : box.maxWidth,
                                padding:
                                    const EdgeInsets.fromLTRB(0, 18, 16, 18),
                                decoration: const BoxDecoration(
                                    border: Border(
                                        top:
                                            BorderSide(color: Colors.white24))),
                                child: Flex(
                                    direction: horizontal
                                        ? Axis.vertical
                                        : Axis.horizontal,
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: horizontal
                                        ? CrossAxisAlignment.start
                                        : CrossAxisAlignment.center,
                                    children: [
                                      Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(step.icon,
                                                color: LandingScreen._accent,
                                                size: 26),
                                            const SizedBox(width: 12),
                                            Text('0${i + 1}',
                                                style: _landingStyle(context,
                                                    fontSize: 14,
                                                    color: Colors.white70,
                                                    fontWeight:
                                                        FontWeight.w700))
                                          ]),
                                      const SizedBox(width: 18, height: 14),
                                      Flexible(
                                          fit: FlexFit.loose,
                                          child: Text(step.text,
                                              style: _landingStyle(context,
                                                  fontSize: 16,
                                                  height: 1.35,
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w600)))
                                    ]))
                        ])
                      ]);
                }))));
  }
}

class _TrainingGallery extends StatelessWidget {
  const _TrainingGallery({required this.isNarrow});
  final bool isNarrow;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: isNarrow ? 22 : 52, vertical: 24),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Movimientos de calistenia',
                        style: _landingDisplay(context, isNarrow ? 24 : 28)),
                    const SizedBox(height: 16),
                    Row(children: [
                      for (final (asset, label) in const [
                        ('lever', 'Dominadas'),
                        ('bar', 'Muscle-up'),
                        ('strength', 'Flexiones')
                      ]) ...[
                        if (asset != 'lever') const SizedBox(width: 10),
                        Expanded(
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Stack(
                                    alignment: Alignment.bottomLeft,
                                    children: [
                                      AspectRatio(
                                          aspectRatio: isNarrow ? 0.67 : 0.88,
                                          child: Image.asset(
                                              'assets/branding/$asset.jpg',
                                              fit: BoxFit.cover,
                                              excludeFromSemantics: true)),
                                      const Positioned.fill(
                                          child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                            Colors.transparent,
                                            Color(0xF005100D)
                                          ],
                                                      stops: [
                                            .38,
                                            1
                                          ])))),
                                      Padding(
                                          padding:
                                              EdgeInsets.all(isNarrow ? 7 : 16),
                                          child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const SizedBox(
                                                        width: 24,
                                                        height: 3,
                                                        child: ColoredBox(
                                                            color: LandingScreen
                                                                ._accent)),
                                                    const SizedBox(height: 9),
                                                    Text(label,
                                                        style: _landingDisplay(
                                                            context,
                                                            isNarrow ? 17 : 22))
                                                  ])))
                                    ])))
                      ]
                    ])
                  ]))));
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    final cards = <({IconData icon, String t, String d})>[
      (
        icon: Icons.playlist_add_check_rounded,
        t: 'Rutinas',
        d: 'Crea, explora y reproduce series con ejercicios reales.',
      ),
      (
        icon: Icons.calendar_month_rounded,
        t: 'Calendario',
        d: 'Organiza tus sesiones y añade los horarios de tu entrenador.',
      ),
      (
        icon: Icons.school_outlined,
        t: 'Aula conectada',
        d: 'Asignaciones, mensajes y clases cuando tu centro las active.',
      ),
    ];

    return Padding(
      padding:
          EdgeInsets.fromLTRB(isNarrow ? 22 : 52, 8, isNarrow ? 22 : 52, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Todo en un solo flujo',
                style: _landingDisplay(context, 28),
              ),
              const SizedBox(height: 8),
              Text(
                'Menos apps sueltas. Más constancia.',
                style: _landingStyle(
                  context,
                  fontSize: 16,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 28),
              if (isNarrow)
                Column(
                  children: [
                    for (final c in cards) ...[
                      _FeatureTile(icon: c.icon, title: c.t, body: c.d),
                      const SizedBox(height: 14),
                    ],
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 18),
                      Expanded(
                        child: _FeatureTile(
                          icon: cards[i].icon,
                          title: cards[i].t,
                          body: cards[i].d,
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: LandingScreen._surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: LandingScreen._accent, size: 30),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: Colors.white.withValues(alpha: 0.55),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClosingCta extends StatelessWidget {
  const _ClosingCta({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.fromLTRB(isNarrow ? 22 : 52, 12, isNarrow ? 22 : 52, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [
                  LandingScreen._accentDim.withValues(alpha: 0.55),
                  LandingScreen._surface,
                ],
              ),
              border: Border.all(
                color: LandingScreen._accent.withValues(alpha: 0.25),
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(isNarrow ? 24 : 36),
              child: Column(
                children: [
                  Text(
                    '¿Listo para tu próxima sesión?',
                    textAlign: TextAlign.center,
                    style: _landingDisplay(
                      context,
                      isNarrow ? 24 : 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Entra con tu cuenta y sigue donde lo dejaste en móvil o web.',
                    textAlign: TextAlign.center,
                    style: _landingStyle(
                      context,
                      fontSize: 15,
                      height: 1.5,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: LandingScreen._accent,
                      foregroundColor: const Color(0xFF04210F),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => context.go('/login'),
                    child: Text(
                      'Ir al inicio de sesión',
                      style: _landingStyle(
                        context,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF04210F),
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

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(
              '© ${DateTime.now().year} Calistry',
              style: _landingStyle(
                context,
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.35),
              ),
            ),
            Text(
              '·',
              style: _landingStyle(
                context,
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
            TextButton(
              onPressed: () => context.push(kPrivacyPath),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white.withValues(alpha: 0.55),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(48, 48),
              ),
              child: Text(
                'Política de privacidad',
                style: _landingStyle(
                  context,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: LandingScreen._accent.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
