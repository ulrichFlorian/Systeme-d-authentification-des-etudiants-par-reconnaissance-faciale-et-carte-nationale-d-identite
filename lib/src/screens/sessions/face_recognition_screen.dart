import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:zauthentik/src/utils/app_patterns.dart';
import 'package:zauthentik/src/utils/common_widgets.dart';
import 'package:zauthentik/src/utils/face_recognizer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ScannerEffectPainter remains unchanged
class _ScannerEffectPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ScannerEffectPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    final lineHeight = 4.0;
    final yPosition = size.height * progress;

    canvas.drawRect(
      Rect.fromLTWH(0, yPosition, size.width, lineHeight),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ScannerEffectPainter oldDelegate) {
    return progress != oldDelegate.progress || color != oldDelegate.color;
  }
}

class FaceRecognitionScreen extends StatefulWidget {
  final List<String> sessionStudentIds;
  final Function(String) onRecognitionComplete;
  final String sessionId;
 

  const FaceRecognitionScreen({
    Key? key,
    required this.sessionStudentIds,
    required this.onRecognitionComplete,
    required this.sessionId,
  }) : super(key: key);

  @override
  State<FaceRecognitionScreen> createState() => _FaceRecognitionScreenState();
}

class _FaceRecognitionScreenState extends State<FaceRecognitionScreen> with TickerProviderStateMixin {
  late FaceRecognizer _faceRecognizer;
  late FaceDetector _faceDetector;
  bool _isRecognizing = false;
  bool _isCompleted = false;
  bool _isProcessingFrame = false;
  int _recognitionSecondsRemaining = 10;
  Rect? _detectedFaceRect;
  Timer? _recognitionTimer;
  String _lastError = '';
  String? _deviceInfo;
  Recognition? _bestRecognition;

  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _scanController;

  // CORRECTION: Ajout d'un verrou pour éviter les captures simultanées
  bool _isCapturing = false;
  DateTime? _lastCaptureTime;
  static const Duration _minCaptureInterval = Duration(milliseconds: 500);

  @override
  void initState() {
    super.initState();
    _faceRecognizer = FaceRecognizer();
    _faceDetector = FaceDetector(options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,  
      enableLandmarks: false,         
      enableClassification: false, 
      minFaceSize: 0.05, 
      enableContours: false, 
      enableTracking: true,   
    ));
    _initializeCamera();
    _logDeviceInfo();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut);
    _scanController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    // Removed _fadeController.repeat(reverse: true) to prevent flickering
    // _fadeAnimation will be used only for specific transitions if needed
  }

  @override
  void dispose() {
    _recognitionTimer?.cancel();
    _stopCameraStreamSafely();
    _cameraController?.dispose();
    _faceRecognizer.close();
    _faceDetector.close();
    _fadeController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  void _stopCameraStreamSafely() {
    try {
      if (_cameraController != null && _cameraController!.value.isStreamingImages) {
        _cameraController!.stopImageStream();
      }
    } catch (e) {
      print('Erreur lors de l\'arrêt du stream: $e');
    }
  }

  Future<void> _logDeviceInfo() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    _deviceInfo = 'Device: ${androidInfo.brand} ${androidInfo.model}, Android ${androidInfo.version.release}';
    print(_deviceInfo);
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        // CORRECTION: Démarrer directement sur la caméra frontale
        _currentCameraIndex = _cameras.indexWhere((camera) => camera.lensDirection == CameraLensDirection.front);
        if (_currentCameraIndex == -1) {
          // Si pas de caméra frontale, utiliser la première disponible
          _currentCameraIndex = 0;
        }
        
        _cameraController = CameraController(
          _cameras[_currentCameraIndex],
          ResolutionPreset.high, // Amélioration: résolution plus élevée pour meilleure précision
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.yuv420,
        );
        await _cameraController!.initialize();
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      print('Erreur caméra: $e');
      AppWidgets.showErrorSnackBar(context, 'Erreur caméra: $e');
    }
  }

  void _toggleCamera() async {
    if (_cameras.length < 2 || _cameraController == null || !_cameraController!.value.isInitialized) return;

    final newIndex = (_currentCameraIndex + 1) % _cameras.length;
    await _cameraController!.dispose();
    _cameraController = CameraController(
      _cameras[newIndex],
      ResolutionPreset.low,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await _cameraController!.initialize();
    if (mounted) {
      setState(() {
        _currentCameraIndex = newIndex;
      });
    }
  }

  Future<void> _startRecognition() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      AppWidgets.showErrorSnackBar(context, 'Caméra non initialisée');
      return;
    }
    _bestRecognition = null;
    setState(() {
      _isRecognizing = true;
      _isProcessingFrame = false;
      _isCapturing = false;
      _recognitionSecondsRemaining = 5; // Réduit de 10 à 5 secondes pour performance
      _lastError = '';
      _detectedFaceRect = null;
    });
    await _faceRecognizer.loadRegisteredFaces(sessionStudentIds: widget.sessionStudentIds);
    await _cameraController!.startImageStream((image) {});

    _scanController.repeat();

    // CORRECTION: Fréquence réduite pour éviter les conflits de capture
    _recognitionTimer = Timer.periodic(const Duration(milliseconds: 800), (timer) {
      _processCurrentFrame();
    });

    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _recognitionSecondsRemaining--;
        });
        if (_recognitionSecondsRemaining <= 0) {
          timer.cancel();
          _finishRecognition();
        }
      }
    });
  }

  Future<void> _processCurrentFrame() async {
    if (!_isRecognizing || !_cameraController!.value.isStreamingImages || _isProcessingFrame) return;

    // CORRECTION: Vérification du verrou de capture
    if (_isCapturing) {
      print('Capture en cours, ignoré');
      return;
    }

    // CORRECTION: Vérification de l'intervalle minimum entre captures
    if (_lastCaptureTime != null && 
        DateTime.now().difference(_lastCaptureTime!) < _minCaptureInterval) {
      return;
    }

    _isProcessingFrame = true;
    _isCapturing = true;
    _lastCaptureTime = DateTime.now();
    
    final startTime = DateTime.now();

    try {
      XFile imageFile = await _cameraController!.takePicture();
      final InputImage inputImage = InputImage.fromFilePath(imageFile.path);
      List<Face> faces = await _faceDetector.processImage(inputImage);

      var bytes = await imageFile.readAsBytes();
      var decodedImage = img.decodeImage(bytes);
      print('Détection visage: ${DateTime.now().difference(startTime).inMilliseconds} ms');

      if (decodedImage == null) {
        _lastError = 'Échec décodage image';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_lastError), backgroundColor: Colors.red),
        );
        _isProcessingFrame = false;
        _isCapturing = false;
        await File(imageFile.path).delete();
        return;
      }

      if (faces.isNotEmpty) {
        Face face = faces.first;
        _detectedFaceRect = face.boundingBox;

        // CORRECTION: Vérification de la taille relative au lieu de pixels absolus
        double faceWidth = face.boundingBox.width;
        double faceHeight = face.boundingBox.height;
        double imageWidth = decodedImage.width.toDouble();
        double imageHeight = decodedImage.height.toDouble();
        
        // Calcul de la taille relative du visage (en pourcentage de l'image)
        double relativeWidth = faceWidth / imageWidth;
        double relativeHeight = faceHeight / imageHeight;
        
        print('Taille visage: ${faceWidth.toInt()}x${faceHeight.toInt()}px, Relatif: ${(relativeWidth * 100).toStringAsFixed(1)}% x ${(relativeHeight * 100).toStringAsFixed(1)}%');
        
        // CORRECTION: Seuil relatif plus approprié (5% de l'image minimum)
        if (face.trackingId == null || relativeWidth < 0.05 || relativeHeight < 0.05) {
          print('Visage trop petit ou de mauvaise qualité, ignoré (${faceWidth.toInt()}x${faceHeight.toInt()}px, ${(relativeWidth * 100).toStringAsFixed(1)}% x ${(relativeHeight * 100).toStringAsFixed(1)}%)');
          _isProcessingFrame = false;
          _isCapturing = false;
          await File(imageFile.path).delete();
          return;
        }

        Rect faceRect = face.boundingBox;
        num left = faceRect.left < 0 ? 0 : faceRect.left;
        num top = faceRect.top < 0 ? 0 : faceRect.top;
        num right = faceRect.right > decodedImage.width ? decodedImage.width - 1 : faceRect.right;
        num bottom = faceRect.bottom > decodedImage.height ? decodedImage.height - 1 : faceRect.bottom;
        num width = right - left;
        num height = bottom - top;

        // CORRECTION: Marges réduites pour éviter les problèmes de recadrage
        int margin = 10;
        left = (left - margin).clamp(0, decodedImage.width - 1);
        top = (top - margin).clamp(0, decodedImage.height - 1);
        right = (right + margin).clamp(0, decodedImage.width - 1);
        bottom = (bottom + margin).clamp(0, decodedImage.height - 1);
        width = right - left;
        height = bottom - top;

        img.Image croppedFace = img.copyCrop(
          decodedImage,
          x: left.toInt(),
          y: top.toInt(),
          width: width.toInt(),
          height: height.toInt(),
        );

        // CORRECTION: Prétraitement simplifié pour éviter les problèmes
        croppedFace = img.adjustColor(croppedFace, 
          contrast: 1.05,     // Contraste réduit
          brightness: 1.02,   // Luminosité réduite
          saturation: 0.95,   // Désaturation réduite
        );

        Recognition recognition = _faceRecognizer.recognize(croppedFace, face.boundingBox);
        print('Inférence: ${DateTime.now().difference(startTime).inMilliseconds} ms');

        if (_bestRecognition == null || recognition.distance < _bestRecognition!.distance) {
          _bestRecognition = recognition;
          
          double confidence = (1 - recognition.distance / 2) * 100;
          print('Reconnaissance: ${recognition.name}, Distance: ${recognition.distance}, Confiance: ${confidence.toStringAsFixed(1)}%');
          
          if (confidence >= 85) { // Seuil réduit pour arrêt plus rapide
            print('Reconnaissance excellente détectée (${confidence.toStringAsFixed(1)}%), arrêt immédiat');
            _finishRecognition();
            return;
          }
        }
      } else {
        _lastError = 'Aucun visage détecté';
      }

      await File(imageFile.path).delete();
    } catch (e) {
      print('Erreur traitement: $e');
      print(_deviceInfo);
      _lastError = 'Erreur de traitement: $e';
    } finally {
      _isProcessingFrame = false;
      _isCapturing = false;
      print('Traitement total: ${DateTime.now().difference(startTime).inMilliseconds} ms');
    }
  }

  void _finishRecognition() {
    _recognitionTimer?.cancel();
    _stopCameraStreamSafely();
    _scanController.stop();
    setState(() {
      _isRecognizing = false;
      _isCompleted = true;
    });
    if (_bestRecognition != null) {
      double confidence = (1 - _bestRecognition!.distance / 2) * 100;
      bool isRecognized = confidence >= 80; // Seuil amélioré à 80%
      
      // Messages distincts selon le niveau de confiance
      String statusMessage;
      if (confidence >= 90) {
        statusMessage = 'Étudiant reconnu avec haute confiance';
      } else if (confidence >= 80) {
        statusMessage = 'Étudiant reconnu avec confiance moyenne';
      } else if (confidence >= 70) {
        statusMessage = 'Étudiant reconnu avec confiance faible';
      } else if (confidence >= 50) {
        statusMessage = 'Visage détecté mais non reconnu';
      } else {
        statusMessage = 'Visage non détecté ou flou';
      }
      
      print('$statusMessage: ${_bestRecognition!.name}, MATRICULE: ${_bestRecognition!.studentId}, Confidence: ${confidence.toStringAsFixed(2)}%');
      showRecognitionBottomSheet(null, _bestRecognition!, isRecognized, confidence, statusMessage);
    } else {
      String errorMessage = _lastError.isNotEmpty ? _lastError : 'Aucun visage détecté';
      AppWidgets.showErrorSnackBar(context, errorMessage);
    }
  }

  Future<bool> _checkIfStudentAlreadyAttended(String matricule) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('SESSION_ATTENDANCE')
        .where('sessionId', isEqualTo: widget.sessionId)
        .where('matricule', isEqualTo: matricule)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  /// Enregistre la présence avec format uniforme pour reconnaissance faciale
  Future<void> _createAttendanceRecord(String studentId, String matricule) async {
    final alreadyAttended = await _checkIfStudentAlreadyAttended(matricule);
    if (alreadyAttended) {
      AppWidgets.showErrorSnackBar(context, 'Cet étudiant est déjà marqué présent pour cette session.');
      return;
    }

    final now = DateTime.now();
    final timestamp = Timestamp.now();
    final confidence = _bestRecognition != null ? (1 - _bestRecognition!.distance / 2) * 100 : 0.0;
    // Format harmonisé pour toutes les méthodes
    final attendanceData = {
      'sessionId': widget.sessionId,
      'studentId': studentId,
      'matricule': matricule,
      'studentName': _bestRecognition?.name ?? 'Inconnu',
      'timestamp': timestamp,
      'verificationMethod': 'facial_recognition',
      'exactTime': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}',
      'date': '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}',
      'confidence': confidence,
      'source': 'FACIAL_RECOGNITION',
      'cardNumber': '',
      'processingTime': 'fast',
    };
    
    await FirebaseFirestore.instance
        .collection('SESSION_ATTENDANCE')
        .doc('${widget.sessionId}_$matricule')
        .set(attendanceData);
  }

  void showRecognitionBottomSheet(img.Image? croppedFace, Recognition recognition, bool isRecognized, double confidence, String statusMessage) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Indicateur de statut
            Container(
              width: 60,
              height: 4,
              decoration: BoxDecoration(
                color: isRecognized ? const Color(0xFF00C853) : Colors.red,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            
            // Titre avec icône
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isRecognized ? Icons.check_circle : Icons.error_outline,
                  color: isRecognized ? const Color(0xFF00C853) : Colors.red,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  isRecognized ? 'Étudiant reconnu !' : 'ÉTUDIANT NON RECONNU',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isRecognized ? const Color(0xFF00C853) : Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Image du visage détecté
            if (croppedFace != null)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: isRecognized ? const Color(0xFF00C853) : Colors.red,
                    width: 2,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.memory(
                    Uint8List.fromList(img.encodeJpg(croppedFace)),
                    width: 120,
                    height: 120,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            
            const SizedBox(height: 20),
            
            // Informations détaillées
            if (isRecognized) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF00C853).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF00C853).withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Text(
                      recognition.name,
                      style: GoogleFonts.poppins(
                        fontSize: 16, 
                        fontWeight: FontWeight.w600, 
                        color: Colors.white
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Matricule: ${recognition.studentId}',
                      style: GoogleFonts.poppins(
                        fontSize: 14, 
                        color: Colors.grey[300]
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.psychology,
                          color: const Color(0xFF00C853),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Confiance: ${confidence.toStringAsFixed(1)}%',
                          style: GoogleFonts.poppins(
                            fontSize: 14, 
                            color: const Color(0xFF00C853),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Text(
                      statusMessage,
                      style: GoogleFonts.poppins(
                        fontSize: 14, 
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Confiance: ${confidence.toStringAsFixed(1)}%',
                      style: GoogleFonts.poppins(
                        fontSize: 12, 
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            
            // Boutons d'action
            Row(
              children: [
                if (isRecognized) ...[
                  // Bouton pour marquer présent
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await _createAttendanceRecord(recognition.studentId, recognition.studentId);
                        widget.onRecognitionComplete(recognition.studentId);
                        Navigator.pop(ctx);
                        
                        // CORRECTION: Arrêter la reconnaissance et réinitialiser
                        setState(() {
                          _isCompleted = false;
                          _isRecognizing = false;
                          _isProcessingFrame = false;
                          _isCapturing = false;
                          _bestRecognition = null;
                          _detectedFaceRect = null;
                        });
                        
                        // CORRECTION: Ne pas redémarrer automatiquement
                        // L'utilisateur devra cliquer sur "Démarrer" pour recommencer
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C853),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Marquer Présent',
                        style: GoogleFonts.poppins(
                          fontSize: 16, 
                          fontWeight: FontWeight.w600, 
                          color: Colors.white
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // Bouton pour réessayer
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        
                        // CORRECTION: Réinitialiser sans redémarrer automatiquement
                        setState(() {
                          _isCompleted = false;
                          _isRecognizing = false;
                          _isProcessingFrame = false;
                          _isCapturing = false;
                          _bestRecognition = null;
                          _detectedFaceRect = null;
                        });
                        
                        // CORRECTION: Ne pas redémarrer automatiquement
                        // L'utilisateur devra cliquer sur "Démarrer" pour recommencer
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00C853),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Réessayer',
                        style: GoogleFonts.poppins(
                          fontSize: 16, 
                          fontWeight: FontWeight.w600, 
                          color: Colors.white
                        ),
                      ),
                    ),
                  ),
                ],
                
                const SizedBox(width: 12),
                
                // Bouton pour continuer (nouveau)
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      
                      // CORRECTION: Réinitialiser complètement
                      setState(() {
                        _isCompleted = false;
                        _isRecognizing = false;
                        _isProcessingFrame = false;
                        _isCapturing = false;
                        _bestRecognition = null;
                        _detectedFaceRect = null;
                      });
                      
                      // CORRECTION: Ne pas redémarrer automatiquement
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Continuer',
                      style: GoogleFonts.poppins(
                        fontSize: 16, 
                        fontWeight: FontWeight.w600, 
                        color: Colors.white
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(width: 12),
                
                // Bouton pour annuler
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).pop(); // Retour à l'écran précédent
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[700],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Terminer',
                      style: GoogleFonts.poppins(
                        fontSize: 16, 
                        fontWeight: FontWeight.w600, 
                        color: Colors.white
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: Stack(
        children: [
          CustomPaint(
            painter: SecurityPatternPainter(
              primaryColor: const Color(0xFF00C853),
              secondaryColor: const Color(0xFF1E3A8A),
              opacity: 0.05,
              style: PatternStyle.dots,
            ),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    // Removed FadeTransition to prevent flickering
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCameraView(),
                        const SizedBox(height: 16),
                        _buildContent(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isRecognizing && !_isCompleted)
            // Apply FadeTransition only to loading overlay
            FadeTransition(
              opacity: _fadeAnimation,
              child: _buildTransparentLoadingOverlay(),
            ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      backgroundColor: const Color(0xFF1E1E1E),
      pinned: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        if (_cameraController != null && _cameraController!.value.isInitialized && _cameras.length > 1)
          IconButton(
            icon: const Icon(Icons.flip_camera_android, color: Colors.white),
            onPressed: _toggleCamera,
          ),
        if (_isRecognizing)
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF00C853).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer, color: Colors.white, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '$_recognitionSecondsRemaining s',
                      style: GoogleFonts.poppins(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
      flexibleSpace: const FlexibleSpaceBar(
        title: Text(
          'Reconnaissance Faciale',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        background: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1E1E1E), Color(0xFF263238)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Container(
        width: double.infinity,
        height: MediaQuery.of(context).size.height * 0.7, // Écran complet
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: Color(0xFF00C853),
              ),
              SizedBox(height: 16),
              Text(
                "Initialisation caméra...",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    final cameraHeight = size.height * 0.7; // Écran complet

    return Container(
      width: size.width,
      height: cameraHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF00C853).withOpacity(0.5), width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Caméra en plein écran
            SizedBox(
              width: size.width,
              height: cameraHeight,
              child: RepaintBoundary(
                child: CameraPreview(_cameraController!),
              ),
            ),
            
            // Overlay de guidage professionnel
            if (_detectedFaceRect != null)
              Positioned(
                left: _detectedFaceRect!.left * (size.width / _cameraController!.value.previewSize!.width),
                top: _detectedFaceRect!.top * (cameraHeight / _cameraController!.value.previewSize!.height),
                child: Container(
                  width: _detectedFaceRect!.width * (size.width / _cameraController!.value.previewSize!.width),
                  height: _detectedFaceRect!.height * (cameraHeight / _cameraController!.value.previewSize!.height),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFF00C853), width: 3),
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
            
            // Cadre de guidage central
            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF00C853).withOpacity(0.8), width: 4),
                  borderRadius: BorderRadius.circular(125),
                ),
              ),
            ),
            
            // Animation de scan
            if (_isRecognizing)
              AnimatedBuilder(
                animation: _scanController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _ScannerEffectPainter(
                      progress: _scanController.value,
                      color: const Color(0xFF00C853),
                    ),
                    child: Container(
                      width: size.width,
                      height: cameraHeight,
                    ),
                  );
                },
              ),
            
            // Instructions flottantes
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFF00C853).withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Text(
                      _isRecognizing ? "Authentification en cours..." : "Positionnez votre visage au centre",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isRecognizing 
                          ? "Temps restant: $_recognitionSecondsRemaining secondes"
                          : "Appuyez sur Démarrer pour commencer",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    if (_isRecognizing) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: (10 - _recognitionSecondsRemaining) / 10,
                        backgroundColor: Colors.grey[800],
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00C853)),
                        minHeight: 8,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            // Bouton de changement de caméra
            Positioned(
              top: 20,
              right: 20,
              child: GestureDetector(
                onTap: _toggleCamera,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFF00C853).withOpacity(0.5)),
                  ),
                  child: const Icon(
                    Icons.flip_camera_ios,
                    color: Color(0xFF00C853),
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Card(
      elevation: 2,
      color: const Color(0xFF263238),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.grey, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00C853).withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.face, color: Color(0xFF00C853), size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Reconnaissance Faciale',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Instructions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Positionnez votre visage au centre et tournez légèrement la tête(Gauche , droite ,haut et bas).',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isRecognizing ? null : _startRecognition,
                icon: Icon(_isRecognizing ? Icons.camera_alt : Icons.camera_alt),
                label: Text(_isRecognizing ? 'En cours...' : 'Démarrer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isRecognizing ? Colors.grey[600] : const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransparentLoadingOverlay() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00C853)),
              strokeWidth: 4,
            ),
            SizedBox(height: 16),
            Text(
              "Traitement des données faciales...",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}