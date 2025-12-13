import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/students/student_detail_screen.dart';
import 'package:zauthentik/src/utils/app_patterns.dart';
import 'package:zauthentik/src/utils/common_widgets.dart';
import 'package:zauthentik/src/utils/face_recognizer.dart';

class BiometricEnrollment extends StatefulWidget {
  final String matricule;
  final String studentName;
  final StudentModel etudiant;
  final Function(bool) onEnrollmentComplete;

  const BiometricEnrollment({
    Key? key,
    required this.matricule,
    required this.studentName,
    required this.etudiant,
    required this.onEnrollmentComplete,
  }) : super(key: key);

  @override
  State<BiometricEnrollment> createState() => _BiometricEnrollmentState();
}

class _BiometricEnrollmentState extends State<BiometricEnrollment> with TickerProviderStateMixin {
  late FaceRecognizer _faceRecognizer;
  late FaceDetector _faceDetector;

  bool _isEnrolling = false;
  bool _isCompleted = false;
  bool _isProcessingFrame = false;
  int _captureSecondsRemaining = 20;
  int _captureFramesCount = 0;
  List<List<double>> _allEmbeddings = [];
  Timer? _captureTimer;
  Timer? _frameProcessingTimer;
  Rect? _detectedFaceRect;

  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;
  String? _deviceInfo;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late AnimationController _scanController;

  // CORRECTION: Ajout d'un verrou pour éviter les captures simultanées
  bool _isCapturing = false;
  DateTime? _lastCaptureTime;
  static const Duration _minCaptureInterval = Duration(milliseconds: 600);

  @override
  void initState() {
    super.initState();
    _faceRecognizer = FaceRecognizer();
    _faceDetector = FaceDetector(options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,  // Mode précis pour la qualité
      enableLandmarks: false,         // Pas de landmarks pour la vitesse
      enableClassification: false, // Pas de classification pour la vitesse
      minFaceSize: 0.05,  // CORRECTION: Seuil relatif de 5% au lieu de pixels absolus
      enableContours: false,  // Pas de contours pour la vitesse
      enableTracking: true,   // Tracking activé pour la stabilité
    ));
    _initializeCamera();
    _logDeviceInfo();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeInOut);
    _scanController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _animationController.forward();
  }

  @override
  void dispose() {
    _captureTimer?.cancel();
    _frameProcessingTimer?.cancel();
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _faceRecognizer.close();
    _faceDetector.close();
    _animationController.dispose();
    _scanController.dispose();
    super.dispose();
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
        setState(() {});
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
    setState(() {
      _currentCameraIndex = newIndex;
    });
  }

  Future<void> _finishEnrollment() async {
    _captureTimer?.cancel();
    _frameProcessingTimer?.cancel();
    await _cameraController?.stopImageStream();

    if (_allEmbeddings.length < 5) {
      setState(() {
        _isEnrolling = false;
      });
      AppWidgets.showErrorSnackBar(context, 'Pas assez de captures ($_captureFramesCount). Minimum 5 requis');
      return;
    }

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('ETUDIANTS')
          .where('MATRICULE', isEqualTo: widget.matricule)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw Exception('Aucun étudiant trouvé avec le matricule ${widget.matricule}');
      }

      final docId = querySnapshot.docs.first.id;

      List<double> flattenedEmbeddings = _allEmbeddings.expand((e) => e).toList();
      await _faceRecognizer.registerFaceInDB(
        docId,
        widget.studentName,
        flattenedEmbeddings,
      );

      setState(() {
        _isEnrolling = false;
        _isCompleted = true;
      });

      // Notifier le parent du succès
      widget.onEnrollmentComplete(true);
      AppWidgets.showSuccessSnackBar(context, 'Enrôlement réussi avec $_captureFramesCount captures');
      
      // Attendre un peu pour que l'utilisateur voie le message
      await Future.delayed(const Duration(milliseconds: 1500));
      
      if (mounted) {
        // CORRECTION: Naviguer vers StudentDetailScreen avec l'onglet Authentification
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => StudentDetailScreen(
              student: widget.etudiant,
              initialTabIndex: 1, // Onglet Authentification
            ),
          ),
        );
      }
      
    } catch (e) {
      print('Erreur enrôlement: $e');
      print(_deviceInfo);
      setState(() {
        _isEnrolling = false;
      });
      AppWidgets.showErrorSnackBar(context, 'Erreur enrôlement: $e');
    }
  }

  Future<void> _processCurrentFrame() async {
    if (!_isEnrolling || !_cameraController!.value.isStreamingImages || _isProcessingFrame) return;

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

    setState(() => _isProcessingFrame = true);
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Échec décodage image'), backgroundColor: Colors.red),
        );
        setState(() => _isProcessingFrame = false);
        _isCapturing = false;
        await File(imageFile.path).delete();
        return;
      }

      if (faces.isNotEmpty) {
        Face face = faces.first;
        setState(() => _detectedFaceRect = face.boundingBox);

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
          setState(() => _isProcessingFrame = false);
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

        List<double> embeddings = _faceRecognizer.extractEmbeddings(croppedFace);
        _allEmbeddings.add(embeddings);

        setState(() {
          _captureFramesCount++;
        });
        print('Extraction embeddings: ${DateTime.now().difference(startTime).inMilliseconds} ms');
      }

      await File(imageFile.path).delete();
    } catch (e) {
      print('Erreur traitement: $e');
      print(_deviceInfo);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isProcessingFrame = false);
      _isCapturing = false;
      print('Traitement total: ${DateTime.now().difference(startTime).inMilliseconds} ms');
    }
  }

  Future<void> _startEnrollment() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      AppWidgets.showErrorSnackBar(context, 'Caméra non initialisée');
      return;
    }

    setState(() {
      _isEnrolling = true;
      _isProcessingFrame = false;
      _isCapturing = false;
      _allEmbeddings = [];
      _captureFramesCount = 0;
      _captureSecondsRemaining = 20;
      _detectedFaceRect = null;
    });

    await _cameraController!.startImageStream((image) {});

    _captureTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        _captureSecondsRemaining--;
      });
      if (_captureSecondsRemaining <= 0) {
        timer.cancel();
        _finishEnrollment();
      }
    });

    // CORRECTION: Fréquence réduite pour éviter les conflits de capture
    _frameProcessingTimer = Timer.periodic(Duration(milliseconds: 800), (timer) {
      _processCurrentFrame();
    });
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
                    child: FadeTransition(
                      opacity: _fadeAnimation,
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
                ),
              ],
            ),
          ),
          if (_isEnrolling && !_isCompleted) _buildTransparentLoadingOverlay(),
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
      ],
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'Enrôlement Biométrique',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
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
              child: CameraPreview(_cameraController!),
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
            if (_isEnrolling)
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
                      "Positionnez votre visage au centre",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Tournez légèrement la tête pour capturer différents angles",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    if (_isEnrolling) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: (20 - _captureSecondsRemaining) / 20,
                        backgroundColor: Colors.grey[800],
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00C853)),
                        minHeight: 8,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "$_captureFramesCount captures effectuées",
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF00C853),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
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
                Expanded(
                  child: Text(
                    'Enrôlement - ${widget.studentName}',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Matricule', widget.matricule),
            const SizedBox(height: 24),
            Text(
              'Instructions',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Positionnez votre visage dans un endroit bien éclairé.',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isCompleted || _isEnrolling ? null : _startEnrollment,
                icon: Icon(_isCompleted ? Icons.check_circle : Icons.camera_alt),
                label: Text(_isCompleted ? 'Terminé' : 'Démarrer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isCompleted ? const Color(0xFF00C853) : const Color(0xFF1E3A8A),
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

  Widget _buildInfoRow(String label, String value) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: Colors.grey[400],
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              color: Color(0xFF00C853),
              strokeWidth: 4,
            ),
            const SizedBox(height: 16),
            Text(
              "Traitement des données faciales...",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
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

class _ScannerEffectPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ScannerEffectPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scanPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final scanY = size.height * progress;

    canvas.drawLine(
      Offset(0, scanY),
      Offset(size.width, scanY),
      scanPaint,
    );

    final glowPaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    canvas.drawLine(
      Offset(0, scanY),
      Offset(size.width, scanY),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(_ScannerEffectPainter oldDelegate) => oldDelegate.progress != progress;
}

class CircleProgressPainter extends CustomPainter {
  final double progress;
  final Color color;

  CircleProgressPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}