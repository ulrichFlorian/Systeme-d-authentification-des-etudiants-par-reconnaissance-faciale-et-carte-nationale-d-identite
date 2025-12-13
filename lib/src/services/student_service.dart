// lib/src/services/student_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zauthentik/src/models/student_model.dart';

class StudentService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final CollectionReference _studentsCollection = 
      _firestore.collection('ETUDIANTS');
  
  // Cache pour optimiser les performances
  static final Map<String, StudentModel> _studentCache = {};
  
  /// Récupère tous les étudiants.
  Future<List<DocumentSnapshot>> getAllStudents() async {
    try {
      final snapshot = await _studentsCollection.get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }
  
  /// Récupère un étudiant par ID.
  Future<StudentModel?> getStudentById(String studentId) async {
    try {
      if (_studentCache.containsKey(studentId)) {
        return _studentCache[studentId];
      }

      final doc = await _studentsCollection.doc(studentId).get();
      if (!doc.exists) return null;

      final student = StudentModel.fromSnapshot(doc);
      _studentCache[studentId] = student;
      return student;
    } catch (e) {
      print('Erreur lors de la récupération de l\'étudiant: $e');
      return null;
    }
  }
  
  /// Ajoute un nouvel étudiant.
  Future<String?> addStudent(StudentModel student) async {
    try {
      if (!student.isValid()) throw Exception('Données étudiant invalides');

      final docRef = await _studentsCollection.add(student.toMap());
      _studentCache[docRef.id] = student;
      return docRef.id;
    } catch (e) {
      print('Erreur lors de l\'ajout de l\'étudiant: $e');
      return null;
    }
  }
  
  /// Met à jour un étudiant.
  Future<bool> updateStudent(String studentId, StudentModel student) async {
    try {
      if (!student.isValid()) throw Exception('Données étudiant invalides');

      await _studentsCollection.doc(studentId).update(student.toMap());
      _studentCache[studentId] = student;
      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour de l\'étudiant: $e');
      rethrow;
    }
  }
  
  /// Supprime un étudiant.
  Future<void> deleteStudent(String id) async {
    try {
      await _studentsCollection.doc(id).delete();
      _studentCache.remove(id);
    } catch (e) {
      rethrow;
    }
  }

  /// Met à jour la présence d'un étudiant.
  Future<void> updateStudentPresence(String id) async {
    try {
      await _studentsCollection.doc(id).update({
        'DERNIERE_PRESENCE': Timestamp.now(),
      });
      _studentCache[id] = (await getStudentById(id))!;
    } catch (e) {
      rethrow;
    }
  }
  
  /// Recherche des étudiants par nom ou matricule.
  Future<List<DocumentSnapshot>> searchStudents(String query) async {
    try {
      final nameResults = await _studentsCollection
          .where('NOM', isGreaterThanOrEqualTo: query.toUpperCase())
          .where('NOM', isLessThanOrEqualTo: query.toUpperCase() + '\uf8ff')
          .get();

      final matriculeResults = await _studentsCollection
          .where('MATRICULE', isGreaterThanOrEqualTo: query.toUpperCase())
          .where('MATRICULE', isLessThanOrEqualTo: query.toUpperCase() + '\uf8ff')
          .get();

      final combinedResults = <DocumentSnapshot>{};
      combinedResults.addAll(nameResults.docs);
      combinedResults.addAll(matriculeResults.docs);
      return combinedResults.toList();
    } catch (e) {
      rethrow;
    }
  }

  /// Récupère les étudiants par faculté.
  Future<List<DocumentSnapshot>> getStudentsByFaculty(String faculty) async {
    try {
      final snapshot = await _studentsCollection.where('FACULTE', isEqualTo: faculty).get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }
  
  /// Récupère les étudiants par département.
  Future<List<DocumentSnapshot>> getStudentsByDepartment(String department) async {
    try {
      final snapshot = await _studentsCollection.where('DEPARTEMENT', isEqualTo: department).get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  /// Récupère les étudiants par filière.
  Future<List<DocumentSnapshot>> getStudentsByFiliere(String filiere) async {
    try {
      final snapshot = await _studentsCollection.where('FILIERE', isEqualTo: filiere).get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }

  /// Récupère les étudiants par niveau.
  Future<List<DocumentSnapshot>> getStudentsByLevel(String level) async {
    try {
      final snapshot = await _studentsCollection.where('NIVEAU', isEqualTo: level).get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }
  
  /// Met à jour les données biométriques d'un étudiant.
  Future<void> updateStudentBiometricData(String id, Map<String, dynamic> facialData) async {
    try {
      if (!facialData.containsKey('embeddings') || facialData['embeddings'] is! List || (facialData['embeddings'] as List).length != 192) {
        throw Exception('Données biométriques invalides');
      }
      await _studentsCollection.doc(id).update({
        'FACIAL_DATA': facialData,
        'DATE_MODIFICATION': Timestamp.now(),
      });
      _studentCache[id] = (await getStudentById(id))!;
    } catch (e) {
      print('Erreur lors de la mise à jour des données biométriques: $e');
      rethrow;
    }
  }

  /// Met à jour les données de la carte d'identité.
  Future<void> updateStudentIdCardData(String id, Map<String, dynamic> cniData) async {
    try {
      await _studentsCollection.doc(id).update({
        'CNI_DATA': cniData,
        'DATE_MODIFICATION': Timestamp.now(),
      });
      _studentCache[id] = (await getStudentById(id))!;
    } catch (e) {
      rethrow;
    }
  }

  // Get students count
  Future<int> getStudentsCount() async {
    try {
      final QuerySnapshot snapshot = await _studentsCollection.get();
      return snapshot.size;
    } catch (e) {
      rethrow;
    }
  }
  
  // Get students count by faculty
  Future<Map<String, int>> getStudentsCountByFaculty() async {
    try {
      final Map<String, int> counts = {};
      final QuerySnapshot snapshot = await _studentsCollection.get();
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final faculty = data['FACULTE'] ?? 'Non défini';
        
        if (counts.containsKey(faculty)) {
          counts[faculty] = counts[faculty]! + 1;
        } else {
          counts[faculty] = 1;
        }
      }
      
      return counts;
    } catch (e) {
      rethrow;
    }
  }
  
  // Search students by multiple filters
  Future<List<DocumentSnapshot>> filterStudents({
    String? faculty,
    String? department,
    String? filiere,
    String? level,
    String? gender,
  }) async {
    try {
      Query query = _studentsCollection;
      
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
      
      if (gender != null && gender != 'Tous') {
        query = query.where('SEXE', isEqualTo: gender);
      }
      
      final QuerySnapshot snapshot = await query.get();
      return snapshot.docs;
    } catch (e) {
      rethrow;
    }
  }
  
  // Validate student data
  bool validateStudentData(StudentModel student) {
    if (student.nom.isEmpty || 
        student.prenom.isEmpty || 
        student.matricule.isEmpty || 
        student.faculte.isEmpty || 
        student.departement.isEmpty || 
        student.filiere.isEmpty || 
        student.niveau.isEmpty || 
        student.sexe.isEmpty) {
      return false;
    }
    
    // Validation du matricule (format: 2023/1234)
    final matriculeRegex = RegExp(r'^\d{4}/\d{4}$');
    if (!matriculeRegex.hasMatch(student.matricule)) {
      return false;
    }
    
    // Validation de l'email (optionnel)
    if (student.email.isNotEmpty) {
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      if (!emailRegex.hasMatch(student.email)) {
        return false;
      }
    }
    
    // Validation du numéro de téléphone (optionnel)
    if (student.telephone.isNotEmpty) {
      final phoneRegex = RegExp(r'^\+?[0-9]{8,15}$');
      if (!phoneRegex.hasMatch(student.telephone)) {
        return false;
      }
    }
    
    return true;
  }

  /// Invalide le cache pour un étudiant spécifique.
  void invalidateCache(String studentId) {
    _studentCache.remove(studentId);
  }
}