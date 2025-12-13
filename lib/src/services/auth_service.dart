// lib/src/services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zauthentik/src/models/supervisor_model.dart';
import 'firebase_config.dart';

// Structure pour les données de l'administrateur
class AdminData {
  final String docId; // ID Firestore du document
  final String id; // ID_A métier
  late final String name;
  late final String email;
  late final String password;  // Dans une application réelle, on ne stockerait pas le mot de passe en clair
  late final String phone;

  AdminData({
    required this.docId,
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.phone,
  });

  factory AdminData.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return AdminData(
      docId: doc.id, // ID Firestore
      id: data['ID_A'] ?? '',
      name: data['NOM'] ?? '',
      email: data['MAIL'] ?? '',
      password: data['PASSWORD'] ?? '',
      phone: data['TEL'] ?? '',
    );
  }
}

// Structure pour les données du surveillant
class SupervisorData {
  final String id;
  final String name;
  final String email;
  final String phone;

  SupervisorData({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
  });

  factory SupervisorData.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SupervisorData(
      id: doc.id,
      name: data['NOM'] ?? '',
      email: data['MAIL'] ?? '',
      phone: data['TEL'] ?? '',
    );
  }
}

// Résultat de l'authentification
class AuthResult {
  final bool success;
  final String message;
  final dynamic userData;
  final bool isOfflineMode;

  AuthResult({
    required this.success,
    required this.message,
    this.userData,
    this.isOfflineMode = false,
  });
}

class AuthService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Authentification de l'administrateur
  Future<AuthResult> authenticateAdmin(String email, String password) async {
    try {
      // Vérifier si nous sommes en mode hors ligne
      if (FirebaseConfig.isOfflineMode) {
        return _authenticateAdminOffline(email, password);
      }

      // Utiliser une requête où pour plus d'efficacité
      final adminQuery = await _firestore
          .collection('ADMINISTRATEURS')
          .where('MAIL', isEqualTo: email)
          .where('PASSWORD', isEqualTo: password)
          .limit(1)
          .get();

      // Si des résultats sont trouvés
      if (adminQuery.docs.isNotEmpty) {
        var doc = adminQuery.docs.first;
        return AuthResult(
          success: true,
          message: 'Authentification réussie',
          userData: AdminData.fromFirestore(doc),
        );
      }

      // Sinon, vérifier toute la collection (méthode alternative)
      final adminSnapshot = await _firestore
          .collection('ADMINISTRATEURS')
          .get();

      for (var doc in adminSnapshot.docs) {
        if (doc['MAIL'] == email && doc['PASSWORD'] == password) {
          return AuthResult(
            success: true,
            message: 'Authentification réussie',
            userData: AdminData.fromFirestore(doc),
          );
        }
      }

      return AuthResult(
        success: false,
        message: 'Informations administrateur invalides',
      );
    } catch (e) {
      print('Erreur d\'authentification admin: $e');
      
      // En cas d'erreur, essayer le mode hors ligne
      return _authenticateAdminOffline(email, password);
    }
  }

  // Authentification du surveillant
  Future<AuthResult> authenticateSupervisor(String email, String password) async {
    try {
      // Vérifier si nous sommes en mode hors ligne
      if (FirebaseConfig.isOfflineMode) {
        return _authenticateSupervisorOffline(email, password);
      }
      
      // Utiliser une requête où pour plus d'efficacité
      final supervisorQuery = await _firestore
          .collection('SURVEILLANTS')
          .where('MAIL', isEqualTo: email)
          .where('PASSWORD', isEqualTo: SupervisorModel.hashPassword(password))
          .limit(1)
          .get();

      // Si des résultats sont trouvés
      if (supervisorQuery.docs.isNotEmpty) {
        var doc = supervisorQuery.docs.first;
        return AuthResult(
          success: true,
          message: 'Authentification réussie',
          userData: SupervisorData.fromFirestore(doc),
        );
      }

      // Sinon, vérifier toute la collection (méthode alternative)
      final surveillantsSnapshot = await _firestore
          .collection('SURVEILLANTS')
          .get();

      for (var doc in surveillantsSnapshot.docs) {
        if (doc['MAIL'] == email && doc['PASSWORD'] == SupervisorModel.hashPassword(password)) {
          return AuthResult(
            success: true,
            message: 'Authentification réussie',
            userData: SupervisorData.fromFirestore(doc),
          );
        }
      }

      return AuthResult(
        success: false,
        message: 'Informations de surveillant invalides',
      );
    } catch (e) {
      print('Erreur d\'authentification surveillant: $e');
      
      // En cas d'erreur, essayer le mode hors ligne
      return _authenticateSupervisorOffline(email, password);
    }
  }

  // Authentifier un utilisateur (administrateur ou surveillant)
  Future<AuthResult> authenticateUser(String email, String password, String role) async {
    try {
      // Tester la connexion d'abord
      bool isConnected = await FirebaseConfig.testFirestoreConnection();
      
      if (!isConnected) {
        // Mode hors ligne
        return _authenticateUserOffline(email, password, role);
      }
      
      // Mode en ligne
      if (role == 'administrateur') {
        return await authenticateAdmin(email, password);
      } else {
        return await authenticateSupervisor(email, password);
      }
    } catch (e) {
      print('Erreur d\'authentification: $e');
      
      // Système de secours en cas d'erreur
      if (e.toString().contains('Unable to resolve host') || 
          e.toString().contains('network') ||
          e.toString().contains('connection') ||
          e.toString().contains('timed out')) {
        return _authenticateUserOffline(email, password, role);
      } else {
        return AuthResult(
          success: false,
          message: 'Erreur de connexion: ${e.toString()}',
        );
      }
    }
  }

  // Mode hors ligne - Authentification admin
  Future<AuthResult> _authenticateAdminOffline(String email, String password) async {
    // Simuler un délai réseau
    await Future.delayed(const Duration(milliseconds: 800));
    
    // Identifiants de test pour le mode hors ligne
    const String testEmail = "admin@zauthentik.cm";
    const String testPassword = "admin1234";
    
    if (email == testEmail && password == testPassword) {
      return AuthResult(
        success: true,
        message: 'Authentification réussie (Mode hors ligne)',
        userData: AdminData(
          docId: 'OFFLINE_ADMIN_001',
          id: 'OFFLINE_ADMIN_001',
          name: 'Administrateur Test',
          email: testEmail,
          password: testPassword,
          phone: '123456789',
        ),
        isOfflineMode: true,
      );
    }
    
    return AuthResult(
      success: false,
      message: 'Informations administrateur invalides (Mode hors ligne)',
      isOfflineMode: true,
    );
  }

  // Mode hors ligne - Authentification surveillant
  Future<AuthResult> _authenticateSupervisorOffline(String email, String password) async {
    // Simuler un délai réseau
    await Future.delayed(const Duration(milliseconds: 800));
    
    // Identifiants de test pour le mode hors ligne
    const String testEmail = "surv@zauthentik.cm";
    const String testPassword = "surv1234";
    
    if (email == testEmail && password == testPassword) {
      return AuthResult(
        success: true,
        message: 'Authentification réussie (Mode hors ligne)',
        userData: SupervisorData(
          id: 'OFFLINE_SURV_001',
          name: 'Surveillant Test',
          email: testEmail,
          phone: '987654321',
        ),
        isOfflineMode: true,
      );
    }
    
    return AuthResult(
      success: false,
      message: 'Informations de surveillant invalides (Mode hors ligne)',
      isOfflineMode: true,
    );
  }

  // Mode hors ligne - Authentification globale
  Future<AuthResult> _authenticateUserOffline(String email, String password, String role) async {
    if (role == 'administrateur') {
      return _authenticateAdminOffline(email, password);
    } else {
      return _authenticateSupervisorOffline(email, password);
    }
  }

  /// Obtient l'utilisateur actuel.
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  /// Met à jour les informations du profil administrateur dans Firestore
  Future<void> updateAdminProfile({
    required String id,
    required String name,
    required String email,
    required String phone,
  }) async {
    await _firestore.collection('ADMINISTRATEURS').doc(id).update({
      'NOM': name,
      'MAIL': email,
      'TEL': phone,
    });
  }

  /// Met à jour le mot de passe de l'administrateur dans Firestore
  Future<void> updateAdminPassword({
    required String id,
    required String newPassword,
  }) async {
    await _firestore.collection('ADMINISTRATEURS').doc(id).update({
      'PASSWORD': newPassword,
    });
  }
}
