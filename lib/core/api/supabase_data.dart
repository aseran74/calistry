import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:calistenia_app/core/config/api_config.dart';

/// Acceso PostgREST vía `supabase.from()` / `.rpc()`, con filtros estilo
/// query-params (`eq.`, `ilike.`, `in.`, `or`, `order`, `limit`, `offset`).
class SupabaseData {
  SupabaseData({String? accessToken}) : _accessToken = accessToken;

  final String? _accessToken;

  SupabaseClient get client {
    final token = _accessToken;
    final current = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty || token == current) {
      return Supabase.instance.client;
    }
    return SupabaseClient(
      ApiConfig.baseUrl,
      ApiConfig.anonKey,
      headers: {'Authorization': 'Bearer $token'},
    );
  }

  Future<List<Map<String, dynamic>>> get(
    String table, {
    Map<String, String>? queryParams,
  }) async {
    final params = Map<String, String>.from(queryParams ?? const {});
    final select = params.remove('select') ?? '*';
    final order = params.remove('order');
    final limitRaw = params.remove('limit');
    final offsetRaw = params.remove('offset');

    dynamic query = client.from(table).select(select);
    query = _applyFilters(query, params);
    query = _applyOrder(query, order);

    final limit = int.tryParse(limitRaw ?? '');
    final offset = int.tryParse(offsetRaw ?? '') ?? 0;
    if (limit != null && limit > 0) {
      query = query.range(offset, offset + limit - 1);
    }

    final response = await query;
    return _asList(response);
  }

  Future<List<Map<String, dynamic>>> post(
    String table,
    List<Map<String, dynamic>> rows, {
    bool returnRepresentation = true,
    bool mergeDuplicates = false,
    String? onConflict,
  }) async {
    if (rows.isEmpty) return [];
    final payload = rows.length == 1 ? rows.first : rows;
    dynamic query = mergeDuplicates
        ? client.from(table).upsert(payload, onConflict: onConflict)
        : client.from(table).insert(payload);
    if (returnRepresentation) {
      query = query.select();
    }
    final response = await query;
    if (!returnRepresentation) return [];
    return _asList(response);
  }

  Future<List<Map<String, dynamic>>> patch(
    String table,
    Map<String, dynamic> body, {
    Map<String, String>? queryParams,
    bool returnRepresentation = true,
  }) async {
    final params = Map<String, String>.from(queryParams ?? const {});
    params.remove('select');
    params.remove('order');
    params.remove('limit');
    params.remove('offset');

    dynamic query = client.from(table).update(body);
    query = _applyFilters(query, params);
    if (returnRepresentation) {
      query = query.select();
    }
    final response = await query;
    if (!returnRepresentation) return [];
    return _asList(response);
  }

  Future<List<Map<String, dynamic>>> delete(
    String table, {
    Map<String, String>? queryParams,
    bool returnRepresentation = false,
  }) async {
    final params = Map<String, String>.from(queryParams ?? const {});
    params.remove('select');
    params.remove('order');
    params.remove('limit');
    params.remove('offset');

    dynamic query = client.from(table).delete();
    query = _applyFilters(query, params);
    if (returnRepresentation) {
      query = query.select();
    }
    final response = await query;
    if (!returnRepresentation) return [];
    return _asList(response);
  }

  Future<List<Map<String, dynamic>>> rpc(
    String functionName, {
    Map<String, dynamic>? args,
  }) async {
    final response = await client.rpc(functionName, params: args);
    return _asList(response);
  }

  dynamic _applyFilters(dynamic query, Map<String, String> params) {
    for (final entry in params.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key == 'or') {
        final filter = value.startsWith('(') && value.endsWith(')')
            ? value.substring(1, value.length - 1)
            : value;
        query = query.or(filter);
        continue;
      }

      final dot = value.indexOf('.');
      if (dot <= 0) continue;
      final op = value.substring(0, dot);
      final raw = value.substring(dot + 1);

      switch (op) {
        case 'eq':
          query = query.eq(key, _parseScalar(raw));
          break;
        case 'neq':
          query = query.neq(key, _parseScalar(raw));
          break;
        case 'gt':
          query = query.gt(key, _parseScalar(raw));
          break;
        case 'gte':
          query = query.gte(key, _parseScalar(raw));
          break;
        case 'lt':
          query = query.lt(key, _parseScalar(raw));
          break;
        case 'lte':
          query = query.lte(key, _parseScalar(raw));
          break;
        case 'like':
          query = query.like(key, raw);
          break;
        case 'ilike':
          query = query.ilike(key, raw);
          break;
        case 'in':
          query = query.inFilter(key, _parseInList(raw));
          break;
        case 'cs':
          // PostgREST contains: cs.{a,b} sobre text[] / jsonb.
          query = query.contains(key, _parseCsList(raw));
          break;
        case 'is':
          if (raw == 'null') {
            query = query.isFilter(key, null);
          } else if (raw == 'true') {
            query = query.isFilter(key, true);
          } else if (raw == 'false') {
            query = query.isFilter(key, false);
          }
          break;
        default:
          break;
      }
    }
    return query;
  }

  dynamic _applyOrder(dynamic query, String? order) {
    if (order == null || order.isEmpty) return query;
    // "created_at.desc" o "day_of_week.asc,hour.asc"
    for (final part in order.split(',')) {
      final bits = part.trim().split('.');
      if (bits.isEmpty || bits.first.isEmpty) continue;
      final column = bits.first;
      final ascending = bits.length < 2 || bits[1] != 'desc';
      query = query.order(column, ascending: ascending);
    }
    return query;
  }

  Object? _parseScalar(String raw) {
    if (raw == 'true') return true;
    if (raw == 'false') return false;
    if (raw == 'null') return null;
    final asInt = int.tryParse(raw);
    if (asInt != null) return asInt;
    final asDouble = double.tryParse(raw);
    if (asDouble != null) return asDouble;
    return raw;
  }

  List<Object> _parseInList(String raw) {
    final trimmed = raw.startsWith('(') && raw.endsWith(')')
        ? raw.substring(1, raw.length - 1)
        : raw;
    if (trimmed.isEmpty) return const [];
    return trimmed
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .map(_parseScalar)
        .whereType<Object>()
        .toList();
  }

  List<Object> _parseCsList(String raw) {
    final trimmed = (raw.startsWith('{') && raw.endsWith('}')) ||
            (raw.startsWith('(') && raw.endsWith(')'))
        ? raw.substring(1, raw.length - 1)
        : raw;
    if (trimmed.isEmpty) return const [];
    return trimmed
        .split(',')
        .map((e) => e.trim().replaceAll('"', ''))
        .where((e) => e.isNotEmpty)
        .map(_parseScalar)
        .whereType<Object>()
        .toList();
  }

  List<Map<String, dynamic>> _asList(dynamic response) {
    if (response == null) return [];
    if (response is List) {
      return response
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (response is Map) {
      return [Map<String, dynamic>.from(response)];
    }
    return [];
  }
}
