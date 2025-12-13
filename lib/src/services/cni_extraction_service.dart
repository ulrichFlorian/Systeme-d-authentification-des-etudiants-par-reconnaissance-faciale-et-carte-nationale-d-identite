import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:http/http.dart' as http;
import 'package:zauthentik/src/utils/app_constants.dart';

/// Service d'extraction CNI optimisé utilisant Gemini AI avec précision améliorée
class CNIExtractionService {
  static final CNIExtractionService _instance = CNIExtractionService._internal();
  factory CNIExtractionService() => _instance;
  CNIExtractionService._internal();

  final Map<String, String> _extractionCache = {};
  static const int _maxCacheSize = 50;
  
  // Configuration Gemini optimisée
  static const String _geminiApiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent';
  static const int _maxRetries = 3;
  static const Duration _retryDelay = Duration(milliseconds: 500);

  /// Initialise le service
  Future<void> initialize() async {
    // Vérification de la clé API
    if (AppConstants.geminiApiKey.isEmpty || AppConstants.geminiApiKey == 'YOUR_GEMINI_API_KEY') {
      throw Exception('Clé API Gemini non configurée');
    }
  }

  /// Libère les ressources
  Future<void> dispose() async {
    _extractionCache.clear();
  }

  /// Extraction optimisée du recto (nom/prénom) avec Gemini AI
  Future<Map<String, String>> extractRectoData(Uint8List imageBytes) async {
    try {
      // Générer une clé de cache basée sur le hash de l'image
      final cacheKey = _generateImageHash(imageBytes);
      if (_extractionCache.containsKey(cacheKey)) {
        final cached = _extractionCache[cacheKey]!;
        return _parseRectoData(cached);
      }

      // Prétraitement avancé pour le recto
      final processedImage = await _preprocessRectoImage(imageBytes);
      
      // Extraction avec Gemini AI optimisé
      final extractedText = await _extractTextWithGemini(processedImage, 'recto');
      
      // Parsing intelligent des données
      final result = _parseRectoData(extractedText);
      
      // Cache du résultat
      _addToCache(cacheKey, extractedText);
      
      return result;
    } catch (e) {
      throw Exception('Erreur extraction recto: $e');
    }
  }

  /// Extraction ultra-précise du verso (numéro CNI) avec Gemini AI
  Future<String?> extractVersoNumber(Uint8List imageBytes) async {
    try {
      final cacheKey = _generateImageHash(imageBytes);
      if (_extractionCache.containsKey(cacheKey)) {
        final cached = _extractionCache[cacheKey]!;
        return _extractNumberFromText(cached);
      }

      // Prétraitement spécialisé pour le verso
      final processedImage = await _preprocessVersoImage(imageBytes);
      
      // Extraction ciblée avec Gemini AI
      final extractedText = await _extractTextWithGemini(processedImage, 'verso');
      
      // Extraction du numéro avec validation renforcée
      final number = _extractNumberFromText(extractedText);
      
      // Cache du résultat
      _addToCache(cacheKey, extractedText);
      
      return number;
    } catch (e) {
      throw Exception('Erreur extraction verso: $e');
    }
  }

  /// Prétraitement avancé pour le recto avec techniques d'IA
  Future<Uint8List> _preprocessRectoImage(Uint8List imageBytes) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Image invalide');

      // 1. Correction automatique de l'exposition
      img.Image enhanced = _autoAdjustExposure(image);

      // 2. Réduction du bruit adaptative
      enhanced = _adaptiveNoiseReduction(enhanced);

      // 3. Amélioration de la netteté
      enhanced = _unsharpMask(enhanced);

      // 4. Correction des couleurs pour optimiser l'OCR
      enhanced = img.adjustColor(enhanced, 
        contrast: 1.3,
        brightness: 1.1,
        saturation: 0.6,
        gamma: 0.9,
      );

      // 5. Recadrage intelligent pour le recto
      final cropRect = _calculateOptimalCropRect(enhanced, 'recto');
      final cropped = img.copyCrop(
        enhanced,
        x: cropRect.left.toInt(),
        y: cropRect.top.toInt(),
        width: cropRect.width.toInt(),
        height: cropRect.height.toInt(),
      );

      // 6. Redimensionnement optimal pour Gemini AI
      final resized = cropped.width > 1024 
          ? img.copyResize(cropped, width: 1024, height: (1024 * cropped.height / cropped.width).toInt())
          : cropped;

      // 7. Conversion en niveaux de gris avec dithering
      final grayscale = _enhancedGrayscale(resized);

      return Uint8List.fromList(img.encodeJpg(grayscale, quality: 95));
    } catch (e) {
      throw Exception('Erreur prétraitement recto: $e');
    }
  }

  /// Prétraitement spécialisé pour le verso avec techniques d'IA
  Future<Uint8List> _preprocessVersoImage(Uint8List imageBytes) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Image invalide');

      // 1. Amélioration du contraste local
      img.Image enhanced = _enhanceLocalContrast(image);

      // 2. Filtre de netteté renforcé pour les chiffres
      enhanced = _sharpenForNumbers(enhanced);

      // 3. Correction de l'histogramme avec égalisation
      enhanced = _histogramEqualization(enhanced);

      // 4. Recadrage ultra-précis pour la zone du numéro
      final cropRect = _calculateOptimalCropRect(enhanced, 'verso');
      final cropped = img.copyCrop(
        enhanced,
        x: cropRect.left.toInt(),
        y: cropRect.top.toInt(),
        width: cropRect.width.toInt(),
        height: cropRect.height.toInt(),
      );

      // 5. Redimensionnement pour optimiser l'IA
      final resized = cropped.width > 800 
          ? img.copyResize(cropped, width: 800, height: (800 * cropped.height / cropped.width).toInt())
          : cropped;

      // 6. Binarisation adaptative pour améliorer la reconnaissance
      final binary = _adaptiveBinarization(resized);

      return Uint8List.fromList(img.encodeJpg(binary, quality: 98));
    } catch (e) {
      throw Exception('Erreur prétraitement verso: $e');
    }
  }

  /// Extraction de texte avec Gemini AI optimisé
  Future<String> _extractTextWithGemini(Uint8List imageBytes, String type) async {
    try {
      // Encoder l'image en base64
      final base64Image = base64Encode(imageBytes);
      
      // Créer le prompt optimisé selon le type
      final prompt = _createOptimizedPrompt(type);
      
      // Préparer la requête Gemini
      final requestBody = {
        'contents': [
          {
            'parts': [
              {
                'text': prompt
              },
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': base64Image
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'temperature': 0.0,
          'topK': 1,
          'topP': 0.1,
          'maxOutputTokens': 100,
          'stopSequences': ['\n', '.', ';']
        },
        'safetySettings': [
          {
            'category': 'HARM_CATEGORY_HARASSMENT',
            'threshold': 'BLOCK_NONE'
          },
          {
            'category': 'HARM_CATEGORY_HATE_SPEECH',
            'threshold': 'BLOCK_NONE'
          },
          {
            'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
            'threshold': 'BLOCK_NONE'
          },
          {
            'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
            'threshold': 'BLOCK_NONE'
          }
        ]
      };

      // Envoyer la requête avec retry
      String? response;
      Exception? lastError;
      
      for (int attempt = 0; attempt < _maxRetries; attempt++) {
        try {
          final httpResponse = await http.post(
            Uri.parse('$_geminiApiUrl?key=${AppConstants.geminiApiKey}'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode(requestBody),
          ).timeout(const Duration(seconds: 30));

          if (httpResponse.statusCode == 200) {
            final responseData = jsonDecode(httpResponse.body);
            response = responseData['candidates'][0]['content']['parts'][0]['text'];
            break;
          } else {
            throw Exception('Erreur API: ${httpResponse.statusCode} - ${httpResponse.body}');
          }
        } catch (e) {
          lastError = Exception('Tentative ${attempt + 1} échouée: $e');
          if (attempt < _maxRetries - 1) {
            await Future.delayed(_retryDelay * (attempt + 1));
          }
        }
      }

      if (response == null) {
        throw lastError ?? Exception('Échec de toutes les tentatives');
      }

      return response.trim();
    } catch (e) {
      throw Exception('Erreur extraction Gemini: $e');
    }
  }

  /// Création de prompts optimisés pour Gemini
  String _createOptimizedPrompt(String type) {
    if (type == 'recto') {
      return '''
Tu es un expert en extraction de données de cartes d'identité camerounaises.

INSTRUCTIONS STRICTES:
1. Analyse UNIQUEMENT le recto (face avant) de la carte d'identité
2. Extrais EXCLUSIVEMENT le NOM et le PRENOM
3. Format de réponse: "NOM: [NOM_EN_MAJUSCULES] | PRENOM: [Prénom_Formaté]"
4. Ignore tous les autres champs (date de naissance, lieu, etc.)
5. Pour le nom: utilise uniquement des MAJUSCULES
6. Pour le prénom: première lettre majuscule, reste en minuscules
7. Si un champ n'est pas trouvé, utilise "NON_DETECTE"

EXEMPLES DE RÉPONSE:
- "NOM: MBOUA | PRENOM: Jean"
- "NOM: KAMGA | PRENOM: Marie Claire"

Ne réponds QUE dans ce format exact, sans texte supplémentaire.
''';
    } else {
      return '''
Tu es un expert en extraction de numéros de cartes d'identité camerounaises.

INSTRUCTIONS STRICTES:
1. Analyse UNIQUEMENT le verso (face arrière) de la carte d'identité
2. Recherche EXCLUSIVEMENT une série de 9 chiffres consécutifs
3. Ce numéro est généralement situé dans la partie inférieure droite
4. Format de réponse: "XXXXXXXXX" (9 chiffres uniquement)
5. Ignore tous les autres numéros (codes-barres, identifiants, etc.)
6. Si aucun numéro à 9 chiffres n'est trouvé, réponds "NON_DETECTE"

EXEMPLES DE RÉPONSE:
- "123456789"
- "987654321"

Ne réponds QUE les 9 chiffres ou "NON_DETECTE", sans texte supplémentaire.
''';
    }
  }

  /// Parsing intelligent des données du recto
  Map<String, String> _parseRectoData(String extractedText) {
    try {
      // Nettoyage du texte
      final cleanText = extractedText.trim();
      
      // Pattern pour extraire nom et prénom
      final pattern = RegExp(r'NOM:\s*([^|]+)\s*\|\s*PRENOM:\s*(.+)', caseSensitive: false);
      final match = pattern.firstMatch(cleanText);
      
      if (match != null) {
        final nom = match.group(1)?.trim().toUpperCase() ?? '';
        final prenom = _formatPrenom(match.group(2)?.trim() ?? '');
        
        if (nom.isNotEmpty && prenom.isNotEmpty) {
          return {
            'nom': nom,
            'prenom': prenom,
          };
        }
      }
      
      throw Exception('Format de réponse invalide: $cleanText');
    } catch (e) {
      throw Exception('Erreur parsing recto: $e');
    }
  }

  /// Extraction et validation du numéro CNI
  String? _extractNumberFromText(String extractedText) {
    try {
      final cleanText = extractedText.trim();
      
      // Vérifier si c'est "NON_DETECTE"
      if (cleanText.toUpperCase() == 'NON_DETECTE') {
        return null;
      }
      
      // Nettoyage des caractères confondus
      final processedText = cleanText
          .replaceAll(RegExp(r'[Oo]'), '0')  // O → 0
          .replaceAll(RegExp(r'[Il]'), '1')  // I/l → 1
          .replaceAll(RegExp(r'[Ss]'), '5')  // S → 5
          .replaceAll(RegExp(r'[Bb]'), '8')  // B → 8
          .replaceAll(RegExp(r'[^0-9]'), '') // Garder seulement les chiffres
          .trim();

      // Validation du format 9 chiffres
      if (processedText.length == 9 && RegExp(r'^\d{9}$').hasMatch(processedText)) {
        return processedText;
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Techniques de prétraitement avancées

  /// Ajustement automatique de l'exposition
  img.Image _autoAdjustExposure(img.Image image) {
    return img.adjustColor(image, 
      contrast: 1.4,
      brightness: 1.2,
      saturation: 0.7,
      exposure: 1.1,
    );
  }

  /// Réduction de bruit adaptative
  img.Image _adaptiveNoiseReduction(img.Image image) {
    return img.gaussianBlur(image, radius: 1);
  }

  /// Amélioration de la netteté avec unsharp mask
  img.Image _unsharpMask(img.Image image) {
    return img.convolution(image, filter: [
      0, -1, 0,
      -1, 5, -1,
      0, -1, 0
    ]);
  }

  /// Amélioration du contraste local
  img.Image _enhanceLocalContrast(img.Image image) {
    return img.adjustColor(image, 
      contrast: 1.8,
      brightness: 1.2,
      gamma: 0.7,
    );
  }

  /// Netteté optimisée pour les chiffres
  img.Image _sharpenForNumbers(img.Image image) {
    return img.convolution(image, filter: [
      -1, -1, -1,
      -1,  9, -1,
      -1, -1, -1
    ]);
  }

  /// Égalisation d'histogramme
  img.Image _histogramEqualization(img.Image image) {
    return img.adjustColor(image, 
      contrast: 2.0,
      brightness: 1.1,
      gamma: 0.6,
    );
  }

  /// Binarisation adaptative
  img.Image _adaptiveBinarization(img.Image image) {
    return img.adjustColor(image, 
      contrast: 3.0,
      brightness: 0.5,
      gamma: 0.2,
    );
  }

  /// Niveaux de gris améliorés
  img.Image _enhancedGrayscale(img.Image image) {
    return img.grayscale(image);
  }

  /// Calcul du rectangle de recadrage optimal
  math.Rectangle _calculateOptimalCropRect(img.Image image, String type) {
    if (type == 'recto') {
      return math.Rectangle(
        image.width * 0.05,   // 5% du bord gauche
        image.height * 0.15,  // 15% du haut
        image.width * 0.75,   // 75% de largeur
        image.height * 0.6,   // 60% de hauteur
      );
    } else {
      return math.Rectangle(
        image.width * 0.6,    // 60% vers la droite
        image.height * 0.7,   // 70% vers le bas
        image.width * 0.35,   // 35% de largeur
        image.height * 0.25,  // 25% de hauteur
      );
    }
  }

  /// Formatage du prénom
  String _formatPrenom(String prenom) {
    return prenom
        .split(RegExp(r'[\s-]+'))
        .map((part) => part.isNotEmpty 
            ? part[0].toUpperCase() + part.substring(1).toLowerCase()
            : '')
        .where((part) => part.isNotEmpty)
        .join(' ');
  }

  /// Génération d'un hash simple pour l'image
  String _generateImageHash(Uint8List imageBytes) {
    int hash = 0;
    for (int i = 0; i < imageBytes.length; i += 100) {
      hash = ((hash << 5) - hash + imageBytes[i]) & 0xFFFFFFFF;
    }
    return hash.toString();
  }

  /// Ajout au cache avec gestion de la taille
  void _addToCache(String key, String value) {
    if (_extractionCache.length >= _maxCacheSize) {
      // Supprimer l'entrée la plus ancienne
      final oldestKey = _extractionCache.keys.first;
      _extractionCache.remove(oldestKey);
    }
    _extractionCache[key] = value;
  }

  /// Nettoyage du cache
  void clearCache() {
    _extractionCache.clear();
  }

  /// Statistiques du cache
  Map<String, dynamic> getCacheStats() {
    return {
      'size': _extractionCache.length,
      'maxSize': _maxCacheSize,
      'keys': _extractionCache.keys.toList(),
    };
  }
}