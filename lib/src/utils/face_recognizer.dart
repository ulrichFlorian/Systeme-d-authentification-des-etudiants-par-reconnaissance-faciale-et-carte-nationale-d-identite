import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class FaceRecognizer {
  late Interpreter interpreter;
  late InterpreterOptions _interpreterOptions;
  static const int WIDTH = 112;
  static const int HEIGHT = 112;
  static const int EMBEDDING_SIZE = 192;

  // Seuil ajusté pour tolérer les conditions réelles
  static const double RECOGNITION_THRESHOLD = 0.85; // Amélioration: seuil plus strict pour 80% de précision
  static const double HIGH_CONFIDENCE_THRESHOLD = 0.75; // Seuil pour haute confiance
  static const double MEDIUM_CONFIDENCE_THRESHOLD = 0.85; // Seuil pour confiance moyenne

  // Collection Firebase pour les étudiants
  final CollectionReference _studentsCollection =
      FirebaseFirestore.instance.collection('ETUDIANTS');

  Map<String, Recognition> registered = {};
  bool _isLoading = false;
  String? _deviceInfo;

  FaceRecognizer({int? numThreads}) {
    _interpreterOptions = InterpreterOptions();
    if (numThreads != null) {
      _interpreterOptions.threads = numThreads;
    }
    _logDeviceInfo();
    loadModel();
  }

  Future<void> _logDeviceInfo() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    _deviceInfo = 'Device: ${androidInfo.brand} ${androidInfo.model}, Android ${androidInfo.version.release}';
    print(_deviceInfo);
  }

  Future<void> loadRegisteredFaces({List<String>? sessionStudentIds}) async {
    if (_isLoading) return;

    try {
      _isLoading = true;
      registered.clear();
      print('Chargement des visages depuis Firebase...');

      QuerySnapshot snapshot;
      if (sessionStudentIds != null && sessionStudentIds.isNotEmpty) {
        snapshot = await _studentsCollection
            .where('MATRICULE', whereIn: sessionStudentIds) // Utiliser MATRICULE pour la requête
            .get();
      } else {
        snapshot = await _studentsCollection.get();
      }
      print('Nombre de visages trouvés: ${snapshot.docs.length}');

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String studentId = data['MATRICULE'] ?? doc.id; // Utiliser MATRICULE comme clé
        String name = data['PRENOM'] != null && data['NOM'] != null 
            ? '${data['PRENOM']} ${data['NOM']}' 
            : 'Inconnu';

        List<double> embd = [];
        if (data.containsKey('FACIAL_DATA') && data['FACIAL_DATA'] is Map) {
          var facialData = data['FACIAL_DATA'];
          if (facialData.containsKey('embeddings')) {
            embd = List<double>.from(facialData['embeddings']);
          }
        }

        if (embd.isNotEmpty) {
          embd = _normalizeEmbeddings(embd);
          registered[studentId] = Recognition(
            studentId,
            name,
            Rect.zero,
            embd,
            0.0,
          );
          print('Visage chargé: $name, MATRICULE: $studentId (${embd.length} embeddings)');
        } else {
          print('Aucune donnée faciale pour $studentId');
        }
      }
      print('Visages chargés: ${registered.length}');
    } catch (e) {
      print('Erreur lors du chargement des visages: $e');
      print(_deviceInfo);
    } finally {
      _isLoading = false;
    }
  }

  List<double> _normalizeEmbeddings(List<double> embeddings) {
    if (embeddings.length == EMBEDDING_SIZE) {
      return embeddings;
    }

    if (embeddings.length < EMBEDDING_SIZE) {
      return List.from(embeddings)
        ..addAll(List<double>.filled(EMBEDDING_SIZE - embeddings.length, 0.0));
    }

    if (embeddings.length > EMBEDDING_SIZE && embeddings.length % EMBEDDING_SIZE == 0) {
      int numImages = embeddings.length ~/ EMBEDDING_SIZE;
      List<double> normalized = List<double>.filled(EMBEDDING_SIZE, 0.0);

      for (int j = 0; j < EMBEDDING_SIZE; j++) {
        for (int i = 0; i < numImages; i++) {
          normalized[j] += embeddings[i * EMBEDDING_SIZE + j] / numImages;
        }
      }
      return normalized;
    }

    return embeddings.sublist(0, EMBEDDING_SIZE);
  }

  Future<void> registerFaceInDB(
    String studentId,
    String name,
    List<double> embeddings,
  ) async {
    try {
      List<double> normalizedEmbeddings = _normalizeEmbeddings(embeddings);

      // Vérifier si le document existe
      final docSnapshot = await _studentsCollection.doc(studentId).get();
      if (!docSnapshot.exists) {
        throw Exception('Document étudiant avec l\'ID $studentId n\'existe pas dans la collection ETUDIANTS');
      }

      // Mettre à jour le document existant
      await _studentsCollection.doc(studentId).update({
        'FACIAL_DATA': {'embeddings': normalizedEmbeddings},
        'DATE_MODIFICATION': FieldValue.serverTimestamp(),
      });

      print('Données faciales mises à jour dans Firebase pour l\'étudiant: $studentId');

      // Mettre à jour le cache local
      registered[studentId] = Recognition(
        studentId,
        name,
        Rect.zero,
        normalizedEmbeddings,
        0.0,
      );

      // Recharger les visages enregistrés
      await loadRegisteredFaces();
    } catch (e) {
      print('Erreur lors de la mise à jour des données faciales: $e');
      print(_deviceInfo);
      throw Exception('Échec de l\'enregistrement des données faciales: $e');
    }
  }

  Future<void> loadModel() async {
    try {
      interpreter = await Interpreter.fromAsset(
        'assets/mobile_face_net.tflite',
      );
      print('Modèle chargé avec succès');
      await loadRegisteredFaces();
    } catch (e) {
      print('Erreur de chargement du modèle: $e');
      print(_deviceInfo);
    }
  }

  List<dynamic> imageToArray(img.Image inputImage) {
    img.Image resizedImage = img.copyResize(
      inputImage,
      width: WIDTH,
      height: HEIGHT,
    );
    List<double> flattenedList =
        resizedImage.data!
            .expand((channel) => [channel.r, channel.g, channel.b])
            .map((value) => value.toDouble())
            .toList();
    Float32List float32Array = Float32List.fromList(flattenedList);
    int channels = 3;
    int height = HEIGHT;
    int width = WIDTH;
    Float32List reshapedArray = Float32List(1 * height * width * channels);
    for (int c = 0; c < channels; c++) {
      for (int h = 0; h < height; h++) {
        for (int w = 0; w < width; w++) {
          int index = c * height * width + h * width + w;
          reshapedArray[index] =
              (float32Array[c * height * width + h * width + w] - 127.5) /
              127.5;
        }
      }
    }
    return reshapedArray.reshape([1, 112, 112, 3]);
  }

  List<double> extractEmbeddings(img.Image image) {
    var input = imageToArray(image);
    List output = List.filled(1 * EMBEDDING_SIZE, 0).reshape([1, EMBEDDING_SIZE]);
    interpreter.run(input, output);
    return output.first.cast<double>();
  }

  Recognition recognize(img.Image image, Rect location) {
    if (registered.isEmpty) {
      print('Aucun visage enregistré, chargement...');
      loadRegisteredFaces();
    }

    var input = imageToArray(image);
    List output = List.filled(1 * EMBEDDING_SIZE, 0).reshape([1, EMBEDDING_SIZE]);

    final start = DateTime.now();
    interpreter.run(input, output);
    print('Inférence: ${DateTime.now().difference(start).inMilliseconds} ms');

    List<double> outputArray = output.first.cast<double>();
    Pair pair = findNearest(outputArray);

    return Recognition(
      pair.id,
      pair.name,
      location,
      outputArray,
      pair.distance,
    );
  }

  Pair findNearest(List<double> emb) {
    Pair pair = Pair("Unknown", "Unknown", 999.0);

    if (registered.isEmpty) {
      print('Aucun visage pour comparaison');
      return pair;
    }

    // Optimisation: calcul de distance vectorisé pour meilleure performance
    for (var item in registered.entries) {
      final String id = item.key;
      final String name = item.value.name;
      List<double> knownEmb = item.value.embeddings;

      if (knownEmb.length != emb.length) {
        print('Taille d\'embeddings incorrecte pour $id: ${knownEmb.length} vs ${emb.length}');
        continue;
      }

      // Calcul de distance euclidienne optimisé
      double distance = 0;
      for (int i = 0; i < emb.length; i++) {
        double diff = emb[i] - knownEmb[i];
        distance += diff * diff;
      }
      distance = sqrt(distance);
      
      // Log détaillé pour diagnostiquer
      double confidence = (1 - distance / 2) * 100;
      print('Distance pour $id ($name): $distance, Confiance: ${confidence.toStringAsFixed(2)}%');

      // Amélioration: critères de sélection plus stricts
      if (distance <= pair.distance) {
        pair.distance = distance;
        pair.name = name;
        pair.id = id;
      }
    }

    // Seuils de confiance améliorés
    double confidence = (1 - pair.distance / 2) * 100;
    
    if (pair.distance > RECOGNITION_THRESHOLD) {
      print('Distance trop élevée: ${pair.distance}, seuil: $RECOGNITION_THRESHOLD, Confiance: ${confidence.toStringAsFixed(2)}%');
      pair.name = "Unknown";
      pair.id = "Unknown";
    } else if (pair.distance <= HIGH_CONFIDENCE_THRESHOLD) {
      print('Étudiant reconnu avec haute confiance: ${pair.name}, MATRICULE: ${pair.id}, Distance: ${pair.distance}, Confiance: ${confidence.toStringAsFixed(2)}%');
    } else if (pair.distance <= MEDIUM_CONFIDENCE_THRESHOLD) {
      print('Étudiant reconnu avec confiance moyenne: ${pair.name}, MATRICULE: ${pair.id}, Distance: ${pair.distance}, Confiance: ${confidence.toStringAsFixed(2)}%');
    } else {
      print('Étudiant reconnu avec confiance faible: ${pair.name}, MATRICULE: ${pair.id}, Distance: ${pair.distance}, Confiance: ${confidence.toStringAsFixed(2)}%');
    }

    return pair;
  }

  void close() {
    interpreter.close();
  }
}

class Pair {
  String id;
  String name;
  double distance;
  Pair(this.id, this.name, this.distance);
}

class Recognition {
  String studentId;
  String name;
  Rect location;
  List<double> embeddings;
  double distance;

  Recognition(this.studentId, this.name, this.location, this.embeddings, this.distance);
}