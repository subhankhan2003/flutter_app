class User {
  final String userID; // PK
  final String name;
  final String email;
  final String passwordHash;
  final DateTime? dateOfBirth;
  final String? profilePicture;
  final DateTime createdAt;
  final DateTime? lastLogin;
  final bool isActive;

  User({
    required this.userID,
    required this.name,
    required this.email,
    required this.passwordHash,
    this.dateOfBirth,
    this.profilePicture,
    required this.createdAt,
    this.lastLogin,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'userID': userID,
      'name': name,
      'email': email,
      'passwordHash': passwordHash,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'profilePicture': profilePicture,
      'createdAt': createdAt.toIso8601String(),
      'lastLogin': lastLogin?.toIso8601String(),
      'isActive': isActive,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      userID: map['userID'],
      name: map['name'],
      email: map['email'],
      passwordHash: map['passwordHash'],
      dateOfBirth: map['dateOfBirth'] != null ? DateTime.parse(map['dateOfBirth']) : null,
      profilePicture: map['profilePicture'],
      createdAt: DateTime.parse(map['createdAt']),
      lastLogin: map['lastLogin'] != null ? DateTime.parse(map['lastLogin']) : null,
      isActive: map['isActive'] ?? true,
    );
  }
}

class DiaryEntry {
  final String entryID; // PK
  final String userID; // FK
  final DateTime entryDate;
  final String? textContent;
  final String? imagePath;
  final String? audioPath;
  final String overallEmotion;
  final double emotionScore;
  final DateTime createdAt;

  DiaryEntry({
    required this.entryID,
    required this.userID,
    required this.entryDate,
    this.textContent,
    this.imagePath,
    this.audioPath,
    required this.overallEmotion,
    required this.emotionScore,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'entryID': entryID,
      'userID': userID,
      'entryDate': entryDate.toIso8601String(),
      'textContent': textContent,
      'imagePath': imagePath,
      'audioPath': audioPath,
      'overallEmotion': overallEmotion,
      'emotionScore': emotionScore,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory DiaryEntry.fromMap(Map<String, dynamic> map) {
    return DiaryEntry(
      entryID: map['entryID'],
      userID: map['userID'],
      entryDate: DateTime.parse(map['entryDate']),
      textContent: map['textContent'],
      imagePath: map['imagePath'],
      audioPath: map['audioPath'],
      overallEmotion: map['overallEmotion'],
      emotionScore: (map['emotionScore'] ?? 0.0).toDouble(),
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}

class EmotionalProfile {
  final String profileID; // PK
  final String entryID; // FK
  final String userID; // FK
  final String? textEmotion;
  final double? textConfidence;
  final String? faceEmotion;
  final double? faceConfidence;
  final String? voiceEmotion;
  final double? voiceConfidence;
  final String fusedEmotion;
  final DateTime timestamp;

  EmotionalProfile({
    required this.profileID,
    required this.entryID,
    required this.userID,
    this.textEmotion,
    this.textConfidence,
    this.faceEmotion,
    this.faceConfidence,
    this.voiceEmotion,
    this.voiceConfidence,
    required this.fusedEmotion,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'profileID': profileID,
      'entryID': entryID,
      'userID': userID,
      'textEmotion': textEmotion,
      'textConfidence': textConfidence,
      'faceEmotion': faceEmotion,
      'faceConfidence': faceConfidence,
      'voiceEmotion': voiceEmotion,
      'voiceConfidence': voiceConfidence,
      'fusedEmotion': fusedEmotion,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory EmotionalProfile.fromMap(Map<String, dynamic> map) {
    return EmotionalProfile(
      profileID: map['profileID'],
      entryID: map['entryID'],
      userID: map['userID'],
      textEmotion: map['textEmotion'],
      textConfidence: map['textConfidence']?.toDouble(),
      faceEmotion: map['faceEmotion'],
      faceConfidence: map['faceConfidence']?.toDouble(),
      voiceEmotion: map['voiceEmotion'],
      voiceConfidence: map['voiceConfidence']?.toDouble(),
      fusedEmotion: map['fusedEmotion'],
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

class TrendData {
  final String trendID; // PK
  final String userID; // FK
  final String period;
  final String dominantEmotion;
  final int positiveCount;
  final int negativeCount;
  final int neutralCount;
  final DateTime startDate; // mapped as DateTime for Dart
  final DateTime endDate; // mapped as DateTime for Dart
  final DateTime generatedAt;

  TrendData({
    required this.trendID,
    required this.userID,
    required this.period,
    required this.dominantEmotion,
    required this.positiveCount,
    required this.negativeCount,
    required this.neutralCount,
    required this.startDate,
    required this.endDate,
    required this.generatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'trendID': trendID,
      'userID': userID,
      'period': period,
      'dominantEmotion': dominantEmotion,
      'positiveCount': positiveCount,
      'negativeCount': negativeCount,
      'neutralCount': neutralCount,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'generatedAt': generatedAt.toIso8601String(),
    };
  }

  factory TrendData.fromMap(Map<String, dynamic> map) {
    return TrendData(
      trendID: map['trendID'],
      userID: map['userID'],
      period: map['period'],
      dominantEmotion: map['dominantEmotion'],
      positiveCount: map['positiveCount'] ?? 0,
      negativeCount: map['negativeCount'] ?? 0,
      neutralCount: map['neutralCount'] ?? 0,
      startDate: DateTime.parse(map['startDate']),
      endDate: DateTime.parse(map['endDate']),
      generatedAt: DateTime.parse(map['generatedAt']),
    );
  }
}

class MemoryQuery {
  final String queryID; // PK
  final String userID; // FK
  final String queryText;
  final List<double>? queryEmbedding; // Vector
  final String retrievedEntryIDs; // as per ERD
  final String aiResponse;
  final double responseTime;
  final DateTime timestamp;

  MemoryQuery({
    required this.queryID,
    required this.userID,
    required this.queryText,
    this.queryEmbedding,
    required this.retrievedEntryIDs,
    required this.aiResponse,
    required this.responseTime,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'queryID': queryID,
      'userID': userID,
      'queryText': queryText,
      'queryEmbedding': queryEmbedding,
      'retrievedEntryIDs': retrievedEntryIDs,
      'aiResponse': aiResponse,
      'responseTime': responseTime,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory MemoryQuery.fromMap(Map<String, dynamic> map) {
    return MemoryQuery(
      queryID: map['queryID'],
      userID: map['userID'],
      queryText: map['queryText'],
      queryEmbedding: map['queryEmbedding'] != null ? List<double>.from(map['queryEmbedding']) : null,
      retrievedEntryIDs: map['retrievedEntryIDs'],
      aiResponse: map['aiResponse'],
      responseTime: (map['responseTime'] ?? 0.0).toDouble(),
      timestamp: DateTime.parse(map['timestamp']),
    );
  }
}

class Caregiver {
  final String caregiverID; // PK
  final String userID; // FK
  final String name;
  final String email;
  final String relationship;
  final String accessLevel;
  final bool notificationsEnabled;

  Caregiver({
    required this.caregiverID,
    required this.userID,
    required this.name,
    required this.email,
    required this.relationship,
    required this.accessLevel,
    required this.notificationsEnabled,
  });

  Map<String, dynamic> toMap() {
    return {
      'caregiverID': caregiverID,
      'userID': userID,
      'name': name,
      'email': email,
      'relationship': relationship,
      'accessLevel': accessLevel,
      'notificationsEnabled': notificationsEnabled,
    };
  }

  factory Caregiver.fromMap(Map<String, dynamic> map) {
    return Caregiver(
      caregiverID: map['caregiverID'],
      userID: map['userID'],
      name: map['name'],
      email: map['email'],
      relationship: map['relationship'],
      accessLevel: map['accessLevel'],
      notificationsEnabled: map['notificationsEnabled'] ?? false,
    );
  }
}
