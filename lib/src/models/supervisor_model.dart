// lib/src/models/supervisor_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';

class SupervisorModel {
  final String id;
  final String supervisorId; // ID_S
  final String name;
  final String email;
  final String phone;
  final String password;
  final Timestamp creationDate;
  final Timestamp? modificationDate;
  final Timestamp? lastLogin;

  SupervisorModel({
    required this.id,
    required this.supervisorId,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.creationDate,
    this.modificationDate,
    this.lastLogin,
  });

  // Create a SupervisorModel from a DocumentSnapshot
  factory SupervisorModel.fromSnapshot(DocumentSnapshot snapshot) {
    final data = snapshot.data() as Map<String, dynamic>;
    return SupervisorModel.fromFirestore(snapshot.id, data);
  }

  // Create a SupervisorModel from Firestore data
  factory SupervisorModel.fromFirestore(String documentId, Map<String, dynamic> data) {
    print('Document ID for Supervisor: $documentId'); // Log pour déboguer
    return SupervisorModel(
      id: documentId,
      supervisorId: data['ID_S'] ?? '',
      name: data['NOM'] ?? '',
      email: data['MAIL'] ?? '',
      phone: data['TEL'] ?? '',
      password: data['PASSWORD'] ?? '',
      creationDate: data['DATE_CREATION'] ?? Timestamp.now(),
      modificationDate: data['DATE_MODIFICATION'],
      lastLogin: data['DERNIERE_CONNEXION'],
    );
  }

  // Convert SupervisorModel to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'ID_S': supervisorId,
      'NOM': name,
      'MAIL': email,
      'TEL': phone,
      'PASSWORD': password,
      'DATE_CREATION': creationDate,
      'DATE_MODIFICATION': modificationDate ?? Timestamp.now(),
      'DERNIERE_CONNEXION': lastLogin,
    };
  }

  // Create a copy of this SupervisorModel with some fields modified
  SupervisorModel copyWith({
    String? id,
    String? supervisorId,
    String? name,
    String? email,
    String? phone,
    String? password,
    Timestamp? creationDate,
    Timestamp? modificationDate,
    Timestamp? lastLogin,
  }) {
    return SupervisorModel(
      id: id ?? this.id,
      supervisorId: supervisorId ?? this.supervisorId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      creationDate: creationDate ?? this.creationDate,
      modificationDate: modificationDate ?? this.modificationDate,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }

  // Generate a supervisor ID
  static String generateSupervisorId(String name) {
    // Generate a unique ID based on the name and current timestamp
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final nameInitials = name.split(' ')
          .map((part) => part.isNotEmpty ? part[0].toUpperCase() : '')
          .join('');
      final random = (1000 + DateTime.now().millisecondsSinceEpoch % 9000).toString();
      
      return 'SUP_${nameInitials.isEmpty ? 'X' : nameInitials}$random';
    } catch (e) {
      // Fallback in case of error
      return 'SUP_${DateTime.now().millisecondsSinceEpoch}';
    }
  }
  
  // Update password
  SupervisorModel updatePassword(String newPassword) {
    return copyWith(
      password: newPassword,
      modificationDate: Timestamp.now(),
    );
  }
  
  // Update login time
  SupervisorModel updateLastLogin() {
    return copyWith(
      lastLogin: Timestamp.now(),
    );
  }

  // Méthode utilitaire pour hasher un mot de passe (SHA-256)
  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}