import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:calistenia_app/core/constants/app_pitch_steps.dart';
import 'package:calistenia_app/core/router/route_paths.dart';
import 'package:calistenia_app/core/theme/clay.dart';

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
    fontWeight: FontWeight.w800,
    color: Colors.white,
    height: 1.05,
  );
}

/// Landing pública (pensada para Flutter Web). Marca: Calistry — calistenia + planning.
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  static const _accent = Color(0xFF3DFF9C);
  static const _accentDim = Color(0xFF1A4D35);
  static const _bg = Color(0xFF060D0D);
  static const _surface = Color(0xFF0E1B1A);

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
    final w = MediaQuery.sizeOf(context).width;
    final isNarrow = w < 820;

    return Material(
      color: LandingScreen._bg,
      child: Scaffold(
        backgroundColor: LandingScreen._bg,
        body: SelectionArea(
          child: CustomScrollView(
            controller: _scroll,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(child: _LandingNav(isNarrow: isNarrow)),
              SliverToBoxAdapter(
                child: _Hero(
                  isNarrow: isNarrow,
                  onScrollToFeatures: _scrollToFeatures,
                ),
              ),
              SliverToBoxAdapter(
                key: _featuresKey,
                child: _LandingPitchSteps(isNarrow: isNarrow),
              ),
              SliverToBoxAdapter(
                child: _PoseShowcase(isNarrow: isNarrow),
              ),
              SliverToBoxAdapter(
                child: _FeatureGrid(isNarrow: isNarrow),
              ),
              SliverToBoxAdapter(child: _ClosingCta(isNarrow: isNarrow)),
              const SliverToBoxAdapter(child: _Footer()),
            ],
          ),
        ),
      ),
    );
  }
}

class _LandingNav extends StatelessWidget {
  const _LandingNav({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 20 : 48,
        isNarrow ? 20 : 28,
        isNarrow ? 20 : 48,
        12,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(
            children: [
              Expanded(
                  child: Align(
                      alignment: Alignment.centerLeft, child: _LogoMark())),
              TextButton(
                onPressed: () => context.go('/login'),
                child: Text(
                  'Entrar',
                  style: _landingStyle(
                    context,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ),
              if (!isNarrow) ...[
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

class _LogoMark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.asset(
      Clay.logoAsset,
      height: 46,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => Text(
        'Calistry',
        style: _landingStyle(
          context,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colors.white,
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
    final photoHeight = (width * .67).clamp(210.0, 330.0);
    return Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1216),
            child: Stack(children: [
              Positioned(
                  top: 0,
                  right: 0,
                  left: isNarrow ? 0 : width.clamp(0, 1216) * .36,
                  bottom: isNarrow ? null : 0,
                  height: isNarrow ? photoHeight : null,
                  child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (rect) => LinearGradient(
                              begin: isNarrow
                                  ? Alignment.topCenter
                                  : Alignment.centerLeft,
                              end: isNarrow
                                  ? Alignment.bottomCenter
                                  : Alignment.centerRight,
                              colors: isNarrow
                                  ? const [
                                      Colors.white,
                                      Colors.white,
                                      Colors.transparent
                                    ]
                                  : const [
                                      Colors.transparent,
                                      Colors.white,
                                      Colors.white,
                                      Colors.transparent
                                    ],
                              stops: isNarrow
                                  ? const [0, .48, 1]
                                  : const [0, .32, .88, 1])
                          .createShader(rect),
                      child: Image.asset('assets/branding/training.png',
                          fit: BoxFit.cover, alignment: Alignment.topCenter))),
              Padding(
                  padding: EdgeInsets.fromLTRB(
                      inset,
                      isNarrow ? photoHeight - 48 : 68,
                      inset,
                      isNarrow ? 32 : 72),
                  child: FractionallySizedBox(
                      widthFactor: isNarrow ? 1 : .52,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                                const TextSpan(
                                    text: 'Tu cuerpo.\nTu ritmo.\n',
                                    children: [
                                      TextSpan(
                                          text: 'Tu progreso.',
                                          style: TextStyle(
                                              color: LandingScreen._accent))
                                    ]),
                                style: _landingDisplay(
                                        context,
                                        (width * (isNarrow ? .105 : .052))
                                            .clamp(32, isNarrow ? 42 : 56)
                                            .toDouble())
                                    .copyWith(letterSpacing: -1.8, height: 1)),
                            const SizedBox(height: 20),
                            ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 390),
                                child: Text(
                                    'Diseña tu rutina de calistenia, planifica la semana y registra tu progreso sesión a sesión.',
                                    style: _landingStyle(context,
                                        fontSize: 17,
                                        height: 1.45,
                                        color: Colors.white
                                            .withValues(alpha: .84)))),
                            const SizedBox(height: 28),
                            _HeroActions(
                                onScrollToFeatures: onScrollToFeatures),
                          ])))
            ])));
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
                horizontal: isNarrow ? 20 : 48, vertical: 32),
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: LayoutBuilder(builder: (context, box) {
                  final horizontal = box.maxWidth >= 1000 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 18;
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cómo funciona Calistry',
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

class _PoseShowcase extends StatelessWidget {
  const _PoseShowcase({required this.isNarrow});

  final bool isNarrow;

  static const _poseH = 168.0;
  static const _poseW = 118.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    const poses = Clay.poseAssets;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 20 : 48,
        8,
        isNarrow ? 20 : 48,
        40,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Entrena con ritmo',
                style: _landingDisplay(context, isNarrow ? 24 : 28),
              ),
              const SizedBox(height: 8),
              Text(
                'Combina ejercicios de fuerza, equilibrio y control en tu rutina.',
                style: _landingStyle(
                  context,
                  fontSize: 16,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 28),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      LandingScreen._surface,
                      LandingScreen._accentDim.withValues(alpha: 0.35),
                      LandingScreen._surface,
                    ],
                  ),
                  border: Border.all(
                    color: LandingScreen._accent.withValues(alpha: 0.18),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: isNarrow ? 20 : 28,
                    horizontal: isNarrow ? 8 : 16,
                  ),
                  child: isNarrow
                      ? SizedBox(
                          height: _poseH + 8,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            itemCount: poses.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: _gap),
                            itemBuilder: (context, i) => _PoseFigure(
                              asset: poses[i],
                              width: _poseW,
                              height: _poseH,
                            ),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final cellW = (constraints.maxWidth -
                                    _gap * (poses.length - 1)) /
                                poses.length;
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (var i = 0; i < poses.length; i++) ...[
                                  if (i > 0) const SizedBox(width: _gap),
                                  Expanded(
                                    child: _PoseFigure(
                                      asset: poses[i],
                                      width: cellW,
                                      height: 200,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PoseFigure extends StatefulWidget {
  const _PoseFigure({
    required this.asset,
    required this.width,
    required this.height,
  });

  final String asset;
  final double width;
  final double height;

  @override
  State<_PoseFigure> createState() => _PoseFigureState();
}

class _PoseFigureState extends State<_PoseFigure> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? 1.06 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: Image.asset(
            widget.asset,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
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
          EdgeInsets.fromLTRB(isNarrow ? 20 : 48, 8, isNarrow ? 20 : 48, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Organiza tus entrenamientos',
                style: _landingDisplay(context, 28),
              ),
              const SizedBox(height: 8),
              Text(
                'Tus rutinas, tu calendario y tus clases en un solo lugar.',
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
          EdgeInsets.fromLTRB(isNarrow ? 20 : 48, 12, isNarrow ? 20 : 48, 48),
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
                        fontWeight: FontWeight.w800,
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
