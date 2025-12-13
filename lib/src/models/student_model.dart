// lib/src/models/student_model.dart
import 'dart:convert'; // pour jsonEncode / jsonDecode
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:zauthentik/src/utils/app_config.dart';

/// Modèle représentant un étudiant avec ses informations personnelles, académiques et biométriques.
class StudentModel {
  final String id;
  final String matricule;
  final String nom;
  final String prenom;
  final String sexe;
  final String faculte;
  final String departement;
  final String filiere;
  final String niveau;
  final String email;
  final String telephone;
  final String? photoUrl;
  final Map<String, dynamic>? facialData;
  final Map<String, dynamic>? cniData;
  final Timestamp? dernierePresence;
  final Timestamp creationDate;
  final Timestamp? modificationDate;

  StudentModel({
    required this.id,
    required this.matricule,
    required this.nom,
    required this.prenom,
    required this.sexe,
    required this.faculte,
    required this.departement,
    required this.filiere,
    required this.niveau,
    required this.email,
    required this.telephone,
    this.photoUrl,
    this.facialData,
    this.cniData,
    this.dernierePresence,
    required this.creationDate,
    this.modificationDate,
  });

  /// Crée un [StudentModel] à partir d'un [DocumentSnapshot].
  factory StudentModel.fromSnapshot(DocumentSnapshot snapshot) {
    if (!snapshot.exists || snapshot.data() == null) {
      throw Exception('Document inexistant ou données nulles');
    }
    final data = snapshot.data() as Map<String, dynamic>;
    return StudentModel.fromFirestore(snapshot.id, data);
  }

  /// Crée un [StudentModel] à partir des données Firestore.
  factory StudentModel.fromFirestore(String documentId, Map<String, dynamic> data) {
    // On récupère facialData et on y ajoute date_verification_cni si présent au niveau racine
    Map<String, dynamic>? facialData = data['FACIAL_DATA'] as Map<String, dynamic>?;
    if (data.containsKey('DATE_VERIFICATION_CNI')) {
      facialData = Map<String, dynamic>.from(facialData ?? {});
      facialData['DATE_VERIFICATION_CNI'] = data['DATE_VERIFICATION_CNI'];
    }
    return StudentModel(
      id: documentId,
      matricule: data['MATRICULE'] as String? ?? '',
      nom: data['NOM'] as String? ?? '',
      prenom: data['PRENOM'] as String? ?? '',
      sexe: data['SEXE'] as String? ?? '',
      faculte: data['FACULTE'] as String? ?? '',
      departement: data['DEPARTEMENT'] as String? ?? '',
      filiere: data['FILIERE'] as String? ?? '',
      niveau: data['NIVEAU'] as String? ?? '',
      email: data['EMAIL'] as String? ?? '',
      telephone: data['TELEPHONE'] as String? ?? '',
      photoUrl: data['PHOTO_URL'] as String?,
      facialData: facialData,
      cniData: data['CNI_DATA'] as Map<String, dynamic>?,
      dernierePresence: data['DERNIERE_PRESENCE'] as Timestamp?,
      creationDate: (data['DATE_CREATION'] as Timestamp?) ?? Timestamp.now(),
      modificationDate: data['DATE_MODIFICATION'] as Timestamp?,
    );
  }

  /// Convertit le [StudentModel] en un [Map] pour Firestore.
  Map<String, dynamic> toMap() {
    final map = {
      'MATRICULE': matricule,
      'NOM': nom,
      'PRENOM': prenom,
      'SEXE': sexe,
      'FACULTE': faculte,
      'DEPARTEMENT': departement,
      'FILIERE': filiere,
      'NIVEAU': niveau,
      'EMAIL': email,
      'TELEPHONE': telephone,
      'PHOTO_URL': photoUrl,
      'FACIAL_DATA': facialData,
      'CNI_DATA': cniData,
      'DERNIERE_PRESENCE': dernierePresence,
      'DATE_CREATION': creationDate,
      'DATE_MODIFICATION': modificationDate ?? Timestamp.now(),
    };
    return map;
  }

  /// Crée une copie du [StudentModel] avec certains champs modifiés.
  StudentModel copyWith({
    String? id,
    String? matricule,
    String? nom,
    String? prenom,
    String? sexe,
    String? faculte,
    String? departement,
    String? filiere,
    String? niveau,
    String? email,
    String? telephone,
    String? photoUrl,
    Map<String, dynamic>? facialData,
    Map<String, dynamic>? cniData,
    Timestamp? dernierePresence,
    Timestamp? creationDate,
    Timestamp? modificationDate,
  }) {
    return StudentModel(
      id: id ?? this.id,
      matricule: matricule ?? this.matricule,
      nom: nom ?? this.nom,
      prenom: prenom ?? this.prenom,
      sexe: sexe ?? this.sexe,
      faculte: faculte ?? this.faculte,
      departement: departement ?? this.departement,
      filiere: filiere ?? this.filiere,
      niveau: niveau ?? this.niveau,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      photoUrl: photoUrl ?? this.photoUrl,
      facialData: facialData ?? this.facialData,
      cniData: cniData ?? this.cniData,
      dernierePresence: dernierePresence ?? this.dernierePresence,
      creationDate: creationDate ?? this.creationDate,
      modificationDate: modificationDate ?? this.modificationDate,
    );
  }

  /// Valide les données de l'étudiant.
  bool isValid() {
    if (nom.isEmpty) {
      print('Validation étudiant: nom vide');
      return false;
    }
    if (prenom.isEmpty) {
      print('Validation étudiant: prénom vide');
      return false;
    }
    if (matricule.isEmpty) {
      print('Validation étudiant: matricule vide');
      return false;
    }
    if (faculte.isEmpty) {
      print('Validation étudiant: faculté vide');
      return false;
    }
    if (departement.isEmpty) {
      print('Validation étudiant: département vide');
      return false;
    }
    if (filiere.isEmpty) {
      print('Validation étudiant: filière vide');
      return false;
    }
    if (niveau.isEmpty) {
      print('Validation étudiant: niveau vide');
      return false;
    }
    if (sexe.isEmpty) {
      print('Validation étudiant: sexe vide');
      return false;
    }

    // Validation de l'email (optionnel)
    if (email.isNotEmpty) {
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      if (!emailRegex.hasMatch(email)) {
        print('Validation étudiant: email invalide ($email)');
        return false;
      }
    }

    // Validation du téléphone (optionnel)
    if (telephone.isNotEmpty) {
      final phoneRegex = RegExp(r'^\+?[0-9]{8,15}$');
      if (!phoneRegex.hasMatch(telephone)) {
        print('Validation étudiant: téléphone invalide ($telephone)');
        return false;
      }
    }

    return true;
  }

  /// Génère un matricule unique pour l'étudiant.
  static String generateMatricule(String faculte, String niveau, String nom) {
    final year = DateTime.now().year.toString().substring(2);
    final faculteCode = AppConfig.facultyCodes[faculte] ?? 'XX';
    final niveauCode = AppConfig.levelCodes[niveau] ?? '0';
    final random = (1000 + DateTime.now().millisecondsSinceEpoch % 9000).toString();
    final nameInitial = nom.isNotEmpty ? nom[0].toUpperCase() : 'X';

    return '$year$faculteCode$niveauCode$nameInitial$random';
  }
}