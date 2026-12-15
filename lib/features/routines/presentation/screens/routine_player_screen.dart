import 'package:calistenia_app/core/api/api_providers.dart';
import 'package:calistenia_app/features/progress/presentation/providers/progress_provider.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:calistenia_app/features/routines/presentation/providers/routines_provider.dart';
import 'package:calistenia_app/features/routines/domain/models/routine_exercise_item.dart';
import 'package:calistenia_app/features/exercises/presentation/widgets/exercise_video_player.dart';

class RoutinePlayerScreen extends ConsumerStatefulWidget {
  const RoutinePlayerScreen({super.key, required this.routineId});

  final String routineId;

  @override
  ConsumerState<RoutinePlayerScreen> createState() =>
      _RoutinePlayerScreenState();
}

class _RoutinePlayerScreenState extends ConsumerState<RoutinePlayerScreen> {
  final _elapsed = Stopwatch();
  final _hold = Stopwatch();
  final _holds = <String, int>{};
  Timer? _tick;
  int _restTotal = 30;
  bool _saving = false;
  bool _saved = false;
  bool _failed = false;
  void _toggleHold() {
    if (_hold.isRunning) {
      _hold.stop();
      _tick?.cancel();
    } else {
      _hold.start();
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
    setState(() {});
  }

  void _storeHold(String name) {
    _tick?.cancel();
    _hold.stop();
    if (_hold.elapsed.inSeconds > 0) {
      _holds[name] = (_holds[name] ?? 0) + _hold.elapsed.inSeconds;
    }
    _hold.reset();
  }

  Future<void> _save() async {
    if (_saving || _saved) return;
    _elapsed.stop();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await ref.read(apiClientProvider).saveProgress(
          routineId: widget.routineId,
          durationSeconds: _elapsed.elapsed.inSeconds,
          notes: _holds.isEmpty
              ? null
              : _holds.entries
                  .map((e) => '${e.key}: ${e.value} s')
                  .join(' · '));
      if (!mounted) return;
      ref.invalidate(userProgressListProvider);
      ref.invalidate(userStatsProvider);
      _saved = true;
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  int _currentIndex = 0;
  bool _isResting = false;
  int _restSecondsLeft = 0;
  Timer? _timer;
  Timer? _mediaOverlayTimer;
  bool _showMediaPrescription = false;
  String? _lastOverlayItemId;

  @override
  void dispose() {
    _timer?.cancel();
    _mediaOverlayTimer?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  void _showMediaPrescriptionFor(RoutineExerciseItem item) {
    _mediaOverlayTimer?.cancel();
    setState(() {
      _showMediaPrescription = true;
      _lastOverlayItemId = item.id;
    });
    _mediaOverlayTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _showMediaPrescription = false);
    });
  }

  void _startRest(int seconds) {
    setState(() {
      _isResting = true;
      _restTotal = seconds;
      _restSecondsLeft = seconds;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restSecondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _isResting = false;
          _currentIndex++;
        });
      } else {
        setState(() => _restSecondsLeft--);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(routineDetailProvider(widget.routineId));
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Entrenando'),
        actions: [
          if (!_isResting && !_saving && !_saved && !_failed)
            TextButton.icon(
                onPressed: _toggleHold,
                icon:
                    Icon(_hold.isRunning ? Icons.pause : Icons.timer_outlined),
                label: Text('Isometría · ${_hold.elapsed.inSeconds} s'))
        ],
        elevation: 0,
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (data) {
          if (data == null || data.exercises.isEmpty)
            return const Center(child: Text('Sin ejercicios'));
          final exercises = data.exercises;

          if (_currentIndex >= exercises.length)
            return _buildSummary(data.routine.name, theme);
          if (_isResting) return _buildRestView(theme);

          final item = exercises[_currentIndex];
          final exercise = item.exercise;
          if (!_elapsed.isRunning) _elapsed.start();

          if (_lastOverlayItemId != item.id) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _showMediaPrescriptionFor(item);
            });
          }

          return Column(
            children: [
              LinearProgressIndicator(
                value: (_currentIndex + 1) / exercises.length,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
              const SizedBox(height: 20),
              Text('EJERCICIO ${_currentIndex + 1} DE ${exercises.length}',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.primary)),

              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Center(
                          child: (exercise?.videoUrl != null &&
                                  exercise!.videoUrl!.isNotEmpty)
                              ? ExerciseVideoPlayer(
                                  videoUrl: exercise.videoUrl!,
                                  aspectRatio: 16 / 9)
                              : (exercise?.gifUrl != null &&
                                      exercise!.gifUrl!.isNotEmpty)
                                  ? Image.network(
                                      exercise.gifUrl!,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Icon(
                                          Icons.fitness_center,
                                          size: 80,
                                          color: theme.colorScheme.primary),
                                    )
                                  : Icon(Icons.fitness_center,
                                      size: 80,
                                      color: theme.colorScheme.primary),
                        ),
                        if (_showMediaPrescription)
                          Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              margin: const EdgeInsets.only(top: 16),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${item.sets ?? 1} x ${item.reps ?? '--'}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              Text(
                exercise?.name ?? 'Ejercicio',
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              // INDICADOR VISUAL DE SERIES Y REPS
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 40),
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color:
                          theme.colorScheme.secondary.withValues(alpha: 0.1)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildExerciseStat(
                        theme, Icons.repeat, '${item.sets ?? 1}', 'SERIES'),
                    Container(
                        height: 30,
                        width: 1,
                        color:
                            theme.colorScheme.secondary.withValues(alpha: 0.2)),
                    _buildExerciseStat(theme, Icons.fitness_center,
                        '${item.reps ?? '--'}', 'REPS'),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(30),
                child: Row(
                  children: [
                    IconButton.outlined(
                      onPressed: _currentIndex > 0
                          ? () {
                              _storeHold(exercise?.name ?? item.exerciseId);
                              setState(() => _currentIndex--);
                            }
                          : null,
                      icon: const Icon(Icons.arrow_back_ios_new),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16)),
                        onPressed: () {
                          _storeHold(exercise?.name ?? item.exerciseId);
                          if (_currentIndex == exercises.length - 1) {
                            setState(() => _currentIndex++);
                            _save();
                            return;
                          }
                          final rest = item.restSeconds ?? 30;
                          if (rest > 0 &&
                              _currentIndex < exercises.length - 1) {
                            _startRest(rest);
                          } else {
                            setState(() => _currentIndex++);
                          }
                        },
                        child: Text(_currentIndex < exercises.length - 1
                            ? 'LISTO'
                            : 'FINALIZAR'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // MÉTODO AUXILIAR CORREGIDO (DENTRO DE LA CLASE)
  Widget _buildExerciseStat(
      ThemeData theme, IconData icon, String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.secondary),
            const SizedBox(width: 8),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.secondary,
              ),
            ),
          ],
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
            color: theme.colorScheme.secondary.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildRestView(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('DESCANSO', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 30),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                  width: 180,
                  height: 180,
                  child: CircularProgressIndicator(
                      value: _restSecondsLeft / _restTotal, strokeWidth: 8)),
              Text('${_restSecondsLeft}s',
                  style: theme.textTheme.displayMedium),
            ],
          ),
          const SizedBox(height: 40),
          TextButton(
            onPressed: () {
              _timer?.cancel();
              setState(() {
                _isResting = false;
                _currentIndex++;
              });
            },
            child: const Text('Saltar descanso'),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(String name, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events, size: 100, color: theme.colorScheme.primary),
          const SizedBox(height: 20),
          Text('¡COMPLETADO!', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 10),
          Text(name),
          const SizedBox(height: 40),
          if (_holds.isNotEmpty)
            Text(_holds.entries
                .map((e) => '${e.key} · ${e.value} s')
                .join(' · ')),
          if (_saving)
            const CircularProgressIndicator()
          else if (_failed) ...[
            const Text('No se pudo guardar la sesión.'),
            FilledButton(onPressed: _save, child: const Text('Reintentar')),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Salir sin guardar'))
          ] else
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Volver'))
        ],
      ),
    );
  }
}
