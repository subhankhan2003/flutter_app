import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../models/db_models.dart' as api;

/// A service to interact with the MongoDB Atlas backend via the FastAPI API.
/// All endpoints are user-scoped using the Firebase Auth ID token.
/// This implementation aligns with the project ERD:
///   USER, DIARY_ENTRY, EMOTIONAL_PROFILE, TREND_DATA, MEMORY_QUERY, CAREGIVER
class MongoDBService {
  static const String _productionUrl =
      'https://my-emotional-buddy-api.onrender.com';

  /// API host used by all Flutter backend requests.
  ///
  /// The Render URL is the default so debug builds on Android, iOS, web and
  /// desktop do not accidentally target localhost or the Android emulator.
  /// A local URL can still be selected explicitly with:
  /// `flutter run --dart-define=API_BASE_URL=http://localhost:8000`
  static String get _baseUrl {
    const fromDefine = String.fromEnvironment('API_BASE_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    return _productionUrl;
  }

  static final MongoDBService _instance = MongoDBService._internal();
  factory MongoDBService() => _instance;
  MongoDBService._internal();

  Future<String?> _getToken() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint(
          '[API] Firebase user is not signed in; request will be unauthenticated');
      return null;
    }
    try {
      final token = await user.getIdToken();
      debugPrint(
          '[API] Firebase ID token retrieved: ${token != null ? 'yes' : 'no'}');
      return token;
    } catch (e) {
      debugPrint('[API] Firebase ID token retrieval failed: $e');
      rethrow;
    }
  }

  Map<String, String> _headers(String? token) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  void _logResponse(Uri uri, String method, http.Response response) {
    final safeBody = response.body.length > 500
        ? '${response.body.substring(0, 500)}...'
        : response.body;
    debugPrint('[API] $method $uri');
    debugPrint('[API] status=${response.statusCode} body=$safeBody');
  }

  Future<http.Response> _execute(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    debugPrint('[API] executing $method $uri');
    try {
      late final http.Response response;
      if (method == 'POST') {
        response = await http
            .post(uri, headers: headers, body: body)
            .timeout(const Duration(seconds: 60));
      } else if (method == 'DELETE') {
        response = await http
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 30));
      } else {
        response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 30));
      }
      _logResponse(uri, method, response);
      return response;
    } catch (e) {
      debugPrint('[API] $method $uri failed before/without HTTP response: $e');
      rethrow;
    }
  }

  String _statusError(http.Response response, String fallback) {
    if (response.statusCode == 401) {
      return 'Authentication rejected (401). Please sign out and sign in again.';
    }
    try {
      final parsed = jsonDecode(response.body);
      if (parsed is Map && parsed['detail'] is String) {
        return parsed['detail'] as String;
      }
    } catch (_) {}
    return '$fallback (${response.statusCode})';
  }

  Future<http.Response> _get(String path) async {
    final token = await _getToken();
    final uri = Uri.parse('$_baseUrl$path');
    return _execute('GET', uri, headers: _headers(token));
  }

  Future<http.Response> _post(String path, Map<String, dynamic> body) async {
    final token = await _getToken();
    final uri = Uri.parse('$_baseUrl$path');
    return _execute(
      'POST',
      uri,
      headers: _headers(token),
      body: jsonEncode(body),
    );
  }

  // ===================== USER =====================

  /// GET /users/me — returns the current user's profile from MongoDB.
  Future<Map<String, dynamic>?> getUserProfile() async {
    final response = await _get('/users/me');
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    return null;
  }

  /// POST /users — creates or updates the user document.
  Future<bool> createOrUpdateUser(Map<String, dynamic> data) async {
    final response = await _post('/users', data);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
          'Backend rejected user (${response.statusCode}): ${response.body}');
    }
    return true;
  }

  // ===================== DIARY ENTRIES =====================

  /// POST /entries — persists a diary entry for the current user.
  Future<bool> createDiaryEntry(DiaryEntry entry,
      {required String userId}) async {
    final body = _uiEntryToApi(entry, userId: userId);
    final response = await _post('/entries', body);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
          'Backend rejected entry (${response.statusCode}): ${response.body}');
    }
    return true;
  }

  /// GET /entries — fetches all diary entries for the authenticated user.
  Future<List<DiaryEntry>> getUserEntries(String userId) async {
    final response = await _get('/entries');
    if (response.statusCode != 200) {
      debugPrint(
          'getUserEntries failed (${response.statusCode}): ${response.body}');
      return [];
    }
    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((e) => _apiEntryToUi(e as Map<String, dynamic>)).toList();
  }

  Map<String, dynamic> _uiEntryToApi(DiaryEntry entry,
      {required String userId}) {
    final entryDate = _parseEntryDateTime(entry.date, entry.time);
    return {
      'entryID': entry.id,
      'userID': userId,
      'entryDate': entryDate.toUtc().toIso8601String(),
      'textContent': entry.text,
      'imagePath': null,
      'audioPath': null,
      'overallEmotion': entry.emotion.toLowerCase(),
      'emotionScore': entry.confidence / 100.0,
      'aiInsight': entry.aiInsight,
      'tags': entry.tags,
      'entryType': entry.type,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  DiaryEntry _apiEntryToUi(Map<String, dynamic> map) {
    final entryDate = DateTime.parse(map['entryDate'] as String);
    final emotion =
        (map['overallEmotion'] as String? ?? 'neutral').toLowerCase();
    return DiaryEntry(
      id: map['entryID'] as String? ?? map['_id'] as String? ?? '',
      date: DateFormat('yyyy-MM-dd').format(entryDate),
      time: DateFormat('h:mm a').format(entryDate),
      emotion: emotion,
      confidence: ((map['emotionScore'] as num? ?? 0.5) * 100).round(),
      text: map['textContent'] as String? ?? '',
      aiInsight: map['aiInsight'] as String? ??
          'Reflecting on this moment supports your emotional awareness.',
      tags:
          (map['tags'] as List<dynamic>?)?.map((t) => t.toString()).toList() ??
              ['reflection', emotion],
      type: map['entryType'] as String? ??
          (map['audioPath'] != null
              ? 'voice'
              : map['imagePath'] != null
                  ? 'facial'
                  : 'text'),
    );
  }

  DateTime _parseEntryDateTime(String date, String time) {
    try {
      final parsed = DateFormat('yyyy-MM-dd h:mm a').parse('$date $time');
      return parsed;
    } catch (_) {
      return DateTime.now();
    }
  }

  // ===================== EMOTIONAL PROFILES =====================

  /// POST /emotional-profiles — saves the multimodal fusion result.
  Future<bool> saveEmotionalProfile(api.EmotionalProfile profile) async {
    final response = await _post('/emotional-profiles', profile.toMap());
    return response.statusCode == 200 || response.statusCode == 201;
  }

  /// GET /entries/{entry_id}/profile — loads the fused profile for an entry.
  Future<api.EmotionalProfile?> getProfileForEntry(String entryId) async {
    final response = await _get('/entries/$entryId/profile');
    if (response.statusCode == 200) {
      return api.EmotionalProfile.fromMap(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    return null;
  }

  // ===================== TREND DATA =====================

  /// GET /trends?period=... — fetches aggregated trend data.
  Future<List<api.TrendData>> getUserTrends(
      String userId, String period) async {
    final response = await _get('/trends?period=$period');
    if (response.statusCode != 200) return [];
    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((e) => api.TrendData.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /trends — stores a computed trend snapshot.
  Future<bool> saveTrend(api.TrendData trend) async {
    final response = await _post('/trends', trend.toMap());
    return response.statusCode == 200 || response.statusCode == 201;
  }

  /// GET /analytics?days=7 — fetches Python-computed emotional analytics
  /// (emotion distribution, daily mood trend, summary, growth score).
  Future<Map<String, dynamic>?> getAnalytics({int days = 7}) async {
    final response = await _get('/analytics?days=$days');
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    debugPrint(
        'getAnalytics failed (${response.statusCode}): ${response.body}');
    return null;
  }

  // ===================== MEMORY QUERIES =====================

  /// POST /memory-queries — logs a natural language memory query.
  Future<bool> logMemoryQuery(api.MemoryQuery query) async {
    final response = await _post('/memory-queries', query.toMap());
    return response.statusCode == 200 || response.statusCode == 201;
  }

  /// GET /memory-queries — returns the query history for the user.
  Future<List<api.MemoryQuery>> getMemoryQueries(String userId) async {
    final response = await _get('/memory-queries');
    if (response.statusCode != 200) return [];
    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((e) => api.MemoryQuery.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  // ===================== CAREGIVER =====================

  /// POST /caregiver — creates or updates the user's caregiver.
  Future<bool> saveCaregiver(api.Caregiver caregiver) async {
    final response = await _post('/caregiver', caregiver.toMap());
    return response.statusCode == 200 || response.statusCode == 201;
  }

  /// GET /caregiver — fetches the user's caregiver.
  Future<api.Caregiver?> getCaregiver(String userId) async {
    final response = await _get('/caregiver');
    if (response.statusCode == 200) {
      return api.Caregiver.fromMap(
          jsonDecode(response.body) as Map<String, dynamic>);
    }
    return null;
  }

  /// DELETE /entries/{entry_id} — deletes a diary entry and its vector search chunks.
  Future<bool> deleteDiaryEntry(String entryId) async {
    final token = await _getToken();
    final uri = Uri.parse('$_baseUrl/entries/$entryId');
    final response = await _execute(
      'DELETE',
      uri,
      headers: _headers(token),
    );
    return response.statusCode == 200 || response.statusCode == 204;
  }

  // ===================== RAG CHAT & SEARCH =====================

  /// POST /api/rag/chat — sends a message to the RAG system.
  /// Optionally passes recent conversation history for multi-turn context.
  /// Returns the AI answer, source references, and retrieval count.
  Future<Map<String, dynamic>> ragChat(
    String message, {
    List<Map<String, String>>? history,
  }) async {
    final token = await _getToken();
    final body = <String, dynamic>{'message': message};
    if (history != null && history.isNotEmpty) {
      body['history'] = history;
    }

    final uri = Uri.parse('$_baseUrl/api/rag/chat');
    final response = await _execute(
      'POST',
      uri,
      headers: _headers(token),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_statusError(response, 'RAG chat failed'));
  }

  /// POST /api/rag/search — searches memories using MongoDB Atlas Vector Search.
  /// Returns ranked memory items with semantic similarity scores and metadata.
  Future<List<Map<String, dynamic>>> semanticSearch(
    String query, {
    int topK = 10,
  }) async {
    final token = await _getToken();
    final uri = Uri.parse('$_baseUrl/api/rag/search');
    final response = await _execute(
      'POST',
      uri,
      headers: _headers(token),
      body: jsonEncode({'query': query, 'top_k': topK}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>? ?? [];
      return results.map((r) => r as Map<String, dynamic>).toList();
    }
    throw Exception(_statusError(response, 'Semantic search failed'));
  }
}
