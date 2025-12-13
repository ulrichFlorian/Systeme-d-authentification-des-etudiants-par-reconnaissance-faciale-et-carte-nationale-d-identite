import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class SessionModel {
  final String id;
  final String sessionId;
  final String name;
  final String subject;
  final String description;
  final String date;
  final String startime;
  final String endtime;
  final String room;
  final String faculty;
  final String department;
  final String filiere;
  final String level;
  final List<String> surveillantIds;
  final String status;
  final Timestamp creationDate;
  final bool notifications;
  final Timestamp? modificationDate;
  final String comments;

  SessionModel({
    required this.id,
    required this.sessionId,
    required this.name,
    required this.subject,
    required this.description,
    required this.date,
    required this.startime,
    required this.endtime,
    required this.room,
    required this.faculty,
    required this.department,
    required this.filiere,
    required this.level,
    required this.surveillantIds,
    required this.status,
    required this.creationDate,
    this.notifications = false,
    this.modificationDate,
    this.comments = 'commentaire...',
  });

  factory SessionModel.fromSnapshot(DocumentSnapshot snapshot) {
    final data = snapshot.data() as Map<String, dynamic>;
    return SessionModel.fromFirestore(snapshot.id, data);
  }

  factory SessionModel.fromFirestore(String documentId, Map<String, dynamic> data) {
    List<String> surveillants = [];
    if (data['SURVEILLANTS'] != null) {
      try {
        if (data['SURVEILLANTS'] is List) {
          surveillants = List<String>.from(data['SURVEILLANTS']);
        } else if (data['SURVEILLANTS'] is String) {
          surveillants = [data['SURVEILLANTS']];
        }
      } catch (e) {
        debugPrint('Erreur parsing SURVEILLANTS: $e');
      }
    }

    return SessionModel(
      id: documentId,
      sessionId: data['ID_S'] ?? '',
      name: data['TITRE'] ?? data['MATIERE'] ?? '',
      subject: data['MATIERE'] ?? '',
      description: data['DESCRIPTION'] ?? '',
      date: _validateDate(data['DATE'] ?? ''),
      startime: _validateTime(data['HEURE_DEBUT'] ?? ''),
      endtime: _validateTime(data['HEURE_FIN'] ?? ''),
      room: data['SALLE'] ?? '',
      faculty: data['FACULTE'] ?? '',
      department: data['DEPARTEMENT'] ?? '',
      filiere: data['FILIERE'] ?? '',
      level: data['NIVEAU'] ?? '',
      surveillantIds: surveillants,
      status: data['STATUT'] ?? 'programme',
      creationDate: data['DATE_CREATION'] ?? Timestamp.now(),
      notifications: data['NOTIFICATIONS'] ?? false,
      modificationDate: data['DATE_MODIFICATION'],
      comments: data['COMMENTS'] ?? '',
    );
  }

  static String _validateDate(String date) {
    if (date.isEmpty || !RegExp(r'^\d{2}-\d{2}-\d{4}$').hasMatch(date)) {
      debugPrint('Date invalide: $date');
      return 'Non spécifié';
    }
    return date;
  }

  static String _validateTime(String? time) {
    if (time == null || time.isEmpty || !RegExp(r'^\d{2}:\d{2}$').hasMatch(time)) {
      // Return current time if invalid or null when needed
      final now = DateTime.now();
      return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    }
    try {
      final parts = time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
        debugPrint('Heure hors limites: $time');
        final now = DateTime.now();
        return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      }
      return time;
    } catch (e) {
      debugPrint('Erreur lors de la validation de l\'heure: $e');
      final now = DateTime.now();
      return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'ID_S': sessionId,
      'TITRE': name,
      'MATIERE': subject,
      'DESCRIPTION': description,
      'DATE': date,
      'HEURE_DEBUT': startime,
      'HEURE_FIN': endtime,
      'SALLE': room,
      'FACULTE': faculty,
      'DEPARTEMENT': department,
      'FILIERE': filiere,
      'NIVEAU': level,
      'SURVEILLANTS': surveillantIds,
      'STATUT': status,
      'DATE_CREATION': creationDate,
      'DATE_MODIFICATION': modificationDate ?? creationDate,
      'NOTIFICATIONS': notifications,
      'COMMENTS': comments,
    };
  }

  SessionModel copyWith({
    String? id,
    String? sessionId,
    String? name,
    String? subject,
    String? description,
    String? date,
    String? startime, // Renamed 'time' to 'startime' for clarity
    String? endtime, // Added endtime to parameters
    String? room,
    String? faculty,
    String? department,
    String? filiere,
    String? level,
    List<String>? surveillantIds,
    String? status,
    Timestamp? creationDate,
    bool? notifications,
    Timestamp? modificationDate,
    String? comments,
  }) {
    return SessionModel(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      name: name ?? this.name,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      date: date ?? this.date,
      startime: startime ?? this.startime,
      endtime: endtime ?? this.endtime,
      room: room ?? this.room,
      faculty: faculty ?? this.faculty,
      department: department ?? this.department,
      filiere: filiere ?? this.filiere,
      level: level ?? this.level,
      surveillantIds: surveillantIds ?? this.surveillantIds,
      status: status ?? this.status,
      creationDate: creationDate ?? this.creationDate,
      notifications: notifications ?? this.notifications,
      modificationDate: modificationDate ?? this.modificationDate,
      comments: comments ?? this.comments,
    );
  }

  static String generateSessionId(String name, String subject, String room) {
    try {
      final nameInitial = name.isNotEmpty ? name.substring(0, 1) : 'X';
      final subjectInitial = subject.isNotEmpty ? subject.substring(0, 2) : 'XX';
      final roomInitial = room.isNotEmpty ? room.substring(0, 1) : 'X';
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final substringTimestamp = timestamp.length >= 13 ? timestamp.substring(timestamp.length - 4) : timestamp;
      return "ZS${nameInitial.toUpperCase()}${subjectInitial.toUpperCase()}${roomInitial.toUpperCase()}$substringTimestamp";
    } catch (e) {
      debugPrint('Erreur génération ID: $e');
      return "ZS${DateTime.now().millisecondsSinceEpoch}";
    }
  }

  factory SessionModel.fromMap(Map<String, dynamic> data, [String? id]) {
    return SessionModel.fromFirestore(id ?? data['id'] ?? '', data);
  }

  get studentIds => null;
}