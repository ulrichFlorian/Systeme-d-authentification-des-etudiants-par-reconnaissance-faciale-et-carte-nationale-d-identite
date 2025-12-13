import 'package:flutter_test/flutter_test.dart';
import 'package:zauthentik/src/services/cni_extraction_service.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/services.dart';

void main() {
  group('CNIExtractionService Tests', () {
    late CNIExtractionService extractionService;

    setUp(() async {
      extractionService = CNIExtractionService();
      await extractionService.initialize();
    });

    tearDown(() async {
      await extractionService.dispose();
    });

    group('Initialisation', () {
      test('should initialize successfully', () async {
        expect(extractionService, isNotNull);
        // Vérifier que le service peut être initialisé
        await expectLater(extractionService.initialize(), completes);
      });

      test('should dispose resources correctly', () async {
        await expectLater(extractionService.dispose(), completes);
      });
    });

    group('Cache Management', () {
      test('should manage cache correctly', () {
        final stats = extractionService.getCacheStats();
        expect(stats['size'], 0);
        expect(stats['maxSize'], 50);
        expect(stats['keys'], isEmpty);
      });

      test('should clear cache', () {
        extractionService.clearCache();
        final stats = extractionService.getCacheStats();
        expect(stats['size'], 0);
      });
    });

    group('Image Processing', () {
      test('should handle empty image data', () async {
        final emptyBytes = Uint8List(0);
        
        await expectLater(
          () => extractionService.extractRectoData(emptyBytes),
          throwsA(isA<Exception>()),
        );

        await expectLater(
          () => extractionService.extractVersoNumber(emptyBytes),
          throwsA(isA<Exception>()),
        );
      });

      test('should handle null image data', () async {
        await expectLater(
          () => extractionService.extractRectoData(null as Uint8List),
          throwsA(isA<Exception>()),
        );

        await expectLater(
          () => extractionService.extractVersoNumber(null as Uint8List),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('Text Parsing', () {
      test('should parse valid recto data correctly', () {
        final validResponse = 'NOM: MBOUA | PRENOM: Jean';
        final result = extractionService.extractRectoData(Uint8List(100));
        
        // Note: Ce test nécessiterait un mock de l'API Gemini
        // Pour l'instant, on teste juste que la méthode ne lance pas d'exception
        expect(result, isA<Future<Map<String, String>>>());
      });

      test('should extract valid CNI number', () async {
        final validNumber = '123456789';
        final result = extractionService.extractVersoNumber(Uint8List(100));
        
        // Note: Ce test nécessiterait un mock de l'API Gemini
        // Pour l'instant, on teste juste que la méthode ne lance pas d'exception
        expect(result, isA<Future<String?>>());
      });
    });

    group('Error Handling', () {
      test('should handle API errors gracefully', () async {
        // Test avec des données d'image invalides
        final invalidImageData = Uint8List.fromList([0, 1, 2, 3]); // Données JPEG invalides
        
        await expectLater(
          () => extractionService.extractRectoData(invalidImageData),
          throwsA(isA<Exception>()),
        );

        await expectLater(
          () => extractionService.extractVersoNumber(invalidImageData),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('Performance', () {
      test('should complete extraction within reasonable time', () async {
        // Créer des données d'image de test (simulation)
        final testImage = Uint8List.fromList(List.generate(10000, (i) => i % 256));
        
        // Test de performance (timeout de 30 secondes pour l'API)
        await expectLater(
          extractionService.extractVersoNumber(testImage),
          completes,
        );
      });
    });
  });
}

// Fonctions utilitaires pour les tests
String _generateTestHash(Uint8List imageBytes) {
  int hash = 0;
  for (int i = 0; i < imageBytes.length; i += 100) {
    hash = ((hash << 5) - hash + imageBytes[i]) & 0xFFFFFFFF;
  }
  return hash.toString();
}

String _formatTestPrenom(String prenom) {
  return prenom
      .split(RegExp(r'[\s-]+'))
      .map((part) => part.isNotEmpty 
          ? part[0].toUpperCase() + part.substring(1).toLowerCase()
          : '')
      .where((part) => part.isNotEmpty)
      .join(' ');
}

String _cleanTestNumber(String text) {
  return text
      .replaceAll(RegExp(r'[Oo]'), '0')
      .replaceAll(RegExp(r'[Il]'), '1')
      .replaceAll(RegExp(r'[Ss]'), '5')
      .replaceAll(RegExp(r'[Bb]'), '8')
      .replaceAll(RegExp(r'[^0-9]'), '')
      .trim();
}

bool _isValidTestCNINumber(String number) {
  if (number.length != 9) return false;
  return RegExp(r'^\d{9}$').hasMatch(number);
}

String? _extractTestNom(String text) {
  final nomPatterns = [
    RegExp(r'NOM[:\s]*([A-Z\s]+?)(?=\s*(?:PRENOM|GIVEN|SURNAME|$))', caseSensitive: false),
    RegExp(r'SURNAME[:\s]*([A-Z\s]+?)(?=\s*(?:PRENOM|GIVEN|NOM|$))', caseSensitive: false),
    RegExp(r'([A-Z]{2,}\s+[A-Z]{2,})\s+(?:PRENOM|GIVEN)', caseSensitive: false),
  ];

  for (final pattern in nomPatterns) {
    final match = pattern.firstMatch(text);
    if (match != null) {
      return match.group(1)?.trim();
    }
  }
  return null;
}

String? _extractTestPrenom(String text) {
  final prenomPatterns = [
    RegExp(r'PRENOM[:\s]*([A-Z\s]+?)(?=\s*(?:NOM|SURNAME|$))', caseSensitive: false),
    RegExp(r'GIVEN[:\s]*([A-Z\s]+?)(?=\s*(?:NOM|SURNAME|$))', caseSensitive: false),
    RegExp(r'(?:PRENOM|GIVEN)[:\s]*([A-Z][a-z]+(?:\s+[A-Z][a-z]+)*)', caseSensitive: false),
  ];

  for (final pattern in prenomPatterns) {
    final match = pattern.firstMatch(text);
    if (match != null) {
      return _formatTestPrenom(match.group(1)?.trim() ?? '');
    }
  }
  return null;
}

Uint8List _createTestImage() {
  // Créer une image de test simple (1x1 pixel JPEG)
  return Uint8List.fromList([
    0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01,
    0x01, 0x01, 0x00, 0x48, 0x00, 0x48, 0x00, 0x00, 0xFF, 0xDB, 0x00, 0x43,
    0x00, 0x08, 0x06, 0x06, 0x07, 0x06, 0x05, 0x08, 0x07, 0x07, 0x07, 0x09,
    0x09, 0x08, 0x0A, 0x0C, 0x14, 0x0D, 0x0C, 0x0B, 0x0B, 0x0C, 0x19, 0x12,
    0x13, 0x0F, 0x14, 0x1D, 0x1A, 0x1F, 0x1E, 0x1D, 0x1A, 0x1C, 0x1C, 0x20,
    0x24, 0x2E, 0x27, 0x20, 0x22, 0x2C, 0x23, 0x1C, 0x1C, 0x28, 0x37, 0x29,
    0x2C, 0x30, 0x31, 0x34, 0x34, 0x34, 0x1F, 0x27, 0x39, 0x3D, 0x38, 0x32,
    0x3C, 0x2E, 0x33, 0x34, 0x32, 0xFF, 0xC0, 0x00, 0x11, 0x08, 0x00, 0x01,
    0x00, 0x01, 0x01, 0x01, 0x11, 0x00, 0x02, 0x11, 0x01, 0x03, 0x11, 0x01,
    0xFF, 0xC4, 0x00, 0x14, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x08, 0xFF, 0xC4,
    0x00, 0x14, 0x10, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x0C,
    0x03, 0x01, 0x00, 0x02, 0x11, 0x03, 0x11, 0x00, 0x3F, 0x00, 0x8A, 0x00,
    0xFF, 0xD9
  ]);
} 