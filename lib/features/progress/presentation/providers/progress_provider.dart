import 'package:calistenia_app/features/auth/presentation/providers/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:calistenia_app/core/api/api_providers.dart';
import 'package:calistenia_app/features/progress/domain/models/user_progress_entry.dart';

/// Estadísticas del usuario: sesiones, tiempo, rachas.
final userStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  ref.watch(authControllerProvider.select((a) => a.session?.user.id));
  final client = ref.watch(apiClientProvider);
  return client.getUserStats();
});

/// Lista de progreso reciente (historial).
final userProgressListProvider =
    FutureProvider<List<UserProgressEntry>>((ref) async {
  ref.watch(authControllerProvider.select((a) => a.session?.user.id));
  final client = ref.watch(apiClientProvider);
  final list = await client.getUserProgressList(limit: 1000);
  return list.map((e) => UserProgressEntry.fromJson(e)).toList();
});
