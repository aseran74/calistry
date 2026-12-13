import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:calistenia_app/core/api/supabase_data.dart';
import 'package:calistenia_app/core/config/api_config.dart';

final adminApiClientProvider = Provider<AdminApiClient>((ref) {
  return AdminApiClient();
});

class AdminApiClient {
  SupabaseData _data(String accessToken) =>
      SupabaseData(accessToken: accessToken);

  Future<List<Map<String, dynamic>>> listUsers({
    required String accessToken,
    String search = '',
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (search.trim().isNotEmpty) {
      params['or'] =
          '(email.ilike.*${search.trim()}*,username.ilike.*${search.trim()}*)';
    }
    return _data(accessToken).get('users', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listExercises({
    required String accessToken,
    String search = '',
    String? category,
    String? ownerUserId,
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (search.trim().isNotEmpty) {
      params['name'] = 'ilike.*${search.trim()}*';
    }
    if (category != null && category.isNotEmpty) {
      params['category'] = 'eq.$category';
    }
    if (ownerUserId != null && ownerUserId.isNotEmpty) {
      params['owner_user_id'] = 'eq.$ownerUserId';
    }
    return _data(accessToken).get('exercises', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listRoutines({
    required String accessToken,
    String search = '',
    String? userId,
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (search.trim().isNotEmpty) {
      params['name'] = 'ilike.*${search.trim()}*';
    }
    if (userId != null && userId.isNotEmpty) {
      params['user_id'] = 'eq.$userId';
    }
    return _data(accessToken).get('routines', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listExerciseSubmissions({
    required String accessToken,
    String? status,
    String? userId,
    String search = '',
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (status != null && status.isNotEmpty) {
      params['status'] = 'eq.$status';
    }
    if (userId != null && userId.isNotEmpty) {
      params['proposed_by_user_id'] = 'eq.$userId';
    }
    if (search.trim().isNotEmpty) {
      params['name'] = 'ilike.*${search.trim()}*';
    }
    return _data(accessToken)
        .get('exercise_submissions', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listTeacherApplications({
    required String accessToken,
    String? status,
    String search = '',
  }) async {
    final params = <String, String>{
      'order': 'created_at.desc',
      'limit': '200',
    };
    if (status != null && status.isNotEmpty) {
      params['status'] = 'eq.$status';
    }
    if (search.trim().isNotEmpty) {
      params['or'] =
          '(display_name.ilike.*${search.trim()}*,specialty.ilike.*${search.trim()}*,bio.ilike.*${search.trim()}*)';
    }
    return _data(accessToken)
        .get('teacher_applications', queryParams: params);
  }

  Future<List<Map<String, dynamic>>> listProgress({
    required String accessToken,
    int limit = 50,
  }) async {
    return _data(accessToken).get(
      'user_progress',
      queryParams: {
        'select': 'id,user_id,routine_id,completed_at,duration_seconds,notes',
        'order': 'completed_at.desc',
        'limit': '$limit',
      },
    );
  }

  Future<List<Map<String, dynamic>>> listMediaObjects({
    required String accessToken,
    String prefix = 'exercises/',
  }) async {
    final client = _data(accessToken).client;
    final path = prefix.endsWith('/')
        ? prefix.substring(0, prefix.length - 1)
        : prefix;
    final folder = path.isEmpty ? null : path;
    final objects = await client.storage
        .from(ApiConfig.mediaBucket)
        .list(path: folder, searchOptions: const SearchOptions(limit: 200));
    return objects
        .map(
          (obj) => <String, dynamic>{
            'name': obj.name,
            'id': obj.id,
            'updated_at': obj.updatedAt,
            'created_at': obj.createdAt,
            'metadata': obj.metadata,
            'key': folder == null || folder.isEmpty
                ? obj.name
                : '$folder/${obj.name}',
          },
        )
        .toList();
  }

  Future<Map<String, dynamic>?> createExercise({
    required String accessToken,
    required Map<String, dynamic> payload,
  }) async {
    final created =
        await _data(accessToken).post('exercises', [payload]);
    return created.isEmpty ? null : created.first;
  }

  Future<Map<String, dynamic>?> updateExercise({
    required String accessToken,
    required String exerciseId,
    required Map<String, dynamic> payload,
  }) async {
    final updated = await _data(accessToken).patch(
      'exercises',
      payload,
      queryParams: {'id': 'eq.$exerciseId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<void> deleteExercise({
    required String accessToken,
    required String exerciseId,
  }) async {
    // Soft delete: evita CASCADE en routine_exercises / user_favorites.
    await _data(accessToken).patch(
      'exercises',
      {'is_active': false},
      queryParams: {'id': 'eq.$exerciseId'},
      returnRepresentation: false,
    );
  }

  Future<Map<String, dynamic>?> createRoutine({
    required String accessToken,
    required Map<String, dynamic> payload,
  }) async {
    final created = await _data(accessToken).post('routines', [payload]);
    return created.isEmpty ? null : created.first;
  }

  Future<Map<String, dynamic>?> updateRoutine({
    required String accessToken,
    required String routineId,
    required Map<String, dynamic> payload,
  }) async {
    final updated = await _data(accessToken).patch(
      'routines',
      payload,
      queryParams: {'id': 'eq.$routineId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<void> deleteRoutine({
    required String accessToken,
    required String routineId,
  }) async {
    final data = _data(accessToken);
    await data.delete(
      'routine_exercises',
      queryParams: {'routine_id': 'eq.$routineId'},
    );
    await data.delete(
      'routines',
      queryParams: {'id': 'eq.$routineId'},
    );
  }

  Future<Map<String, dynamic>?> updateUser({
    required String accessToken,
    required String userId,
    required Map<String, dynamic> payload,
  }) async {
    final updated = await _data(accessToken).patch(
      'users',
      payload,
      queryParams: {'id': 'eq.$userId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<Map<String, dynamic>?> approveExerciseSubmission({
    required String accessToken,
    required Map<String, dynamic> submission,
    required String reviewerUserId,
    String? reviewNotes,
  }) async {
    final created = await createExercise(
      accessToken: accessToken,
      payload: {
        'owner_user_id': submission['proposed_by_user_id']?.toString(),
        'name': submission['name']?.toString() ?? '',
        'description': submission['description']?.toString(),
        'category': submission['category']?.toString() ?? 'fuerza',
        'difficulty': submission['difficulty']?.toString() ?? 'principiante',
        'muscle_groups': ((submission['muscle_groups'] as List?) ?? const [])
            .map((item) => item.toString())
            .toList(),
        'gif_url': submission['gif_url']?.toString(),
        'video_url': submission['video_url']?.toString(),
        'thumbnail_url': submission['thumbnail_url']?.toString(),
        'duration_seconds': submission['duration_seconds'],
        'reps': submission['reps'],
        'sets': submission['sets'],
        'is_active': true,
      },
    );

    final updated = await _data(accessToken).patch(
      'exercise_submissions',
      {
        'status': 'approved',
        'review_notes': reviewNotes,
        'reviewed_by_user_id': reviewerUserId,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
        'published_exercise_id': created?['id']?.toString(),
      },
      queryParams: {'id': 'eq.${submission['id']}'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<Map<String, dynamic>?> rejectExerciseSubmission({
    required String accessToken,
    required String submissionId,
    required String reviewerUserId,
    String? reviewNotes,
  }) async {
    final updated = await _data(accessToken).patch(
      'exercise_submissions',
      {
        'status': 'rejected',
        'review_notes': reviewNotes,
        'reviewed_by_user_id': reviewerUserId,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      },
      queryParams: {'id': 'eq.$submissionId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  /// Actualiza el perfil público del profesor (admin/moderator).
  Future<Map<String, dynamic>?> updateTeacherApplication({
    required String accessToken,
    required String applicationId,
    required Map<String, dynamic> payload,
  }) async {
    final updated = await _data(accessToken).patch(
      'teacher_applications',
      payload,
      queryParams: {'id': 'eq.$applicationId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<Map<String, dynamic>?> approveTeacherApplication({
    required String accessToken,
    required String reviewerUserId,
    required Map<String, dynamic> application,
    String? reviewNotes,
  }) async {
    await updateUser(
      accessToken: accessToken,
      userId: application['user_id'].toString(),
      payload: {
        'role': 'teacher',
      },
    );

    final updated = await _data(accessToken).patch(
      'teacher_applications',
      {
        'status': 'approved',
        'review_notes': reviewNotes,
        'reviewed_by_user_id': reviewerUserId,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      },
      queryParams: {'id': 'eq.${application['id']}'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<Map<String, dynamic>?> rejectTeacherApplication({
    required String accessToken,
    required String reviewerUserId,
    required String applicationId,
    required String userId,
    String? reviewNotes,
  }) async {
    await updateUser(
      accessToken: accessToken,
      userId: userId,
      payload: {
        'role': 'user',
      },
    );

    final updated = await _data(accessToken).patch(
      'teacher_applications',
      {
        'status': 'rejected',
        'review_notes': reviewNotes,
        'reviewed_by_user_id': reviewerUserId,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      },
      queryParams: {'id': 'eq.$applicationId'},
    );
    return updated.isEmpty ? null : updated.first;
  }

  Future<String> uploadMedia({
    required String accessToken,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    final client = _data(accessToken).client;
    final key = filename.startsWith('exercises/')
        ? filename
        : 'exercises/$filename';
    await client.storage.from(ApiConfig.mediaBucket).uploadBinary(
          key,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: true,
          ),
        );
    return client.storage.from(ApiConfig.mediaBucket).getPublicUrl(key);
  }
}
