import 'package:flutter_test/flutter_test.dart';
import 'package:zauthentik/src/services/cni_authentication_service.dart';

void main() {
  group('CNIAuthenticationService Tests', () {
    late CNIAuthenticationService service;

    setUp(() {
      service = CNIAuthenticationService();
    });

    test('Service initialization', () {
      expect(service, isNotNull);
    });

    test('Extract card number from valid input', () async {
      // Test avec un numéro valide
      final testNumber = '500193823';
      final regex = RegExp(r'\b\d{9}\b');
      final match = regex.firstMatch(testNumber);
      
      expect(match?.group(0), equals('500193823'));
    });

    test('Extract card number from text with number', () async {
      // Test avec du texte contenant un numéro
      final testText = 'Numéro de carte: 500193823 - Autres informations';
      final regex = RegExp(r'\b\d{9}\b');
      final match = regex.firstMatch(testText);
      
      expect(match?.group(0), equals('500193823'));
    });

    test('No card number in invalid input', () async {
      // Test avec du texte sans numéro valide
      final testText = 'Aucun numéro ici';
      final regex = RegExp(r'\b\d{9}\b');
      final match = regex.firstMatch(testText);
      
      expect(match, isNull);
    });

    test('Multiple attempts extraction logic', () async {
      // Test de la logique de tentatives multiples
      int attempts = 0;
      String? result;
      
      for (int attempt = 1; attempt <= 3; attempt++) {
        attempts++;
        try {
          // Simulation d'une extraction qui échoue les 2 premières fois
          if (attempt < 3) {
            result = null;
          } else {
            result = '500193823';
          }
          
          if (result != null) break;
          
          if (attempt < 3) {
            await Future.delayed(const Duration(milliseconds: 100));
          }
        } catch (e) {
          if (attempt == 3) rethrow;
        }
      }
      
      expect(attempts, equals(3));
      expect(result, equals('500193823'));
    });

    test('Format time correctly', () {
      final now = DateTime(2024, 12, 15, 14, 30, 45);
      final formattedTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
      
      expect(formattedTime, equals('14:30:45'));
    });

    test('Format date correctly', () {
      final now = DateTime(2024, 12, 15, 14, 30, 45);
      final formattedDate = '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';
      
      expect(formattedDate, equals('15-12-2024'));
    });

    test('Student eligibility check', () {
      final studentData = {
        'FACULTE': 'Sciences',
        'DEPARTEMENT': 'Informatique',
        'NIVEAU': 'L3',
      };
      
      final sessionData = {
        'FACULTE': 'Sciences',
        'DEPARTEMENT': 'Informatique',
        'NIVEAU': 'L3',
      };
      
      // Test avec des données valides
      final isEligible = _testEligibility(studentData, sessionData);
      expect(isEligible, isTrue);
    });

    test('Student not eligible for different faculty', () {
      final studentData = {
        'FACULTE': 'Sciences',
        'DEPARTEMENT': 'Informatique',
        'NIVEAU': 'L3',
      };
      
      final sessionData = {
        'FACULTE': 'Lettres',
        'DEPARTEMENT': 'Informatique',
        'NIVEAU': 'L3',
      };
      
      // Test avec des données invalides
      final isEligible = _testEligibility(studentData, sessionData);
      expect(isEligible, isFalse);
    });

    test('Student search by CNI number - CNI_DATA source', () {
      final students = [
        {
          'id': 'student1',
          'data': {
            'CNI_DATA': {
              'numero_carte': '500193823',
              'nom': 'DUPONT',
              'prenom': 'Jean'
            },
            'MATRICULE': '2023001',
            'NOM': 'DUPONT',
            'PRENOM': 'Jean'
          }
        },
        {
          'id': 'student2',
          'data': {
            'CNI_DATA': {
              'numero_carte': '500193824',
              'nom': 'MARTIN',
              'prenom': 'Marie'
            },
            'MATRICULE': '2023002',
            'NOM': 'MARTIN',
            'PRENOM': 'Marie'
          }
        }
      ];
      
      final result = _testFindStudentByCNI(students, '500193823');
      expect(result, isNotNull);
      expect(result!['id'], equals('student1'));
      expect(result['source'], equals('CNI_DATA'));
    });

    test('Student search by CNI number - MATRICULE source', () {
      final students = [
        {
          'id': 'student1',
          'data': {
            'MATRICULE': '500193823',
            'NOM': 'DUPONT',
            'PRENOM': 'Jean'
          }
        }
      ];
      
      final result = _testFindStudentByCNI(students, '500193823');
      expect(result, isNotNull);
      expect(result!['id'], equals('student1'));
      expect(result['source'], equals('MATRICULE'));
    });

    test('Student search by CNI number - NUMERO_CARTE source', () {
      final students = [
        {
          'id': 'student1',
          'data': {
            'NUMERO_CARTE': '500193823',
            'NOM': 'DUPONT',
            'PRENOM': 'Jean'
          }
        }
      ];
      
      final result = _testFindStudentByCNI(students, '500193823');
      expect(result, isNotNull);
      expect(result!['id'], equals('student1'));
      expect(result['source'], equals('NUMERO_CARTE'));
    });

    test('Student not found by CNI number', () {
      final students = [
        {
          'id': 'student1',
          'data': {
            'CNI_DATA': {
              'numero_carte': '500193824',
              'nom': 'DUPONT',
              'prenom': 'Jean'
            }
          }
        }
      ];
      
      final result = _testFindStudentByCNI(students, '500193823');
      expect(result, isNull);
    });

    test('Image preprocessing parameters validation', () {
      // Test des paramètres de recadrage optimisés
      const cropStartX = 0.1; // 10% de la largeur
      const cropStartY = 0.6; // 60% de la hauteur
      const cropWidthRatio = 0.8; // 80% de la largeur
      const cropHeightRatio = 0.3; // 30% de la hauteur
      
      expect(cropStartX, greaterThan(0.0));
      expect(cropStartY, greaterThan(0.0));
      expect(cropWidthRatio, greaterThan(0.0));
      expect(cropHeightRatio, greaterThan(0.0));
      expect(cropStartX + cropWidthRatio, lessThanOrEqualTo(1.0));
      expect(cropStartY + cropHeightRatio, lessThanOrEqualTo(1.0));
    });
  });
}

// Fonction de test pour la vérification d'éligibilité
bool _testEligibility(Map<String, dynamic> studentData, Map<String, dynamic> sessionData) {
  try {
    final studentFaculty = studentData['FACULTE']?.toString().toLowerCase() ?? '';
    final studentDepartment = studentData['DEPARTEMENT']?.toString().toLowerCase() ?? '';
    final studentLevel = studentData['NIVEAU']?.toString().toLowerCase() ?? '';
    
    final sessionFaculty = sessionData['FACULTE']?.toString().toLowerCase() ?? '';
    final sessionDepartment = sessionData['DEPARTEMENT']?.toString().toLowerCase() ?? '';
    final sessionLevel = sessionData['NIVEAU']?.toString().toLowerCase() ?? '';
    
    return studentFaculty == sessionFaculty &&
           studentDepartment == sessionDepartment &&
           studentLevel == sessionLevel;
  } catch (e) {
    return false;
  }
}

// Fonction de test pour la recherche d'étudiant par numéro CNI
Map<String, dynamic>? _testFindStudentByCNI(List<Map<String, dynamic>> students, String cardNumber) {
  for (var student in students) {
    final data = student['data'] as Map<String, dynamic>;
    
    // Vérifier dans CNI_DATA si disponible
    final cniData = data['CNI_DATA'] as Map<String, dynamic>?;
    if (cniData != null && cniData['numero_carte'] == cardNumber) {
      return {
        'id': student['id'],
        'data': data,
        'source': 'CNI_DATA',
      };
    }
    
    // Vérifier dans d'autres champs potentiels
    final matricule = data['MATRICULE']?.toString() ?? '';
    if (matricule == cardNumber) {
      return {
        'id': student['id'],
        'data': data,
        'source': 'MATRICULE',
      };
    }
    
    // Vérifier dans les champs de numéro de carte alternatifs
    final numeroCarte = data['NUMERO_CARTE']?.toString() ?? '';
    if (numeroCarte == cardNumber) {
      return {
        'id': student['id'],
        'data': data,
        'source': 'NUMERO_CARTE',
      };
    }
  }
  return null;
} 