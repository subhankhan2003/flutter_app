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
  static const String _localUrl = 'http://localhost:8000';
  static const String _androidEmulatorUrl = 'http://10.0.2.2:8000';

  /// API host used by diary, RAG chat, and memory search.
  ///
  /// Override at build/run time:
  /// `flutter run --dart-define=API_BASE_URL=https://my-emotional-buddy-api.onrender.com`
  ///
  /// Defaults:
  /// - release builds → Render HTTPS URL
  /// - Android emulator debug → `http://10.0.2.2:8000`
  /// - Chrome / iOS / desktop debug → `http://localhost:8000`
  static String get _baseUrl {
    const fromDefine = String.fromEnvironment('API_BASE_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    if (kReleaseMode) return _productionUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return _androidEmulatorUrl;
    }
    return _localUrl;
  }

  static final MongoDBService _instance = MongoDBService._internal();
  factory MongoDBService() => _instance;
  MongoDBService._internal();

  Future<String?> _getToken() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return await user.getIdToken();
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

  Future<http.Response> _get(String path) async {
    final token = await _getToken();
    return http
        .get(Uri.parse('$_baseUrl$path'), headers: _headers(token))
        .timeout(const Duration(seconds: 30));
  }

  Future<http.Response> _post(String path, Map<String, dynamic> body) async {
    final token = await _getToken();
    return http
        .post(
          Uri.parse('$_baseUrl$path'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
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
    final response = await http
        .delete(
          Uri.parse('$_baseUrl/entries/$entryId'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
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

    final response = await http
        .post(
          Uri.parse('$_baseUrl/api/rag/chat'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    // Parse error detail from backend
    String errorMsg;
    try {
      final errorBody = jsonDecode(response.body) as Map<String, dynamic>;
      errorMsg = errorBody['detail'] as String? ?? 'Unknown server error';
    } catch (_) {
      errorMsg = 'Server returned ${response.statusCode}';
    }
    throw Exception(errorMsg);
  }

  /// POST /api/rag/search — searches memories using MongoDB Atlas Vector Search.
  /// Returns ranked memory items with semantic similarity scores and metadata.
  Future<List<Map<String, dynamic>>> semanticSearch(
    String query, {
    int topK = 10,
  }) async {
    final token = await _getToken();
    final response = await http
        .post(
          Uri.parse('$_baseUrl/api/rag/search'),
          headers: _headers(token),
          body: jsonEncode({'query': query, 'top_k': topK}),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>? ?? [];
      return results.map((r) => r as Map<String, dynamic>).toList();
    }
    throw Exception(
        'Semantic search failed (${response.statusCode}): ${response.body}');
  }
}
