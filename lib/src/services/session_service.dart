import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zauthentik/src/models/session_model.dart';

class SessionService {
  final CollectionReference _sessionsCollection = FirebaseFirestore.instance.collection('SESSIONS');
  static const _cacheKey = 'cached_sessions';

  Future<void> updateSessionStartTime(String id) async {
    try {
      final now = DateTime.now();
      final startTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      await _sessionsCollection.doc(id).update({
        'HEURE_DEBUT': startTime,
        'DATE_MODIFICATION': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Erreur mise à jour heure de début: $e');
    }
  }

  Future<void> updateSessionEndTime(String id) async {
    try {
      final now = DateTime.now();
      final endTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      await _sessionsCollection.doc(id).update({
        'HEURE_FIN': endTime,
        'DATE_MODIFICATION': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Erreur mise à jour heure de fin: $e');
    }
  }

  Future<void> updateSessionStatus(String id, String status) async {
    try {
      final updates = {
        'STATUT': status,
        'DATE_MODIFICATION': Timestamp.now(),
      };
      await _sessionsCollection.doc(id).update(updates);
    } catch (e) {
      throw Exception('Erreur mise à jour statut: $e');
    }
  }

  Future<List<DocumentSnapshot>> getAllSessions({int limit = 100}) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection.limit(limit).get();
      _cacheSessions(snapshot.docs);
      return snapshot.docs;
    } catch (e) {
      throw Exception('Erreur récupération sessions: $e');
    }
  }

  Future<SessionModel> getSessionById(String id) async {
    try {
      final DocumentSnapshot doc = await _sessionsCollection.doc(id).get();
      if (doc.exists) {
        return SessionModel.fromSnapshot(doc);
      } else {
        throw Exception('Session non trouvée avec ID: $id');
      }
    } catch (e) {
      throw Exception('Erreur récupération session: $e');
    }
  }

  Future<DocumentReference> addSession(SessionModel session) async {
    try {
      return await _sessionsCollection.add(session.toMap());
    } catch (e) {
      throw Exception('Erreur ajout session: $e');
    }
  }

  Future<void> updateSession(String id, SessionModel session) async {
    try {
      await _sessionsCollection.doc(id).update(session.toMap());
    } catch (e) {
      throw Exception('Erreur mise à jour session: $e');
    }
  }

  Future<void> deleteSession(String id) async {
    try {
      await _sessionsCollection.doc(id).delete();
    } catch (e) {
      throw Exception('Erreur suppression session: $e');
    }
  }

  Future<List<DocumentSnapshot>> getSessionsByFaculty(String faculty, {int limit = 50}) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('FACULTE', isEqualTo: faculty)
          .limit(limit)
          .get();
      return snapshot.docs;
    } catch (e) {
      throw Exception('Erreur récupération sessions par faculté: $e');
    }
  }

  Future<List<DocumentSnapshot>> getSessionsByDepartment(String department) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('DEPARTEMENT', isEqualTo: department)
          .get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> getSessionsByFiliere(String filiere) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('FILIERE', isEqualTo: filiere)
          .get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> getSessionsByLevel(String level) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('NIVEAU', isEqualTo: level)
          .get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> getSessionsByStatus(String status) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('STATUT', isEqualTo: status)
          .get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> getSessionsByDate(String date) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('DATE', isEqualTo: date)
          .get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> getSessionsBySupervisor(String supervisorId) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('SURVEILLANTS', arrayContains: supervisorId)
          .get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> getTodaySessions() async {
    try {
      final today = DateTime.now();
      final dateStr = '${today.day.toString().padLeft(2, '0')}-'
          '${today.month.toString().padLeft(2, '0')}-'
          '${today.year}';
      final QuerySnapshot snapshot = await _sessionsCollection
          .where('DATE', isEqualTo: dateStr)
          .get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> getUpcomingSessions(int days) async {
    try {
      final List<DocumentSnapshot> allSessions = await getAllSessions();
      final List<DocumentSnapshot> upcomingSessions = [];
      final now = DateTime.now();
      final maxDate = now.add(Duration(days: days));
      
      for (var session in allSessions) {
        final data = session.data() as Map<String, dynamic>;
        final dateStr = data['DATE'] as String?;
        
        if (dateStr != null && dateStr.isNotEmpty) {
          try {
            final parts = dateStr.split('-');
            if (parts.length == 3) {
              final sessionDate = DateTime(
                int.parse(parts[2]), // year
                int.parse(parts[1]), // month
                int.parse(parts[0]), // day
              );
              
              if (sessionDate.isAfter(now) && 
                  sessionDate.isBefore(maxDate) &&
                  data['STATUT'] == 'programme') {
                upcomingSessions.add(session);
              }
            }
          } catch (e) {
            continue;
          }
        }
      }
      return upcomingSessions;
    } catch (e) {
      rethrow;
    }
  }

  Future<int> getSessionsCount() async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection.get();
      return snapshot.size;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, int>> getSessionsCountByStatus() async {
    try {
      final Map<String, int> counts = {
        'programme': 0,
        'en_cours': 0,
        'termine': 0,
        'annule': 0,
      };
      final QuerySnapshot snapshot = await _sessionsCollection.get();
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final status = data['STATUT'] ?? 'unknown';
        if (counts.containsKey(status)) {
          counts[status] = counts[status]! + 1;
        }
      }
      return counts;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> searchSessions(String query) async {
    try {
      final QuerySnapshot snapshot = await _sessionsCollection.get();
      final List<DocumentSnapshot> results = [];
      final normalizedQuery = query.toLowerCase();
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final name = (data['NOM'] ?? '').toString().toLowerCase();
        final subject = (data['MATIERE'] ?? '').toString().toLowerCase();
        final description = (data['DESCRIPTION'] ?? '').toString().toLowerCase();
        final room = (data['SALLE'] ?? '').toString().toLowerCase();
        final filiere = (data['FILIERE'] ?? '').toString().toLowerCase();
        
        if (name.contains(normalizedQuery) || 
            subject.contains(normalizedQuery) || 
            description.contains(normalizedQuery) || 
            room.contains(normalizedQuery) ||
            filiere.contains(normalizedQuery)) {
          results.add(doc);
        }
      }
      return results;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<DocumentSnapshot>> filterSessions({
    String? faculty,
    String? department,
    String? filiere,
    String? level,
    String? status,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    try {
      Query query = _sessionsCollection;
      
      if (faculty != null && faculty != 'Tous') {
        query = query.where('FACULTE', isEqualTo: faculty);
      }
      
      if (department != null && department != 'Tous') {
        query = query.where('DEPARTEMENT', isEqualTo: department);
      }
      
      if (filiere != null && filiere != 'Tous') {
        query = query.where('FILIERE', isEqualTo: filiere);
      }
      
      if (level != null && level != 'Tous') {
        query = query.where('NIVEAU', isEqualTo: level);
      }
      
      if (status != null && status != 'Tous') {
        query = query.where('STATUT', isEqualTo: status);
      }
      
      final QuerySnapshot snapshot = await query.get();
      
      if (fromDate != null || toDate != null) {
        return snapshot.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final dateStr = data['DATE'] as String?;
          
          if (dateStr == null || dateStr.isEmpty) {
            return false;
          }
          
          try {
            final parts = dateStr.split('-');
            if (parts.length != 3) return false;
            
            final sessionDate = DateTime(
              int.parse(parts[2]), // year
              int.parse(parts[1]), // month
              int.parse(parts[0]), // day
            );
            
            bool matches = true;
            
            if (fromDate != null) {
              matches = matches && (sessionDate.isAtSameMomentAs(fromDate) || 
                                  sessionDate.isAfter(fromDate));
            }
            
            if (toDate != null) {
              matches = matches && (sessionDate.isAtSameMomentAs(toDate) || 
                                  sessionDate.isBefore(toDate));
            }
            
            return matches;
          } catch (e) {
            return false;
          }
        }).toList();
      }
      
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> assignSupervisor(String sessionId, String supervisorId) async {
    try {
      final DocumentSnapshot doc = await _sessionsCollection.doc(sessionId).get();
      if (!doc.exists) {
        throw Exception('Session non trouvée');
      }
      
      final data = doc.data() as Map<String, dynamic>;
      List<String> supervisors = [];
      
      if (data['SURVEILLANTS'] != null) {
        if (data['SURVEILLANTS'] is List) {
          supervisors = List<String>.from(data['SURVEILLANTS']);
        } else if (data['SURVEILLANTS'] is String) {
          supervisors = [data['SURVEILLANTS']];
        }
      }
      
      if (!supervisors.contains(supervisorId)) {
        supervisors.add(supervisorId);
        await _sessionsCollection.doc(sessionId).update({
          'SURVEILLANTS': supervisors,
          'DATE_MODIFICATION': Timestamp.now(),
        });
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> removeSupervisor(String sessionId, String supervisorId) async {
    try {
      final DocumentSnapshot doc = await _sessionsCollection.doc(sessionId).get();
      if (!doc.exists) {
        throw Exception('Session non trouvée');
      }
      
      final data = doc.data() as Map<String, dynamic>;
      List<String> supervisors = [];
      
      if (data['SURVEILLANTS'] != null) {
        if (data['SURVEILLANTS'] is List) {
          supervisors = List<String>.from(data['SURVEILLANTS']);
        } else if (data['SURVEILLANTS'] is String) {
          supervisors = [data['SURVEILLANTS']];
        }
      }
      
      supervisors.remove(supervisorId);
      await _sessionsCollection.doc(sessionId).update({
        'SURVEILLANTS': supervisors,
        'DATE_MODIFICATION': Timestamp.now(),
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _cacheSessions(List<DocumentSnapshot> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    final sessionData = sessions.map((doc) => {
          'id': doc.id,
          'data': doc.data() as Map<String, dynamic>,
        }).toList();
    await prefs.setString(_cacheKey, jsonEncode(sessionData));
  }

  Future<List<Object>> getCachedSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      final List<dynamic> sessionData = jsonDecode(cached);
      return sessionData.map((data) {
        return FakeDocumentSnapshot(data['id'], data['data']);
      }).toList();
    }
    return [];
  }
}

class FakeDocumentSnapshot {
  final String _id;
  final Map<String, dynamic> _data;

  FakeDocumentSnapshot(this._id, this._data);

  String get id => _id;
  //ignore: non_constant_identifier_names
  Map<String, dynamic>?Ammodata() => _data;
  bool get exists => _data.isNotEmpty;

  dynamic operator [](Object key) {
    if (key is String) {
      if (_data.containsKey(key)) {
        return _data[key];
      }
      throw StateError('Aucune donnée trouvée pour le champ: $key');
    } else if (key is FieldPath) {
      final path = key.components;
      dynamic current = _data;
      for (final component in path) {
        if (current is Map<String, dynamic> && current.containsKey(component)) {
          current = current[component];
        } else {
          throw StateError('Aucune donnée trouvée pour le chemin: ${key.components.join('.')}');
        }
      }
      return current;
    }
    throw ArgumentError('La clé doit être un String ou un FieldPath, reçu: ${key.runtimeType}');
  }

  DocumentReference get reference => FirebaseFirestore.instance.doc('SESSIONS/$_id');
  FakeSnapshotMetadata get metadata => FakeSnapshotMetadata(isFromCache: true, hasPendingWrites: false);

  T get<T>(Object field) {
    final value = this[field];
    if (value is T) {
      return value;
    }
    throw StateError('La valeur pour $field n\'est pas de type $T');
  }
}

class FakeSnapshotMetadata {
  final bool isFromCache;
  final bool hasPendingWrites;

  FakeSnapshotMetadata({
    required this.isFromCache,
    required this.hasPendingWrites,
  });
}