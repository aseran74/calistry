import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:calistenia_app/core/router/student_shell_routes.dart';
import 'package:calistenia_app/core/theme/clay.dart';
import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';
import 'package:calistenia_app/features/planning/presentation/providers/planning_provider.dart';
import 'package:calistenia_app/features/progress/presentation/providers/progress_provider.dart';
import 'package:calistenia_app/features/routines/domain/models/routine.dart';
import 'package:calistenia_app/features/routines/presentation/providers/routines_provider.dart';
import 'package:calistenia_app/features/routines/presentation/widgets/assigned_routine_summary_card.dart';

import 'package:calistenia_app/features/routines/domain/routine_assignment_schedule.dart';
import 'package:calistenia_app/features/progress/domain/models/user_progress_entry.dart';
import 'package:calistenia_app/features/routines/domain/models/routine_exercise_item.dart';
import 'training_targets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  static String _saludo() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).session?.user;
    final name = user?.email.split('@').first.split('.').first ?? '';
    final uid = user?.id ?? '';
    final theme = Theme.of(context);
    final now = DateTime.now();
    final plans = ref.watch(planningSlotsProvider);
    final mine = ref.watch(routinesListProvider('mine'));
    final public = ref.watch(routinesListProvider('explore'));
    final assigned = ref.watch(assignedRoutinesProvider);
    final history = ref.watch(userProgressListProvider);
    final today = (plans.valueOrNull ?? [])
        .where((slot) => slot.dayOfWeek == now.weekday)
        .toList()
      ..sort((a, b) => a.timeLabel.compareTo(b.timeLabel));
    final completed = {
      for (final e in history.valueOrNull ?? <UserProgressEntry>[])
        if (DateUtils.isSameDay(now, e.completedAt?.toLocal())) e.routineId
    };
    final catalog = <String, Routine>{
      for (final list in [public, mine])
        for (final r in list.valueOrNull ?? <Routine>[]) r.id: r
    };
    final scheduled = <String, String>{
      for (final slot in today) slot.routineId: slot.timeLabel
    };
    for (final row in assigned.valueOrNull ?? <Map<String, dynamic>>[]) {
      final routine = AssignedRoutineSummaryCard.parseRoutine(row);
      if (routine == null) continue;
      catalog[routine.id] = routine;
      if (RoutineAssignmentSchedule.parseDays(row['schedule_days'])
          .contains(now.weekday)) {
        scheduled.putIfAbsent(routine.id, () => 'Asignada');
      }
    }
    final id =
        scheduled.keys.where((id) => !completed.contains(id)).firstOrNull ??
            scheduled.keys.firstOrNull ??
            mine.valueOrNull?.firstOrNull?.id ??
            public.valueOrNull?.firstOrNull?.id;
    final detail = id == null ? null : ref.watch(routineDetailProvider(id));
    final selected = detail?.valueOrNull?.routine ?? catalog[id];
    final done = completed.contains(id);
    void play(String rid) => context.push(StudentShellRoutes.routinePlay(rid));
    void choose() => context.go(StudentShellRoutes.routines);
    final preparing = plans.isLoading ||
        assigned.isLoading ||
        mine.isLoading ||
        detail?.isLoading == true ||
        (id == null && public.isLoading);
    final ready =
        detail?.valueOrNull?.exercises.isNotEmpty == true && !preparing;
    final start = ready ? () => play(id!) : choose;
    final title = preparing
        ? 'Preparando tu sesión…'
        : done
            ? 'Sesión completada'
            : scheduled.containsKey(id)
                ? 'Hoy toca entrenar'
                : 'Para entrenar hoy';
    final hero = Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            image: const DecorationImage(
                image: AssetImage('assets/branding/strength.jpg'),
                alignment: Alignment.topRight,
                fit: BoxFit.cover)),
        child: Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(colors: [
                  Color(0xff10291e),
                  Color(0xdf08160f),
                  Color(0x70080d0b)
                ], stops: [
                  0,
                  .48,
                  1
                ])),
            padding: const EdgeInsets.all(22),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style:
                      theme.textTheme.titleMedium?.copyWith(color: Clay.lime)),
              const SizedBox(height: 12),
              Text(
                  preparing
                      ? 'Un momento'
                      : selected?.name ?? 'Elige una rutina',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(color: Colors.white)),
              if (!preparing && selected != null)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                        [
                          if (scheduled[id] != null) scheduled[id]!,
                          if (detail?.valueOrNull != null)
                            '${detail!.valueOrNull!.exercises.length} ejercicios',
                          levelLabel(selected.level)
                        ].join(' · '),
                        style: const TextStyle(color: Colors.white))),
              if (!preparing && id != null && !ready)
                Text(detail?.hasError == true
                    ? 'No se pudo cargar la rutina.'
                    : 'Esta rutina no tiene ejercicios disponibles.'),
              const SizedBox(height: 24),
              Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                        onPressed: preparing ? null : start,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(ready
                            ? (done
                                ? 'Volver a entrenar'
                                : 'Empezar entrenamiento')
                            : 'Elegir rutina')),
                    if (ready)
                      TextButton(
                          onPressed: () => showRoutine(context, selected!,
                              detail!.valueOrNull!.exercises),
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          child: const Text('Ver rutina'))
                  ])
            ])));
    final week = history.when(
        loading: () => const LinearProgressIndicator(),
        error: (_, __) => TextButton(
            onPressed: () => ref.invalidate(userProgressListProvider),
            child: const Text('Reintentar carga de actividad')),
        data: (entries) => WeeklyActivity(
            key: ValueKey(uid), uid: uid, entries: entries, start: start));
    final skills = TrainingTargets(key: ValueKey("skills-$uid"), uid: uid);
    final recommendations = panel(context, 'Rutinas recomendadas', [
      public.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => TextButton(
              onPressed: () => ref.invalidate(routinesListProvider('explore')),
              child: const Text('Reintentar')),
          data: (list) {
            final other = list.where((r) => r.id != id).toList()
              ..sort((a, b) => (a.level == selected?.level ? 0 : 1)
                  .compareTo(b.level == selected?.level ? 0 : 1));
            return Column(children: [
              for (final r in other.take(3))
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.name),
                    subtitle: Text(levelLabel(r.level)),
                    trailing:
                        const Icon(Icons.play_circle_outline, color: Clay.lime),
                    onTap: () => play(r.id)),
              TextButton(
                  onPressed: choose, child: const Text('Ver todas mis rutinas'))
            ]);
          }),
      if (assigned.valueOrNull?.isNotEmpty == true)
        ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('De tu entrenador'),
            children: [
              for (final item in assigned.valueOrNull!)
                AssignedRoutineSummaryCard(item: item)
            ])
    ]);
    final recent = history.valueOrNull ?? [];
    final last = panel(context, 'Últimos entrenamientos', [
      for (final entry in recent.take(4))
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_outline, color: Clay.lime),
            title: Text(catalog[entry.routineId]?.name ?? 'Entrenamiento'),
            subtitle: Text([
              if (entry.completedAt != null)
                dateLabel(entry.completedAt!.toLocal()),
              if (entry.durationSeconds != null)
                _formatDuration(entry.durationSeconds!)
            ].join(' · ')),
            onTap: catalog.containsKey(entry.routineId)
                ? () => play(entry.routineId)
                : null)
    ]);
    final links = Wrap(spacing: 8, children: [
      for (final item in [
        ('Profesores', '/teachers'),
        ('Mensajes', '/messages'),
        ('Clases', '/live-classes'),
        if (ref.watch(authControllerProvider).isTeacher)
          ('Panel docente', '/teacher')
        else
          ('Ser profesor', '/teacher-application')
      ])
        TextButton(onPressed: () => context.push(item.$2), child: Text(item.$1))
    ]);
    return Scaffold(
        body: SafeArea(child: LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 940;
      return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(planningSlotsProvider);
            ref.invalidate(assignedRoutinesProvider);
            ref.invalidate(routinesListProvider);
            ref.invalidate(userStatsProvider);
            ref.invalidate(userProgressListProvider);
            if (id != null) ref.invalidate(routineDetailProvider(id));
            await ref
                .read(userProgressListProvider.future)
                .then<void>((_) {}, onError: (Object _) {});
          },
          child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(wide ? 32 : 16),
              child: Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1330),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text(
                                      '${_saludo()}${name.isEmpty ? "" : ", ${name[0].toUpperCase()}${name.substring(1)}"}',
                                      style: theme.textTheme.titleLarge,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis)),
                              IconButton(
                                  tooltip: 'Buscar',
                                  onPressed: () => context.push('/search'),
                                  icon: const Icon(Icons.search)),
                              IconButton(
                                  tooltip: 'Notificaciones',
                                  onPressed: () =>
                                      context.push('/notifications'),
                                  icon: const Icon(Icons.notifications_none)),
                              IconButton(
                                  tooltip: 'Perfil',
                                  onPressed: () =>
                                      context.go(StudentShellRoutes.profile),
                                  icon:
                                      const Icon(Icons.account_circle_outlined))
                            ]),
                            const SizedBox(height: 20),
                            if (wide)
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        flex: 55,
                                        child: stack(
                                            [hero, skills, recommendations])),
                                    const SizedBox(width: 24),
                                    Expanded(
                                        flex: 45,
                                        child: stack([
                                          week,
                                          if (recent.isNotEmpty) last
                                        ]))
                                  ])
                            else
                              stack([
                                hero,
                                week,
                                skills,
                                recommendations,
                                if (recent.isNotEmpty) last
                              ]),
                            const SizedBox(height: 20),
                            links
                          ])))));
    })));
  }
}

Widget stack(List<Widget> children) =>
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final child in children) ...[child, const SizedBox(height: 16)]
    ]);
String levelLabel(String level) =>
    const {
      'beginner': 'Principiante',
      'intermediate': 'Intermedio',
      'advanced': 'Avanzado'
    }[level.toLowerCase()] ??
    level;
String dateLabel(DateTime day) => '${day.day}/${day.month}/${day.year}';

void showRoutine(BuildContext context, Routine routine,
    List<RoutineExerciseItem> exercises) {
  showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
              child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(20),
                  children: [
                Text(routine.name, style: Theme.of(ctx).textTheme.titleLarge),
                for (final (i, item) in exercises.indexed)
                  ListTile(
                      leading: Text('${i + 1}'),
                      title: Text(item.exercise?.name ?? 'Ejercicio'),
                      subtitle: Text([
                        if (item.sets != null) '${item.sets} series',
                        if (item.reps != null) '${item.reps} repeticiones',
                        if (item.restSeconds != null)
                          '${item.restSeconds} s de descanso'
                      ].join(' · '))),
                FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push(StudentShellRoutes.routinePlay(routine.id));
                    },
                    child: const Text('Empezar entrenamiento'))
              ])));
}
