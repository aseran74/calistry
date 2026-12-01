import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:calistenia_app/core/router/student_shell_routes.dart';
import 'package:calistenia_app/core/widgets/app_pitch_steps_panel.dart';
import 'package:calistenia_app/core/shell/student_shell_layout.dart';
import 'package:calistenia_app/core/theme/clay.dart';
import 'package:calistenia_app/core/api/api_providers.dart';
import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';
import 'package:calistenia_app/features/exercises/presentation/widgets/exercise_card.dart';
import 'package:calistenia_app/features/home/presentation/providers/home_provider.dart';
import 'package:calistenia_app/features/planning/presentation/providers/planning_provider.dart';
import 'package:calistenia_app/features/progress/presentation/providers/progress_provider.dart';
import 'package:calistenia_app/features/routines/domain/models/routine.dart';
import 'package:calistenia_app/features/routines/presentation/providers/routines_provider.dart';
import 'package:calistenia_app/features/routines/presentation/widgets/assigned_routine_summary_card.dart';
import 'package:calistenia_app/features/teachers/presentation/widgets/top_teachers_section.dart';

const _categories = [
  'fuerza',
  'movilidad',
  'cardio',
  'flexibilidad',
];

const _weekdayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static String _saludo() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  static String _labelCategory(String c) {
    switch (c) {
      case 'fuerza':
        return 'Fuerza';
      case 'movilidad':
        return 'Movilidad';
      case 'cardio':
        return 'Cardio';
      case 'flexibilidad':
        return 'Flexibilidad';
      default:
        return c;
    }
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  static String _formatDuration(int seconds) {
    if (seconds <= 0) return '0 min';
    final minutes = (seconds / 60).round();
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    if (remainingMinutes == 0) return '$hours h';
    return '$hours h $remainingMinutes min';
  }

  /// Conteos L→D de la semana actual (lun–dom).
  static List<int> _weeklySessionCounts(List<dynamic> progress) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final counts = List<int>.filled(7, 0);
    for (final e in progress) {
      final at = e.completedAt as DateTime?;
      if (at == null) continue;
      final day = DateTime(at.year, at.month, at.day);
      final diff = day.difference(monday).inDays;
      if (diff >= 0 && diff < 7) counts[diff]++;
    }
    return counts;
  }

  /// Distribución por categoría a partir de ejercicios destacados (o placeholders).
  static Map<String, double> _categoryShares(List<dynamic> featured) {
    final counts = <String, double>{
      for (final c in _categories) c: 0,
    };
    for (final ex in featured) {
      final raw = (ex.category as String?)?.toLowerCase().trim() ?? '';
      if (counts.containsKey(raw)) {
        counts[raw] = counts[raw]! + 1;
      }
    }
    final total = counts.values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) {
      return {
        for (final c in _categories) c: 1,
      };
    }
    return counts;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final featuredAsync = ref.watch(featuredExercisesProvider);
    final routinesAsync = ref.watch(routinesListProvider('mine'));
    final assignedRoutinesAsync = ref.watch(assignedRoutinesProvider);
    final progressAsync = ref.watch(userProgressListProvider);
    final statsAsync = ref.watch(userStatsProvider);
    final auth = ref.watch(authControllerProvider);

    final width = MediaQuery.sizeOf(context).width;
    final isWebWide = width >= 1000;

    final useBottom = StudentShellLayout.useBottomNavigationBar(context);
    final email = auth.session?.user.email ?? '';
    final displayName = email.contains('@')
        ? email.split('@').first
        : (email.isEmpty ? 'atleta' : email);

    return Scaffold(
      backgroundColor: Clay.canvas,
      appBar: AppBar(
        backgroundColor: Clay.canvas,
        title: useBottom
            ? SizedBox(
                height: 40,
                child: Image.asset(
                  Clay.logoAsset,
                  height: 40,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => const Text('calistry.'),
                ),
              )
            : Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Dashboard',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
        centerTitle: useBottom,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notificaciones',
            onPressed: () => context.push('/notifications'),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Buscar ejercicios y rutinas',
            onPressed: () => context.push('/search'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(featuredExercisesProvider);
          ref.invalidate(routinesListProvider('mine'));
          ref.invalidate(assignedRoutinesProvider);
          ref.invalidate(userProgressListProvider);
          ref.invalidate(userStatsProvider);
          ref.invalidate(topTeachersProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            isWebWide ? 28 : 16,
            isWebWide ? 16 : 8,
            isWebWide ? 28 : 16,
            StudentShellLayout.bodyBottomPadding(context),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1220),
              child: isWebWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHero(
                                context,
                                progressAsync,
                                statsAsync,
                                displayName: displayName,
                              ),
                              const SizedBox(height: 20),
                              _buildStatsRow(
                                context,
                                progressAsync,
                                statsAsync,
                              ),
                              const SizedBox(height: 20),
                              _buildChartsRow(
                                context,
                                progressAsync,
                                featuredAsync,
                              ),
                              const SizedBox(height: 20),
                              _ContinuarEntrenamiento(
                                onTap: () =>
                                    context.go(StudentShellRoutes.routines),
                              ),
                              const SizedBox(height: Clay.spaceMd),
                              _CategoryButton(
                                label: 'Planning semanal',
                                icon: Icons.calendar_month_outlined,
                                onTap: () =>
                                    context.go(StudentShellRoutes.planning),
                              ),
                              _buildAssignedRoutines(
                                context,
                                ref,
                                assignedRoutinesAsync,
                                auth,
                              ),
                              _buildRoutineOfTheDay(
                                context,
                                ref,
                                routinesAsync,
                              ),
                              _buildFeatured(context, featuredAsync),
                              const SizedBox(height: 26),
                              const TopTeachersSection(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildWeeklyProgress(
                                context,
                                progressAsync,
                                statsAsync,
                              ),
                              _buildCategories(context),
                              _buildCommunity(context, auth),
                              const SizedBox(height: 24),
                              const ClayCard(
                                padding: EdgeInsets.zero,
                                child: AppPitchStepsPanel(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHero(
                          context,
                          progressAsync,
                          statsAsync,
                          displayName: displayName,
                        ),
                        const SizedBox(height: 18),
                        _buildStatsRow(context, progressAsync, statsAsync),
                        const SizedBox(height: 18),
                        _buildChartsRow(
                          context,
                          progressAsync,
                          featuredAsync,
                        ),
                        const SizedBox(height: 18),
                        const ClayCard(
                          padding: EdgeInsets.zero,
                          child: AppPitchStepsPanel(),
                        ),
                        const SizedBox(height: 18),
                        _ContinuarEntrenamiento(
                          onTap: () => context.go(StudentShellRoutes.routines),
                        ),
                        const SizedBox(height: Clay.spaceMd),
                        _CategoryButton(
                          label: 'Planning semanal',
                          icon: Icons.calendar_month_outlined,
                          onTap: () => context.go(StudentShellRoutes.planning),
                        ),
                        _buildAssignedRoutines(
                          context,
                          ref,
                          assignedRoutinesAsync,
                          auth,
                        ),
                        _buildRoutineOfTheDay(context, ref, routinesAsync),
                        _buildFeatured(context, featuredAsync),
                        const SizedBox(height: 26),
                        const TopTeachersSection(),
                        _buildWeeklyProgress(
                          context,
                          progressAsync,
                          statsAsync,
                        ),
                        _buildCategories(context),
                        _buildCommunity(context, auth),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero(
    BuildContext context,
    AsyncValue<List<dynamic>> progressAsync,
    AsyncValue<Map<String, dynamic>> statsAsync, {
    required String displayName,
  }) {
    final progress = progressAsync.valueOrNull ?? const [];
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final totalSemana = progress.where((e) {
      final at = e.completedAt;
      return at != null && !at.isBefore(weekAgo);
    }).length;
    final stats = statsAsync.valueOrNull;
    final totalSesiones = stats?['total_sesiones'] as int? ?? totalSemana;
    final tiempoTotalSegundos = stats?['tiempo_total_segundos'] as int? ?? 0;
    final rachaActual = stats?['racha_actual'] as int? ?? 0;

    return _HeroPanel(
      saludo: _saludo(),
      displayName: displayName,
      totalSemana: totalSemana,
      totalSesiones: totalSesiones,
      tiempoTotal: _formatDuration(tiempoTotalSegundos),
      rachaActual: rachaActual,
    );
  }

  Widget _buildStatsRow(
    BuildContext context,
    AsyncValue<List<dynamic>> progressAsync,
    AsyncValue<Map<String, dynamic>> statsAsync,
  ) {
    final progress = progressAsync.valueOrNull ?? const [];
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final totalSemana = progress.where((e) {
      final at = e.completedAt;
      return at != null && !at.isBefore(weekAgo);
    }).length;
    final stats = statsAsync.valueOrNull;
    final totalSesiones = stats?['total_sesiones'] as int? ?? 0;
    final tiempoTotalSegundos = stats?['tiempo_total_segundos'] as int? ?? 0;
    final rachaActual = stats?['racha_actual'] as int? ?? 0;

    final items = [
      _StatTileData(
        label: 'Esta semana',
        value: '$totalSemana',
        accent: Clay.lime,
        icon: Icons.local_fire_department_rounded,
      ),
      _StatTileData(
        label: 'Total sesiones',
        value: '$totalSesiones',
        accent: Clay.peach,
        icon: Icons.fitness_center_rounded,
      ),
      _StatTileData(
        label: 'Tiempo total',
        value: _formatDuration(tiempoTotalSegundos),
        accent: Clay.cream,
        icon: Icons.timer_outlined,
      ),
      _StatTileData(
        label: 'Racha actual',
        value: '$rachaActual días',
        accent: Clay.mint,
        icon: Icons.bolt_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        if (wide) {
          return Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: _ClayStatCard(data: items[i])),
              ],
            ],
          );
        }
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(
                width: (constraints.maxWidth - 12) / 2,
                child: _ClayStatCard(data: item),
              ),
          ],
        );
      },
    );
  }

  Widget _buildChartsRow(
    BuildContext context,
    AsyncValue<List<dynamic>> progressAsync,
    AsyncValue<List<dynamic>> featuredAsync,
  ) {
    final weekly = progressAsync.when(
      data: (list) => _weeklySessionCounts(list),
      loading: () => List<int>.filled(7, 0),
      error: (_, __) => List<int>.filled(7, 0),
    );
    final shares = featuredAsync.when(
      data: _categoryShares,
      loading: () => {for (final c in _categories) c: 1.0},
      error: (_, __) => {for (final c in _categories) c: 1.0},
    );
    final hasRealWeekly = weekly.any((v) => v > 0);
    final featuredEmpty =
        featuredAsync.valueOrNull == null || featuredAsync.valueOrNull!.isEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = constraints.maxWidth < 760;
        final bar = _WeeklyOverviewChart(
          values: weekly,
          isPlaceholder: !hasRealWeekly,
        );
        final donut = _CategoryDonutChart(
          shares: shares,
          isPlaceholder: featuredEmpty,
        );
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              bar,
              const SizedBox(height: 12),
              donut,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 7, child: bar),
            const SizedBox(width: 12),
            Expanded(flex: 5, child: donut),
          ],
        );
      },
    );
  }

  Widget _buildAssignedRoutines(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<dynamic>> assignedRoutinesAsync,
    AuthController auth,
  ) {
    if (auth.isTeacher) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        const _SectionHeader(
          title: 'Asignadas por tu profesor',
          subtitle: 'Rutinas privadas que tus profesores han preparado para ti',
        ),
        const SizedBox(height: 10),
        assignedRoutinesAsync.when(
          loading: () => const _InfoPanel(
            icon: Icons.assignment_outlined,
            title: 'Cargando rutinas asignadas',
            subtitle: 'Buscando sesiones enviadas por tus profesores.',
          ),
          error: (_, __) => _InfoPanel(
            icon: Icons.cloud_off_outlined,
            title: 'No se pudieron cargar las asignadas',
            subtitle: 'Desliza hacia abajo para reintentar.',
            actionLabel: 'Ver rutinas',
            onAction: () => context.go(StudentShellRoutes.routines),
          ),
          data: (assigned) {
            if (assigned.isEmpty) {
              return _InfoPanel(
                icon: Icons.assignment_outlined,
                title: 'Aún no tienes rutinas asignadas',
                subtitle:
                    'Cuando un profesor te envíe una rutina aparecerá aquí.',
                actionLabel: 'Explorar profesores',
                onAction: () => context.push('/teachers'),
              );
            }
            final anyVisible = assigned.any(
              (it) => AssignedRoutineSummaryCard.parseRoutine(it) != null,
            );
            if (!anyVisible) {
              return _InfoPanel(
                icon: Icons.assignment_outlined,
                title: 'Rutina asignada no accesible',
                subtitle:
                    'Hay asignaciones pero no se pudieron cargar las rutinas.',
                actionLabel: 'Ir a rutinas',
                onAction: () => context.go(StudentShellRoutes.routines),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in assigned) ...[
                  AssignedRoutineSummaryCard(
                    item: Map<String, dynamic>.from(item),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildRoutineOfTheDay(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Routine>> routinesAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        const _SectionHeader(
          title: 'Rutina del día',
          subtitle: 'Tu siguiente sesión lista para arrancar',
        ),
        const SizedBox(height: 10),
        routinesAsync.when(
          loading: () => const _RoutineCardPlaceholder(),
          error: (_, __) => _InfoPanel(
            icon: Icons.cloud_off_outlined,
            title: 'No se pudo cargar la rutina del día',
            subtitle: 'Revisa tu conexión o crea una rutina nueva.',
            actionLabel: 'Crear rutina',
            onAction: () => context.push(StudentShellRoutes.routineCreate),
          ),
          data: (list) {
            final rutinaDelDia = list.isNotEmpty ? list.first : null;
            if (rutinaDelDia == null) {
              return _EmptyRoutineCard(
                onTap: () => context.push(StudentShellRoutes.routineCreate),
              );
            }
            final progress =
                ref.watch(userProgressListProvider).valueOrNull ?? [];
            final now = DateTime.now();
            final todayStart = DateTime(now.year, now.month, now.day);
            final todayEnd = todayStart.add(const Duration(days: 1));
            final isDoneToday = progress.any((e) {
              if (e.routineId != rutinaDelDia.id) return false;
              final at = e.completedAt;
              if (at == null) return false;
              return !at.isBefore(todayStart) && at.isBefore(todayEnd);
            });
            return _RutinaDelDiaCard(
              routine: rutinaDelDia,
              isDoneToday: isDoneToday,
              onTap: () => context.push(
                StudentShellRoutes.routinePlay(rutinaDelDia.id),
                extra: rutinaDelDia,
              ),
              onMarkDone: isDoneToday
                  ? null
                  : () async {
                      try {
                        await ref.read(apiClientProvider).saveProgress(
                              routineId: rutinaDelDia.id,
                              durationSeconds: null,
                              notes: null,
                            );
                        ref.invalidate(userProgressListProvider);
                        ref.invalidate(planningSlotsProvider);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Rutina marcada como hecha'),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error: $e'),
                          ),
                        );
                      }
                    },
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeatured(
    BuildContext context,
    AsyncValue<List<dynamic>> featuredAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        _SectionHeader(
          title: 'Destacados',
          subtitle: 'Movimientos clave para mantener el progreso',
          actionLabel: 'Ver todos',
          onAction: () => context.go(StudentShellRoutes.exercises),
        ),
        const SizedBox(height: 10),
        featuredAsync.when(
          loading: () => const _FeaturedPlaceholder(),
          error: (_, __) => _InfoPanel(
            icon: Icons.cloud_off_outlined,
            title: 'No se pudieron cargar los destacados',
            subtitle: 'Desliza para reintentar o abre el catálogo completo.',
            actionLabel: 'Ver ejercicios',
            onAction: () => context.go(StudentShellRoutes.exercises),
          ),
          data: (exercises) {
            if (exercises.isEmpty) {
              return _InfoPanel(
                icon: Icons.fitness_center,
                title: 'Todavía no hay destacados',
                subtitle:
                    'Explora el catálogo y vuelve aquí cuando haya novedades.',
                actionLabel: 'Ver ejercicios',
                onAction: () => context.go(StudentShellRoutes.exercises),
              );
            }
            return SizedBox(
              height: 230,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: exercises.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  final ex = exercises[index];
                  return SizedBox(
                    width: 186,
                    child: ExerciseCard(
                      exercise: ex,
                      onTap: () => context.push(
                        StudentShellRoutes.exerciseDetail(ex.id),
                        extra: ex,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeeklyProgress(
    BuildContext context,
    AsyncValue<List<dynamic>> progressAsync,
    AsyncValue<Map<String, dynamic>> statsAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const _SectionHeader(
          title: 'Progreso semanal',
          subtitle: 'Lo que ya has construido en los últimos días',
        ),
        const SizedBox(height: 10),
        progressAsync.when(
          loading: () => const _ProgressPlaceholder(),
          error: (_, __) => const _InfoPanel(
            icon: Icons.insights_outlined,
            title: 'Progreso no disponible',
            subtitle:
                'No pudimos leer tus sesiones de esta semana. Desliza para reintentar.',
          ),
          data: (list) {
            final now = DateTime.now();
            final weekAgo = now.subtract(const Duration(days: 7));
            final thisWeek = list.where((e) {
              final at = e.completedAt;
              return at != null && !at.isBefore(weekAgo);
            }).length;
            return statsAsync.when(
              loading: () => _ProgresoSemanalCard(
                sesionesSemana: thisWeek,
                totalSesiones: 0,
                rachaActual: 0,
              ),
              error: (_, __) => _ProgresoSemanalCard(
                sesionesSemana: thisWeek,
                totalSesiones: 0,
                rachaActual: 0,
              ),
              data: (stats) {
                final total = stats['total_sesiones'] as int? ?? 0;
                final rachaActual = stats['racha_actual'] as int? ?? 0;
                return _ProgresoSemanalCard(
                  sesionesSemana: thisWeek,
                  totalSesiones: total,
                  rachaActual: rachaActual,
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildCategories(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        const _SectionHeader(
          title: 'Categorías',
          subtitle: 'Entra rápido en el tipo de trabajo que te apetece hoy',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _categories.map((c) {
            final label = _labelCategory(c);
            return _CategoryButton(
              label: label,
              icon: _categoryIcon(c),
              onTap: () => context.go(
                StudentShellRoutes.exercisesWithCategory(c),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCommunity(BuildContext context, AuthController auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        const _SectionHeader(
          title: 'Comunidad',
          subtitle: 'Descubre profesores, mensajes y clases activas',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (auth.isTeacher)
              _CategoryButton(
                label: 'Panel profesor',
                icon: Icons.dashboard_customize_outlined,
                onTap: () => context.push('/teacher'),
              ),
            _CategoryButton(
              label: 'Profesores',
              icon: Icons.school_outlined,
              onTap: () => context.push('/teachers'),
            ),
            _CategoryButton(
              label: 'Mensajes',
              icon: Icons.chat_bubble_outline,
              onTap: () => context.push('/messages'),
            ),
            _CategoryButton(
              label: 'Directo',
              icon: Icons.live_tv_outlined,
              onTap: () => context.push('/live-classes'),
            ),
            if (!auth.isTeacher)
              _CategoryButton(
                label: 'Ser profesor',
                icon: Icons.person_add_alt_1,
                onTap: () => context.push('/teacher-application'),
              ),
          ],
        ),
      ],
    );
  }

  static IconData _categoryIcon(String category) {
    switch (category) {
      case 'fuerza':
        return Icons.bolt;
      case 'movilidad':
        return Icons.self_improvement;
      case 'cardio':
        return Icons.monitor_heart_outlined;
      case 'flexibilidad':
        return Icons.accessibility_new;
      default:
        return Icons.category_outlined;
    }
  }
}

class _StatTileData {
  const _StatTileData({
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
  });

  final String label;
  final String value;
  final Color accent;
  final IconData icon;
}

class _ClayStatCard extends StatelessWidget {
  const _ClayStatCard({required this.data});

  final _StatTileData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClayCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      radius: Clay.radiusLg,
      color: Clay.panelRaised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: data.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(data.icon, size: 20, color: data.accent),
          ),
          const SizedBox(height: Clay.spaceMd),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.55,
              height: 1.05,
            ),
          ),
          const SizedBox(height: Clay.spaceXs),
          Text(
            data.label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: Clay.inkMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyOverviewChart extends StatelessWidget {
  const _WeeklyOverviewChart({
    required this.values,
    required this.isPlaceholder,
  });

  final List<int> values;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final display = isPlaceholder ? const [2, 4, 3, 5, 3, 6, 2] : values;
    final maxY = (display.reduce((a, b) => a > b ? a : b) + 1).toDouble();

    return ClayCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      radius: Clay.radiusXl,
      color: Clay.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overview semanal',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isPlaceholder
                          ? 'Vista previa · sin sesiones esta semana'
                          : 'Sesiones completadas · semana actual',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Clay.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: isPlaceholder
                    ? 'Vista previa sin sesiones'
                    : 'Datos de la semana actual',
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(Clay.radiusPill),
                    border: Border.all(
                      color: Clay.lime.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    isPlaceholder ? 'Vista previa' : 'Esta semana',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Clay.lime.withValues(alpha: 0.95),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                maxY: maxY < 4 ? 4 : maxY,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBgColor: Clay.panelSoft,
                    getTooltipItem: (group, _, rod, __) {
                      return BarTooltipItem(
                        '${rod.toY.toInt()} ses.',
                        TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value != value.roundToDouble()) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          value.toInt().toString(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= _weekdayLabels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _weekdayLabels[i],
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.white.withValues(alpha: 0.05),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: [
                  for (var i = 0; i < display.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: display[i].toDouble(),
                          width: 18,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Clay.lime.withValues(
                                alpha: isPlaceholder ? 0.35 : 0.55,
                              ),
                              Clay.lime.withValues(
                                alpha: isPlaceholder ? 0.7 : 1,
                              ),
                            ],
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxY < 4 ? 4 : maxY,
                            color: Colors.white.withValues(alpha: 0.04),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDonutChart extends StatelessWidget {
  const _CategoryDonutChart({
    required this.shares,
    required this.isPlaceholder,
  });

  final Map<String, double> shares;
  final bool isPlaceholder;

  static const _palette = [
    Clay.lime,
    Clay.peach,
    Clay.mint,
    Clay.cream,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = _categories
        .map((c) => MapEntry(c, shares[c] ?? 0))
        .toList(growable: false);
    final total = entries.fold<double>(0, (a, e) => a + e.value);
    final safeTotal = total <= 0 ? 1.0 : total;

    return ClayCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      radius: Clay.radiusXl,
      color: Clay.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Categorías',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isPlaceholder
                ? 'Distribución de ejemplo · sin destacados'
                : 'Mix de ejercicios destacados',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Clay.inkMuted,
            ),
          ),
          const SizedBox(height: Clay.spaceMd),
          SizedBox(
            height: 150,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 36,
                      startDegreeOffset: -90,
                      sections: [
                        for (var i = 0; i < entries.length; i++)
                          PieChartSectionData(
                            value: entries[i].value <= 0
                                ? 0.001
                                : entries[i].value,
                            color: _palette[i % _palette.length].withValues(
                              alpha: isPlaceholder ? 0.55 : 0.92,
                            ),
                            radius: 28,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < entries.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _palette[i % _palette.length],
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                HomeScreen._labelCategory(entries[i].key),
                                style: theme.textTheme.labelMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${((entries[i].value / safeTotal) * 100).round()}%',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinuarEntrenamiento extends StatelessWidget {
  const _ContinuarEntrenamiento({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClayCard(
      onTap: onTap,
      glow: false,
      padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          theme.colorScheme.primary.withValues(alpha: 0.16),
          Clay.panelRaised,
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              size: 30,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Continuar entrenamiento',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Abre una rutina, entra en ritmo y sigue empujando tu progreso.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Clay.inkMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            Icons.arrow_forward_rounded,
            size: 22,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({
    required this.saludo,
    required this.displayName,
    required this.totalSemana,
    required this.totalSesiones,
    required this.tiempoTotal,
    required this.rachaActual,
  });

  final String saludo;
  final String displayName;
  final int totalSemana;
  final int totalSesiones;
  final String tiempoTotal;
  final int rachaActual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final showMascot = width >= 480;
    final figureHeight = width >= 1000
        ? 180.0
        : width >= 640
            ? 150.0
            : 120.0;

    return ClayCard(
      padding: EdgeInsets.zero,
      radius: Clay.radiusXl,
      glow: false,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Clay.heroDeep,
          Clay.heroMid,
          Clay.heroEdge,
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -36,
            top: -46,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Clay.lime.withValues(alpha: 0.055),
              ),
            ),
          ),
          Positioned(
            right: 36,
            bottom: -54,
            child: Container(
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Clay.mint.withValues(alpha: 0.04),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              Clay.spaceXl,
              Clay.spaceXl,
              showMascot ? Clay.spaceMd : Clay.spaceXl,
              Clay.spaceXl,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$saludo, $displayName',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          height: 1.08,
                          letterSpacing: -0.7,
                        ),
                      ),
                      const SizedBox(height: Clay.spaceMd),
                      Text(
                        'Hoy toca construir una versión más fuerte.',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                          color: Clay.inkMuted,
                        ),
                      ),
                      const SizedBox(height: Clay.spaceSm),
                      Text(
                        totalSemana > 0
                            ? 'Llevas $totalSemana ${totalSemana == 1 ? 'sesión' : 'sesiones'} esta semana · $tiempoTotal acumulado · racha $rachaActual.'
                            : 'Empieza con una rutina corta. La consistencia se ve aquí: $totalSesiones sesiones en total.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Clay.inkMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showMascot) ...[
                  const SizedBox(width: Clay.spaceMd),
                  Semantics(
                    label: 'Figura de entrenamiento',
                    child: _HeroFigure(
                      width: figureHeight * 0.73,
                      height: figureHeight,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Figura del hero: entrada (fade + lift + scale) e idle sutil (float).
/// Respeta [MediaQuery.disableAnimations].
class _HeroFigure extends StatefulWidget {
  const _HeroFigure({
    required this.width,
    required this.height,
  });

  final double width;
  final double height;

  @override
  State<_HeroFigure> createState() => _HeroFigureState();
}

class _HeroFigureState extends State<_HeroFigure>
    with TickerProviderStateMixin {
  static const _easeOutStrong = Cubic(0.23, 1.0, 0.32, 1.0);

  late final AnimationController _enter;
  late final AnimationController _idle;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  late final Animation<double> _bob;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _opacity = CurvedAnimation(parent: _enter, curve: _easeOutStrong);
    _scale = Tween<double>(begin: 0.94, end: 1).animate(
      CurvedAnimation(parent: _enter, curve: _easeOutStrong),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0.04, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _enter, curve: _easeOutStrong));
    _bob = Tween<double>(begin: -3.0, end: 3.0).animate(
      CurvedAnimation(parent: _idle, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _enter.value = 1;
      return;
    }
    _enter.forward().whenComplete(() {
      if (!mounted) return;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _idle.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _enter.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final image = Image.asset(
      Clay.heroFigureAsset,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => Icon(
        Icons.fitness_center_rounded,
        size: 48,
        color: Clay.lime.withValues(alpha: 0.5),
      ),
    );

    if (reduce) {
      return SizedBox(
        width: widget.width,
        height: widget.height,
        child: image,
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_enter, _idle]),
      builder: (context, child) {
        return FadeTransition(
          opacity: _opacity,
          child: SlideTransition(
            position: _slide,
            child: Transform.translate(
              offset: Offset(0, _bob.value * _enter.value),
              child: Transform.scale(
                scale: _scale.value,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
          ),
        );
      },
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: image,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.35,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Clay.inkMuted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasAction = actionLabel != null && onAction != null;

    return ClayCard(
      padding: const EdgeInsets.all(18),
      onTap: hasAction ? onAction : null,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: Clay.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: Clay.spaceXs),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Clay.inkMuted,
                    height: 1.35,
                  ),
                ),
                if (hasAction) ...[
                  const SizedBox(height: Clay.spaceSm),
                  Text(
                    actionLabel!,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (hasAction)
            Icon(
              Icons.arrow_forward_rounded,
              color: theme.colorScheme.primary.withValues(alpha: 0.85),
            ),
        ],
      ),
    );
  }
}

class _FeaturedPlaceholder extends StatelessWidget {
  const _FeaturedPlaceholder();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (_, __) {
          return ClayCard(
            padding: EdgeInsets.zero,
            radius: Clay.radiusMd,
            color: Clay.panelRaised,
            child: SizedBox(
              width: 186,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Clay.panelSoft,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(Clay.radiusMd),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Clay.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 14,
                          width: 120,
                          decoration: BoxDecoration(
                            color: Clay.panelSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(height: Clay.spaceSm),
                        Container(
                          height: 10,
                          width: 72,
                          decoration: BoxDecoration(
                            color: Clay.panelSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RutinaDelDiaCard extends StatelessWidget {
  const _RutinaDelDiaCard({
    required this.routine,
    required this.onTap,
    this.onMarkDone,
    this.isDoneToday = false,
  });

  final Routine routine;
  final VoidCallback onTap;
  final VoidCallback? onMarkDone;
  final bool isDoneToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClayCard(
      onTap: onTap,
      glow: isDoneToday,
      color: isDoneToday
          ? theme.colorScheme.tertiary.withValues(alpha: 0.12)
          : Clay.panelRaised,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (isDoneToday
                          ? theme.colorScheme.tertiary
                          : theme.colorScheme.primary)
                      .withValues(alpha: 0.22),
                  Clay.panel,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              isDoneToday
                  ? Icons.check_circle_rounded
                  : Icons.playlist_play_rounded,
              color: isDoneToday
                  ? theme.colorScheme.tertiary
                  : theme.colorScheme.primary,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  routine.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  routine.level.isNotEmpty
                      ? HomeScreen._capitalize(routine.level)
                      : 'Rutina',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (isDoneToday)
                      const _Tag(text: '✓ Hecha hoy')
                    else
                      const _Tag(text: 'Rutina sugerida'),
                    _Tag(text: routine.isPublic ? 'Pública' : 'Privada'),
                  ],
                ),
              ],
            ),
          ),
          if (isDoneToday)
            Icon(
              Icons.check_circle,
              color: theme.colorScheme.tertiary,
              size: 28,
            )
          else if (onMarkDone != null)
            IconButton(
              onPressed: onMarkDone,
              tooltip: 'Marcar como hecha',
              icon: Icon(
                Icons.check_circle_outline,
                color: theme.colorScheme.primary,
              ),
            ),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Clay.panel,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
    );
  }
}

class _RoutineCardPlaceholder extends StatelessWidget {
  const _RoutineCardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: Clay.panelSoft,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 18,
                  width: 180,
                  decoration: BoxDecoration(
                    color: Clay.panelSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 12,
                  width: 96,
                  decoration: BoxDecoration(
                    color: Clay.panelSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRoutineCard extends StatelessWidget {
  const _EmptyRoutineCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClayCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child:
                Icon(Icons.add, color: theme.colorScheme.primary, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Crea tu primera rutina',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Define una sesión y deja preparada tu próxima entrada al entrenamiento.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded),
        ],
      ),
    );
  }
}

class _ProgresoSemanalCard extends StatelessWidget {
  const _ProgresoSemanalCard({
    required this.sesionesSemana,
    required this.totalSesiones,
    required this.rachaActual,
  });

  final int sesionesSemana;
  final int totalSesiones;
  final int rachaActual;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: _ProgressMetric(
              icon: Icons.today_rounded,
              label: 'Esta semana',
              value: '$sesionesSemana',
            ),
          ),
          Expanded(
            child: _ProgressMetric(
              icon: Icons.fitness_center_rounded,
              label: 'Total',
              value: '$totalSesiones',
            ),
          ),
          Expanded(
            child: _ProgressMetric(
              icon: Icons.local_fire_department_rounded,
              label: 'Racha',
              value: '$rachaActual',
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressPlaceholder extends StatelessWidget {
  const _ProgressPlaceholder();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClayCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 12),
          Text(
            'Cargando progreso...',
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _CategoryButton extends StatefulWidget {
  const _CategoryButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_CategoryButton> createState() => _CategoryButtonState();
}

class _CategoryButtonState extends State<_CategoryButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: Clay.panelDecoration(
          color: _hover
              ? theme.colorScheme.primary.withValues(alpha: 0.10)
              : Clay.panel,
          radius: Clay.radiusMd,
          glow: _hover,
          border: Border.all(
            color: _hover
                ? theme.colorScheme.primary.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.05),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(Clay.radiusMd),
            focusColor: theme.colorScheme.primary.withValues(alpha: 0.16),
            hoverColor: Colors.transparent,
            splashColor: theme.colorScheme.primary.withValues(alpha: 0.1),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Clay.hitTarget),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _hover
                            ? theme.colorScheme.primary.withValues(alpha: 0.2)
                            : theme.colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        widget.icon,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: Clay.spaceMd),
                    Text(
                      widget.label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight:
                            _hover ? FontWeight.w700 : FontWeight.w500,
                        color: _hover
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Clay.panelSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall,
      ),
    );
  }
}
