import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:calistenia_app/core/theme/clay.dart';
import 'package:calistenia_app/features/progress/domain/models/user_progress_entry.dart';

Widget panel(BuildContext context, String title, List<Widget> children) =>
    Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: Clay.panel,
            border:
                Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(20)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          ...children
        ]));

const paths = {
  'Dominada': [
    'Remo invertido',
    'Dominada asistida',
    'Dominada negativa',
    'Dominada estricta'
  ],
  'Muscle up': [
    'Dominada estricta',
    'Dominada explosiva',
    'Transición asistida',
    'Muscle up'
  ],
  'Front lever': ['Tuck', 'Tuck avanzado', 'Una pierna', 'Front lever'],
  'Handstand': [
    'Con apoyo en pared',
    'Separar los pies de la pared',
    'Entrada libre',
    'Equilibrio libre'
  ],
  'Planche': ['Planche lean', 'Tuck planche', 'Straddle planche', 'Planche']
};

class TrainingTargets extends StatefulWidget {
  const TrainingTargets({super.key, required this.uid});
  final String uid;
  @override
  State<TrainingTargets> createState() => _TrainingTargetsState();
}

class _TrainingTargetsState extends State<TrainingTargets> {
  SharedPreferences? prefs;
  String key(String skill) => 'calistry.${widget.uid}.skill.$skill';
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((value) {
      if (mounted) setState(() => prefs = value);
    });
  }

  @override
  Widget build(BuildContext context) => panel(context, 'Mis habilidades', [
        const Text(
            'Marca los niveles que ya dominas. Tus avances se guardan en este dispositivo.',
            style: TextStyle(color: Clay.inkMuted)),
        if (prefs == null)
          const LinearProgressIndicator()
        else
          for (final skill in paths.keys)
            tile(skill, paths[skill]!, prefs!.getInt(key(skill)) ?? 0)
      ]);
  Widget tile(String skill, List<String> stages, int count) => ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 10),
          title: Row(children: [
            Expanded(child: Text(skill)),
            Text('$count/${stages.length}',
                style: const TextStyle(
                    color: Clay.lime, fontFamily: 'Space Grotesk'))
          ]),
          subtitle: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                        value: count / stages.length,
                        borderRadius: BorderRadius.circular(6)),
                    const SizedBox(height: 6),
                    Text(
                        count == stages.length
                            ? 'Completada'
                            : 'Siguiente · ${stages[count]}',
                        style: Theme.of(context).textTheme.bodySmall)
                  ])),
          children: [
            for (final (i, stage) in stages.indexed)
              CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(stage),
                  value: i < count,
                  onChanged: i > count
                      ? null
                      : (checked) async {
                          final ok = await prefs!
                              .setInt(key(skill), checked == true ? i + 1 : i);
                          if (mounted && ok) setState(() {});
                        }),
            TextButton(
                onPressed: () => context.go('/user/exercises'),
                child: const Text('Explorar ejercicios'))
          ]);
}

class WeeklyActivity extends StatefulWidget {
  const WeeklyActivity(
      {super.key,
      required this.uid,
      required this.entries,
      required this.start});
  final String uid;
  final List<UserProgressEntry> entries;
  final VoidCallback start;
  @override
  State<WeeklyActivity> createState() => _WeeklyActivityState();
}

class _WeeklyActivityState extends State<WeeklyActivity> {
  int? goal;
  String get key => 'calistry.${widget.uid}.weeklyGoal';
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => goal = p.getInt(key));
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final counts = List.filled(7, 0);
    final days = <DateTime>{};
    var duration = 0;
    var record = 0;
    for (final e in widget.entries) {
      final at = e.completedAt?.toLocal();
      if (at == null) continue;
      final day = DateTime.utc(at.year, at.month, at.day);
      days.add(day);
      final i = day.difference(monday).inDays;
      if (i >= 0 && i < 7) counts[i]++;
      final seconds = e.durationSeconds ?? 0;
      duration += seconds;
      if (seconds > record) record = seconds;
    }
    var cursor =
        days.contains(today) ? today : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    final week = counts.fold(0, (a, b) => a + b);
    final theme = Theme.of(context);
    final metrics = [
      ('Racha', '$streak d'),
      ('Semana', goal == null ? '$week' : '$week/$goal'),
      (
        'Tiempo',
        duration == 0
            ? '—'
            : duration < 60
                ? '$duration s'
                : '${duration ~/ 60} min'
      ),
      ('Sesiones', '${widget.entries.length}')
    ];
    return panel(context, 'Actividad semanal', [
      if (widget.entries.isEmpty) ...[
        Text('Tu progreso empieza hoy', style: theme.textTheme.titleMedium),
        const Text(
            'Completa tu primer entrenamiento para descubrir tus estadísticas.'),
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: widget.start, child: const Text('Comenzar ahora →')))
      ] else ...[
        LayoutBuilder(
            builder: (_, box) => Wrap(runSpacing: 14, children: [
                  for (final m in metrics)
                    SizedBox(
                        width: box.maxWidth / (box.maxWidth < 350 ? 2 : 4),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.$1, style: theme.textTheme.bodySmall),
                              Text(m.$2, style: theme.textTheme.titleMedium)
                            ]))
                ])),
        const SizedBox(height: 18),
      ],
      const Text('Sesiones por día', style: TextStyle(color: Clay.inkMuted)),
      const SizedBox(height: 10),
      Row(children: [
        for (var i = 0; i < 7; i++)
          Expanded(
              child: InkWell(
                  onTap: () => context.go('/user/planning'),
                  child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                          color: i == today.weekday - 1
                              ? theme.colorScheme.primaryContainer
                              : null,
                          borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        Text('LMXJVSD'[i], style: theme.textTheme.bodySmall),
                        Text('${monday.add(Duration(days: i)).day}'),
                        const SizedBox(height: 6),
                        Text(counts[i] == 0 ? '·' : '${counts[i]}',
                            style: TextStyle(
                                color:
                                    counts[i] == 0 ? Clay.inkMuted : Clay.lime,
                                fontWeight: FontWeight.bold))
                      ]))))
      ]),
      const Divider(height: 28),
      Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            const Text('Objetivo semanal'),
            DropdownButton<int>(
                hint: const Text('Elegir'),
                value: goal,
                items: [
                  for (var i = 1; i <= 7; i++)
                    DropdownMenuItem(
                        value: i,
                        child: Text(i == 1 ? '1 sesión' : '$i sesiones'))
                ],
                onChanged: (n) async {
                  if (n == null) return;
                  final p = await SharedPreferences.getInstance();
                  if (!mounted) return;
                  await p.setInt(key, n);
                  if (mounted) setState(() => goal = n);
                })
          ]),
      if (goal != null)
        LinearProgressIndicator(value: (week / goal!).clamp(0, 1)),
      if (record > 0)
        Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
                'Sesión más larga · ${record ~/ 60} min ${record % 60} s')),
      if (widget.entries.isNotEmpty)
        Wrap(spacing: 6, children: [
          for (final label in [
            'Primera sesión',
            if (streak >= 3) '3 días seguidos',
            if (week >= (goal ?? 999)) 'Objetivo cumplido'
          ])
            Chip(
                avatar: const Icon(Icons.emoji_events_outlined,
                    size: 16, color: Clay.lime),
                label: Text(label))
        ]),
      if (widget.entries.length >= 1000)
        const Text('Resumen de las últimas 1000 sesiones.')
    ]);
  }
}
