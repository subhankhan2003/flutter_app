import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_data.dart';
import 'mongodb_service.dart';

class UserStats {
  final int entriesCount;
  final int streak;
  final int stability;
  final double avgMood;
  final String dominantEmotion;
  final String displayName;
  final String fullName;
  final String email;
  final String? lastEntryDate;
  final String? dateOfBirth;
  final String? profilePhotoPath;
  final String? firstLoginDate;
  final bool isProfileSetup;

  const UserStats({
    this.entriesCount = 0,
    this.streak = 0,
    this.stability = 85,
    this.avgMood = 8.0,
    this.dominantEmotion = 'happy',
    this.displayName = '',
    this.fullName = '',
    this.email = '',
    this.lastEntryDate,
    this.dateOfBirth,
    this.profilePhotoPath,
    this.firstLoginDate,
    this.isProfileSetup = false,
  });

  String get firstName {
    final nameToUse = fullName.isNotEmpty
        ? fullName
        : (displayName.isNotEmpty ? displayName : email);
    return UserDataService.extractFirstName(nameToUse);
  }

  factory UserStats.fromMap(Map<String, dynamic> data, {User? fallbackUser}) {
    final authUser = fallbackUser ?? FirebaseAuth.instance.currentUser;
    final fallbackName = (authUser?.displayName != null &&
            authUser!.displayName!.isNotEmpty)
        ? authUser.displayName!
        : (authUser?.email != null && authUser!.email!.isNotEmpty)
            ? authUser.email!.split('@').first
            : '';

    final resolvedFullName = data['fullName'] as String? ??
        data['displayName'] as String? ??
        data['name'] as String? ??
        fallbackName;

    return UserStats(
      entriesCount: (data['entriesCount'] as num?)?.toInt() ?? 0,
      streak: (data['streak'] as num?)?.toInt() ?? 0,
      stability: (data['stability'] as num?)?.toInt() ?? 85,
      avgMood: (data['avgMood'] as num?)?.toDouble() ?? 8.0,
      dominantEmotion: data['dominantEmotion'] as String? ?? 'happy',
      displayName: data['displayName'] as String? ?? resolvedFullName,
      fullName: resolvedFullName,
      email: data['email'] as String? ?? (authUser?.email ?? ''),
      lastEntryDate: data['lastEntryDate'] as String?,
      dateOfBirth: data['dateOfBirth'] as String?,
      profilePhotoPath: data['profilePhotoPath'] as String? ??
          data['profilePicture'] as String?,
      firstLoginDate: data['firstLoginDate'] as String?,
      isProfileSetup: data['isProfileSetup'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'entriesCount': entriesCount,
      'streak': streak,
      'stability': stability,
      'avgMood': avgMood,
      'dominantEmotion': dominantEmotion,
      'displayName': displayName,
      'fullName': fullName,
      'firstName': firstName,
      'email': email,
      'lastEntryDate': lastEntryDate,
      'dateOfBirth': dateOfBirth,
      'profilePhotoPath': profilePhotoPath,
      'firstLoginDate': firstLoginDate,
      'isProfileSetup': isProfileSetup,
    };
  }

  UserStats copyWith({
    int? entriesCount,
    int? streak,
    int? stability,
    double? avgMood,
    String? dominantEmotion,
    String? displayName,
    String? fullName,
    String? email,
    String? lastEntryDate,
    String? dateOfBirth,
    String? profilePhotoPath,
    String? firstLoginDate,
    bool? isProfileSetup,
  }) {
    return UserStats(
      entriesCount: entriesCount ?? this.entriesCount,
      streak: streak ?? this.streak,
      stability: stability ?? this.stability,
      avgMood: avgMood ?? this.avgMood,
      dominantEmotion: dominantEmotion ?? this.dominantEmotion,
      displayName: displayName ?? this.displayName,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      lastEntryDate: lastEntryDate ?? this.lastEntryDate,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      profilePhotoPath: profilePhotoPath ?? this.profilePhotoPath,
      firstLoginDate: firstLoginDate ?? this.firstLoginDate,
      isProfileSetup: isProfileSetup ?? this.isProfileSetup,
    );
  }
}

/// Real-time data service backed by MongoDB Atlas via FastAPI.
/// Keeps reactive in-memory streams for the UI and persists every mutation
/// to the backend. User-scoped data isolation is enforced by Firebase Auth
/// tokens sent with each request.
class UserDataService {
  UserDataService._internal() {
    _startRealtimePolling();
  }
  static final UserDataService instance = UserDataService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final MongoDBService _api = MongoDBService();

  final StreamController<UserStats> _statsController =
      StreamController<UserStats>.broadcast();
  final StreamController<List<DiaryEntry>> _entriesController =
      StreamController<List<DiaryEntry>>.broadcast();

  UserStats _currentStats = const UserStats();
  List<DiaryEntry> _entries = [];
  Timer? _pollTimer;
  bool _isRefreshing = false;

  void _startRealtimePolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      final user = _auth.currentUser;
      if (user != null && !_isRefreshing) {
        await _refreshFromBackend();
      }
    });
  }

  String? get currentUid => _auth.currentUser?.uid;
  List<DiaryEntry> get entries => List.unmodifiable(_entries);

  static String extractFirstName(String? rawName) {
    if (rawName == null) return '';
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return '';

    final cleanName = trimmed.contains('@') ? trimmed.split('@').first : trimmed;
    final parts = cleanName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return cleanName;

    final first = parts.first;
    return '${first[0].toUpperCase()}${first.substring(1)}';
  }

  /// Initialize the user document in MongoDB and load persisted/app stats.
  Future<void> initializeUserDoc(User user, {String? fullName}) async {
    final prefs = await SharedPreferences.getInstance();
    final uid = user.uid;

    final isSetup = prefs.getBool('${uid}_isProfileSetup') ?? false;
    final dob = prefs.getString('${uid}_dateOfBirth');
    final photoPath = prefs.getString('${uid}_profilePhotoPath');
    String? firstLogin = prefs.getString('${uid}_firstLoginDate');
    if (firstLogin == null) {
      firstLogin = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
      await prefs.setString('${uid}_firstLoginDate', firstLogin);
    }

    final resolvedFullName = (fullName != null && fullName.trim().isNotEmpty)
        ? fullName.trim()
        : (user.displayName != null && user.displayName!.isNotEmpty)
            ? user.displayName!
            : (user.email != null && user.email!.isNotEmpty)
                ? user.email!.split('@').first
                : '';

    // Sync user profile with backend.
    debugPrint('[initializeUserDoc] Syncing user $uid to backend...');
    try {
      await _api.createOrUpdateUser({
        'userID': uid,
        'name': resolvedFullName,
        'email': user.email ?? '',
        'passwordHash': '',
        'dateOfBirth': dob,
        'profilePicture': photoPath,
        'lastLogin': DateTime.now().toUtc().toIso8601String(),
        'isActive': true,
      });
      debugPrint('[initializeUserDoc] User synced to backend successfully.');
    } catch (e) {
      debugPrint('[initializeUserDoc] Backend FAILED: $e');
    }

    _currentStats = UserStats(
      displayName: resolvedFullName,
      fullName: resolvedFullName,
      email: user.email ?? '',
      entriesCount: 0,
      streak: 1,
      stability: 85,
      avgMood: 8.0,
      dominantEmotion: 'happy',
      dateOfBirth: dob,
      profilePhotoPath: photoPath,
      firstLoginDate: firstLogin,
      isProfileSetup: isSetup,
    );

    await _refreshFromBackend();
  }

  Future<UserStats> getUserStatsOnce() async {
    final user = _auth.currentUser;
    if (user != null && _currentStats.email.isEmpty) {
      await initializeUserDoc(user);
    }
    return _currentStats;
  }

  Stream<UserStats> streamUserStats() async* {
    yield await getUserStatsOnce();
    yield* _statsController.stream;
  }

  Stream<List<DiaryEntry>> streamUserEntries({int limit = 20}) async* {
    yield List.unmodifiable(_entries.take(limit).toList());
    yield* _entriesController.stream.map((list) => list.take(limit).toList());
  }

  /// Persists a new entry to MongoDB and refreshes local streams.
  Future<void> saveEntry({
    required String text,
    required String emotion,
    required int confidence,
    required String type,
    String? mediaPath,
    List<String>? tags,
    String? aiInsight,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final timeStr = DateFormat('h:mm a').format(now);

    final resolvedTags = tags != null && tags.isNotEmpty
        ? tags
        : ['reflection', emotion.toLowerCase(), type];

    final defaultInsight = aiInsight ?? _generateInsightForEmotion(emotion);

    final newEntry = DiaryEntry(
      id: 'entry_${now.millisecondsSinceEpoch}',
      date: todayStr,
      time: timeStr,
      emotion: emotion.toLowerCase(),
      confidence: confidence,
      text: text,
      aiInsight: defaultInsight,
      tags: resolvedTags,
      type: type,
    );

    debugPrint('[saveEntry] Saving entry ${newEntry.id} for user ${user.uid}');
    try {
      final success = await _api.createDiaryEntry(newEntry, userId: user.uid);
      debugPrint('[saveEntry] Backend response: success=$success');
    } catch (e) {
      debugPrint('[saveEntry] Backend FAILED: $e');
      rethrow;
    }
    await _refreshFromBackend();
    debugPrint('[saveEntry] Refresh complete. Entries: ${_entries.length}');
  }

  /// Updates the user's display name both locally and in MongoDB.
  Future<void> updateUserName(String newFullName) async {
    final user = _auth.currentUser;
    final trimmed = newFullName.trim();
    if (trimmed.isEmpty) throw Exception('Name cannot be empty.');

    if (user != null) {
      try {
        await user.updateDisplayName(trimmed);
        await user.reload();
      } catch (_) {}
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('${user.uid}_fullName', trimmed);
    }

    await _api.createOrUpdateUser({
      'userID': user?.uid,
      'name': trimmed,
      'email': user?.email ?? _currentStats.email,
      'lastLogin': DateTime.now().toUtc().toIso8601String(),
    });

    _currentStats = _currentStats.copyWith(
      fullName: trimmed,
      displayName: trimmed,
    );
    _statsController.add(_currentStats);
  }

  /// Completes the onboarding profile and syncs it to MongoDB.
  Future<void> completeProfileSetup({
    required String fullName,
    required String dateOfBirth,
    String? profilePhotoPath,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final trimmed = fullName.trim();
    if (trimmed.isNotEmpty) {
      try {
        await user.updateDisplayName(trimmed);
        await user.reload();
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${user.uid}_isProfileSetup', true);
    await prefs.setString('${user.uid}_dateOfBirth', dateOfBirth);
    if (profilePhotoPath != null) {
      await prefs.setString('${user.uid}_profilePhotoPath', profilePhotoPath);
    }
    if (trimmed.isNotEmpty) {
      await prefs.setString('${user.uid}_fullName', trimmed);
    }

    debugPrint('[completeProfileSetup] Syncing profile for user ${user.uid}...');
    try {
      await _api.createOrUpdateUser({
        'userID': user.uid,
        'name': trimmed.isNotEmpty ? trimmed : _currentStats.fullName,
        'email': user.email ?? _currentStats.email,
        'dateOfBirth': dateOfBirth,
        'profilePicture': profilePhotoPath,
        'lastLogin': DateTime.now().toUtc().toIso8601String(),
        'isActive': true,
      });
      debugPrint('[completeProfileSetup] Profile synced to backend successfully.');
    } catch (e) {
      debugPrint('[completeProfileSetup] Backend FAILED: $e');
      rethrow;
    }

    _currentStats = _currentStats.copyWith(
      fullName: trimmed.isNotEmpty ? trimmed : _currentStats.fullName,
      displayName: trimmed.isNotEmpty ? trimmed : _currentStats.displayName,
      dateOfBirth: dateOfBirth,
      profilePhotoPath: profilePhotoPath,
      isProfileSetup: true,
    );
    _statsController.add(_currentStats);
  }

  /// Updates the profile photo path locally and in MongoDB.
  Future<void> updateProfilePhoto(String? path) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final prefs = await SharedPreferences.getInstance();
    if (path == null) {
      await prefs.remove('${user.uid}_profilePhotoPath');
    } else {
      await prefs.setString('${user.uid}_profilePhotoPath', path);
    }

    await _api.createOrUpdateUser({
      'userID': user.uid,
      'name': _currentStats.fullName,
      'email': user.email ?? _currentStats.email,
      'profilePicture': path,
      'lastLogin': DateTime.now().toUtc().toIso8601String(),
    });

    _currentStats = _currentStats.copyWith(profilePhotoPath: path);
    _statsController.add(_currentStats);
  }

  /// Pulls the latest entries from MongoDB and recomputes stats.
  Future<void> _refreshFromBackend() async {
    final user = _auth.currentUser;
    if (user == null || _isRefreshing) return;
    _isRefreshing = true;

    try {
      final backendEntries = await _api.getUserEntries(user.uid);
      _entries = backendEntries;
      _entriesController.add(List.unmodifiable(_entries));

      // Recompute stats from the persisted entries.
      final computed = _computeStats(_entries);
      _currentStats = _currentStats.copyWith(
        entriesCount: computed.entriesCount,
        streak: computed.streak,
        stability: computed.stability,
        avgMood: computed.avgMood,
        dominantEmotion: computed.dominantEmotion,
        lastEntryDate: computed.lastEntryDate,
      );
      _statsController.add(_currentStats);
    } catch (e) {
      // Keep existing in-memory state on network failure.
      debugPrint('_refreshFromBackend error: $e');
    } finally {
      _isRefreshing = false;
    }
  }

  UserStats _computeStats(List<DiaryEntry> entries) {
    if (entries.isEmpty) return const UserStats();

    final positive = {'happy', 'calm', 'confident', 'peaceful', 'excited'};
    final negative = {'sad', 'stressed', 'anxious', 'angry', 'lonely'};

    int stability = 85;
    final emotionCounts = <String, int>{};

    for (final entry in entries) {
      final e = entry.emotion.toLowerCase();
      emotionCounts[e] = (emotionCounts[e] ?? 0) + 1;
      if (positive.contains(e)) {
        stability = (stability + 1).clamp(50, 99);
      } else if (negative.contains(e)) {
        stability = (stability - 1).clamp(50, 99);
      }
    }

    final dominantEmotion = emotionCounts.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    final avgMood = entries.fold<double>(0.0, (sum, e) => sum + e.confidence) /
        entries.length;

    return UserStats(
      entriesCount: entries.length,
      streak: _calculateStreak(entries),
      stability: stability,
      avgMood: avgMood,
      dominantEmotion: dominantEmotion,
      lastEntryDate: entries.first.date,
    );
  }

  int _calculateStreak(List<DiaryEntry> entries) {
    if (entries.isEmpty) return 0;
    final dates = entries
        .map((e) => DateTime.tryParse(e.date))
        .whereType<DateTime>()
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList();
    dates.sort((a, b) => b.compareTo(a));

    int streak = 1;
    for (int i = 1; i < dates.length; i++) {
      if (dates[i].difference(dates[i - 1]).inDays == -1) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  String _generateInsightForEmotion(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
        return 'Celebrating your positive emotions helps anchor gratitude and long-term resilience.';
      case 'calm':
        return 'Your peaceful state fosters clarity and mental restoration. A great foundation for the day.';
      case 'excited':
        return 'High energy and excitement can be channeled into your key goals and passions.';
      case 'stressed':
        return 'Take a deep breath. Acknowledging your stress is the first step toward releasing tension.';
      case 'anxious':
        return 'Anxiety is temporary. Ground yourself in the present moment with gentle breathing.';
      case 'sad':
        return 'Allowing yourself to feel sad is healthy. Be gentle with yourself and rest.';
      default:
        return 'Writing down how you feel enhances self-awareness and emotional regulation.';
    }
  }

  void dispose() {
    _pollTimer?.cancel();
    _statsController.close();
    _entriesController.close();
  }
}
