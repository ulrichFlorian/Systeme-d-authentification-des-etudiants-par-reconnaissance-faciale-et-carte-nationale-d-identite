import 'dart:math' as math;
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image/image.dart' as img;
import 'package:zauthentik/src/utils/app_constants.dart';
import 'package:zauthentik/src/services/cni_extraction_service.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'dart:io';

/// Service ultra-optimisé pour l'authentification CNI (< 5 secondes)
class CNIAuthenticationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final CollectionReference _studentsCollection = _firestore.collection(AppConstants.studentsCollection);
  static final CollectionReference _sessionsCollection = _firestore.collection(AppConstants.sessionsCollection);
  static final CollectionReference _attendanceCollection = _firestore.collection(AppConstants.attendanceCollection);
  
  
  // Cache pour optimisation
  static Map<String, dynamic>? _cachedActiveSession;
  static DateTime? _lastSessionCheck;
  static const Duration _sessionCacheDuration = Duration(minutes: 5);
  
  /// Vérifie session avec cache intelligent
  Future<bool> isSessionActive() async {
    try {
      // Utiliser cache si récent
      if (_cachedActiveSession != null && 
          _lastSessionCheck != null &&
          DateTime.now().difference(_lastSessionCheck!) < _sessionCacheDuration) {
        return true;
      }
      
      final activeSessions = await _sessionsCollection
          .where('STATUT', isEqualTo: AppConstants.sessionStatusActive)
          .limit(1)
          .get();
      
      final isActive = activeSessions.docs.isNotEmpty;
      
      if (isActive) {
        _cachedActiveSession = activeSessions.docs.first.data() as Map<String, dynamic>;
        _cachedActiveSession!['docId'] = activeSessions.docs.first.id;
        _lastSessionCheck = DateTime.now();
      } else {
        _cachedActiveSession = null;
        _lastSessionCheck = null;
      }
      
      return isActive;
    } catch (e) {
      print('Erreur vérification session: $e');
      return false;
    }
  }
  
  /// Récupère session active avec cache
  Future<Map<String, dynamic>?> getActiveSession() async {
    if (await isSessionActive()) {
      return _cachedActiveSession;
    }
    return null;
  }
  
  /// Prétraitement image ultra-optimisé pour verso CNI
  Future<Uint8List> preprocessVersoImageOptimized(Uint8List imageBytes) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Image invalide');

      // Amélioration de contraste ciblée pour texte
      img.Image enhanced = img.adjustColor(image, 
        contrast: 1.4,      // Contraste élevé pour chiffres
        brightness: 1.15,   // Légère surexposition
        saturation: 0.7,    // Désaturation pour clarté
      );

      // Filtre de netteté agressif pour les chiffres
      enhanced = img.convolution(enhanced, filter: [
        0, -1, 0,
        -1, 6, -1,    // Centre plus fort
        0, -1, 0
      ]);

      // Zone ultra-précise pour numéro 9 chiffres (analyse des exemples)
      final cropRect = math.Rectangle(
        enhanced.width * 0.65,   // Plus vers la droite
        enhanced.height * 0.75,  // Plus vers le bas
        enhanced.width * 0.30,   // Zone plus petite et précise
        enhanced.height * 0.20,  // Hauteur réduite
      );

      final cropped = img.copyCrop(
        enhanced,
        x: cropRect.left.toInt(),
        y: cropRect.top.toInt(),
        width: cropRect.width.toInt(),
        height: cropRect.height.toInt(),
      );

      // Redimensionnement optimal pour Gemini (plus petit = plus rapide)
      final resized = cropped.width > 600 
          ? img.copyResize(cropped, width: 600)
          : cropped;

      // Compression optimisée pour vitesse
      return Uint8List.fromList(img.encodeJpg(resized, quality: 80));
    } catch (e) {
      throw Exception('Erreur prétraitement: $e');
    }
  }
  
  /// Prétraitement image plus tolérant pour le fallback
  Future<Uint8List> preprocessVersoImageTolerant(Uint8List imageBytes) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Image invalide');
      // Contraste modéré, pas de binarisation
      img.Image enhanced = img.adjustColor(image, 
        contrast: 1.2,
        brightness: 1.1,
        saturation: 0.9,
      );
      // Zone de crop élargie (plus de tolérance)
      final cropRect = math.Rectangle(
        enhanced.width * 0.55,   // plus large à droite
        enhanced.height * 0.65,  // plus haut
        enhanced.width * 0.42,   // plus large
        enhanced.height * 0.32,  // plus haut
      );
      final cropped = img.copyCrop(
        enhanced,
        x: cropRect.left.toInt(),
        y: cropRect.top.toInt(),
        width: cropRect.width.toInt(),
        height: cropRect.height.toInt(),
      );
      final resized = cropped.width > 700 
          ? img.copyResize(cropped, width: 700)
          : cropped;
      return Uint8List.fromList(img.encodeJpg(resized, quality: 90));
    } catch (e) {
      throw Exception('Erreur prétraitement tolérant: $e');
    }
  }
  
  /// Extraction numéro ultra-rapide avec la même technique que l'enrôlement
  Future<String?> extractCardNumberAdvanced(Uint8List imageBytes) async {
    try {
      // Utilise le service d'extraction avancée (même que l'enrôlement)
      final cniExtractionService = CNIExtractionService();
      return await cniExtractionService.extractVersoNumber(imageBytes);
    } catch (e) {
      print('Erreur extraction avancée: $e');
      return null;
    }
  }
  
  /// Extraction OCR locale du numéro CNI (verso)
  Future<String?> extractCniNumberWithOcr(Uint8List imageBytes) async {
    try {
      // Prétraitement (crop, contraste)
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Image invalide');
      // Crop large sur la zone du numéro
      final cropRect = math.Rectangle(
        image.width * 0.55,
        image.height * 0.65,
        image.width * 0.42,
        image.height * 0.32,
      );
      final cropped = img.copyCrop(
        image,
        x: cropRect.left.toInt(),
        y: cropRect.top.toInt(),
        width: cropRect.width.toInt(),
        height: cropRect.height.toInt(),
      );
      final processed = img.adjustColor(cropped, contrast: 1.3, brightness: 1.1, saturation: 0.8);
      final jpg = Uint8List.fromList(img.encodeJpg(processed, quality: 90));
      // OCR
      final inputImage = InputImage.fromFilePath((await _saveTempImage(jpg)).path);
      final textRecognizer = GoogleMlKit.vision.textRecognizer();
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();
      final text = recognizedText.text;
      print('OCR brut: $text');
      final matches = RegExp(r'\d{9}').allMatches(text);
      if (matches.isNotEmpty) {
        return matches.first.group(0);
      }
      return null;
    } catch (e) {
      print('Erreur OCR CNI: $e');
      return null;
    }
  }

  Future<File> _saveTempImage(Uint8List bytes) async {
    final file = File('${Directory.systemTemp.path}/cni_ocr_temp.jpg');
    await file.writeAsBytes(bytes);
    return file;
  }
  
  /// Recherche étudiant optimisée avec index
  Future<Map<String, dynamic>?> findStudentByCNINumberOptimized(String cardNumber) async {
    try {
      // Recherche prioritaire dans CNI_DATA (indexé)
      Query query = _studentsCollection.where('CNI_DATA.numero_carte', isEqualTo: cardNumber);
      var result = await query.limit(1).get();
      
      if (result.docs.isNotEmpty) {
        return {
          'id': result.docs.first.id,
          'data': result.docs.first.data() as Map<String, dynamic>,
          'source': 'CNI_DATA_INDEXED',
        };
      }
      
      // Recherche dans matricule si pas trouvé
      query = _studentsCollection.where(AppConstants.fieldMatricule, isEqualTo: cardNumber);
      result = await query.limit(1).get();
      
      if (result.docs.isNotEmpty) {
        return {
          'id': result.docs.first.id,
          'data': result.docs.first.data() as Map<String, dynamic>,
          'source': 'MATRICULE_INDEXED',
        };
      }
      
      // Recherche élargie si nécessaire (plus lente)
      return await _findStudentBruteForce(cardNumber);
      
    } catch (e) {
      print('Erreur recherche optimisée: $e');
      return null;
    }
  }
  
  /// Recherche élargie en dernier recours
  Future<Map<String, dynamic>?> _findStudentBruteForce(String cardNumber) async {
    try {
      final students = await _studentsCollection.limit(100).get(); // Limite pour performance
      
      for (var doc in students.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Vérifier tous les champs possibles
        final fields = [
          data['NUMERO_CARTE']?.toString(),
          data['NUMERO_CNI']?.toString(),
          data['CARD_NUMBER']?.toString(),
        ];
        
        for (final field in fields) {
          if (field == cardNumber) {
            return {
              'id': doc.id,
              'data': data,
              'source': 'BRUTE_FORCE',
            };
          }
        }
      }
      return null;
    } catch (e) {
      print('Erreur recherche élargie: $e');
      return null;
    }
  }
  
  /// Vérification présence avec cache
  Future<bool> isStudentAlreadyPresentOptimized(String sessionId, String matricule) async {
    try {
      final attendanceId = '${sessionId}_${matricule}';
      final doc = await _attendanceCollection.doc(attendanceId).get();
      return doc.exists;
    } catch (e) {
      print('Erreur vérification présence: $e');
      return false;
    }
  }
  
  /// Enregistrement présence optimisé
  Future<bool> markStudentPresentOptimized({
    required String sessionId,
    required String studentId,
    required String matricule,
    required String studentName,
    String? cardNumber,
  }) async {
    try {
      final attendanceId = '${sessionId}_${matricule}';
      
      // Vérification rapide d'existence
      final existingDoc = await _attendanceCollection.doc(attendanceId).get();
      if (existingDoc.exists) {
        return false; // Déjà présent
      }
      
      final timestamp = Timestamp.now();
      final now = DateTime.now();
      // Format harmonisé pour toutes les méthodes
      final attendanceData = {
        'sessionId': sessionId,
        'studentId': studentId,
        'matricule': matricule,
        'studentName': studentName,
        'timestamp': timestamp,
        'verificationMethod': 'cni_authentication',
        'exactTime': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}',
        'date': '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}',
        'confidence': 100.0,
        'source': 'CNI_AUTHENTICATION',
        'cardNumber': cardNumber ?? '',
        'processingTime': 'fast',
      };
      
      // Batch write pour performance
      final batch = _firestore.batch();
      
      // Enregistrer présence
      batch.set(_attendanceCollection.doc(attendanceId), attendanceData);
      
      // Mettre à jour étudiant
      batch.update(_studentsCollection.doc(studentId), {
        AppConstants.fieldDernierePresence: timestamp,
      });
      
      await batch.commit();
      return true;
      
    } catch (e) {
      print('Erreur enregistrement optimisé: $e');
      return false;
    }
  }
  
  /// Vérification éligibilité rapide
  bool isStudentEligibleForSessionFast(Map<String, dynamic> studentData, Map<String, dynamic> sessionData) {
    try {
      final studentFields = [
        studentData[AppConstants.fieldFaculte]?.toString().toLowerCase().trim(),
        studentData[AppConstants.fieldDepartement]?.toString().toLowerCase().trim(),
        studentData[AppConstants.fieldNiveau]?.toString().toLowerCase().trim(),
      ];
      
      final sessionFields = [
        sessionData[AppConstants.fieldFaculte]?.toString().toLowerCase().trim(),
        sessionData[AppConstants.fieldDepartement]?.toString().toLowerCase().trim(),
        sessionData[AppConstants.fieldNiveau]?.toString().toLowerCase().trim(),
      ];
      
      // Vérification rapide avec comparaison directe
      for (int i = 0; i < 3; i++) {
        if (studentFields[i] != sessionFields[i]) {
          return false;
        }
      }
      
      return true;
    } catch (e) {
      print('Erreur éligibilité: $e');
      return false;
    }
  }
  
  /// Authentification complète ultra-rapide SANS GEMINI
  Future<Map<String, dynamic>> authenticateWithCNI(Uint8List versoImage) async {
    final stopwatch = Stopwatch()..start();
    try {
      print('🚀 Démarrage authentification ultra-rapide...');
      if (!await isSessionActive()) {
        return {
          'success': false,
          'message': AppConstants.errorNoActiveSession,
          'error': 'NO_ACTIVE_SESSION',
          'processingTime': '${stopwatch.elapsedMilliseconds}ms',
        };
      }
      final activeSession = _cachedActiveSession;
      if (activeSession == null) {
        return {
          'success': false,
          'message': 'Cache session invalide',
          'error': 'SESSION_CACHE_ERROR',
          'processingTime': '${stopwatch.elapsedMilliseconds}ms',
        };
      }
      print('⚡ Session trouvée en ${stopwatch.elapsedMilliseconds}ms');
      // Extraction OCR locale
      final extractionStart = stopwatch.elapsedMilliseconds;
      String? cardNumber;
      try {
        cardNumber = await extractCniNumberWithOcr(versoImage);
      } catch (e) {
        print('Erreur extraction OCR: $e');
      }
      print('📸 Extraction en ${stopwatch.elapsedMilliseconds - extractionStart}ms');
      if (cardNumber == null) {
        return {
          'success': false,
          'message': AppConstants.errorCardNumberNotFound,
          'error': 'CARD_NUMBER_NOT_FOUND',
          'processingTime': '${stopwatch.elapsedMilliseconds}ms',
        };
      }
      // 4. Recherche étudiant optimisée - 0.5s
      final searchStart = stopwatch.elapsedMilliseconds;
      final student = await findStudentByCNINumberOptimized(cardNumber);
      print('🔍 Recherche en ${stopwatch.elapsedMilliseconds - searchStart}ms');
      
      if (student == null) {
        return {
          'success': false,
          'message': AppConstants.errorStudentNotFound,
          'error': 'STUDENT_NOT_FOUND',
          'cardNumber': cardNumber,
          'processingTime': '${stopwatch.elapsedMilliseconds}ms',
        };
      }
      
      // 5. Vérifications rapides - 0.1s
      final studentData = student['data'] as Map<String, dynamic>;
      final sessionId = activeSession['docId'] ?? '';
      
      // Éligibilité
      if (!isStudentEligibleForSessionFast(studentData, activeSession)) {
        return {
          'success': false,
          'message': AppConstants.errorStudentNotEligible,
          'error': 'STUDENT_NOT_ELIGIBLE',
          'studentName': '${studentData[AppConstants.fieldPrenom]} ${studentData[AppConstants.fieldNom]}',
          'cardNumber': cardNumber,
          'processingTime': '${stopwatch.elapsedMilliseconds}ms',
        };
      }
      
      // 6. Enregistrement présence optimisé - 0.5s
      final matricule = studentData[AppConstants.fieldMatricule] ?? '';
      final studentName = '${studentData[AppConstants.fieldPrenom]} ${studentData[AppConstants.fieldNom]}';
      
      final marked = await markStudentPresentOptimized(
        sessionId: sessionId,
        studentId: student['id'],
        matricule: matricule,
        studentName: studentName,
        cardNumber: cardNumber,
      );
      
      if (!marked) {
        return {
          'success': false,
          'message': AppConstants.errorAlreadyPresent,
          'error': 'ALREADY_PRESENT',
          'studentName': studentName,
          'cardNumber': cardNumber,
          'processingTime': '${stopwatch.elapsedMilliseconds}ms',
        };
      }
      
      // 7. Succès
      final totalTime = stopwatch.elapsedMilliseconds;
      print('✅ Authentification terminée en ${totalTime}ms');
      
      return {
        'success': true,
        'message': AppConstants.successPresenceRecorded,
        'studentName': studentName,
        'matricule': matricule,
        'cardNumber': cardNumber,
        'sessionId': sessionId,
        'timestamp': DateTime.now(),
        'source': student['source'],
        'processingTime': '${totalTime}ms',
        'performance': totalTime < 3000 ? 'excellent' : totalTime < 5000 ? 'good' : 'acceptable',
      };
      
    } catch (e) {
      print('❌ Erreur authentification: $e');
      return {
        'success': false,
        'message': '${AppConstants.errorAuthenticationFailed}: $e',
        'error': 'AUTHENTICATION_ERROR',
        'processingTime': '${stopwatch.elapsedMilliseconds}ms',
      };
    } finally {
      stopwatch.stop();
    }
  }
  
  /// Nettoyage du cache
  static void clearCache() {
    _cachedActiveSession = null;
    _lastSessionCheck = null;
  }
  
  /// Statistiques de performance
  Map<String, dynamic> getPerformanceStats() {
    return {
      'hasCachedSession': _cachedActiveSession != null,
      'lastSessionCheck': _lastSessionCheck?.toIso8601String(),
      'cacheAge': _lastSessionCheck != null 
          ? DateTime.now().difference(_lastSessionCheck!).inSeconds
          : null,
    };
  }
}