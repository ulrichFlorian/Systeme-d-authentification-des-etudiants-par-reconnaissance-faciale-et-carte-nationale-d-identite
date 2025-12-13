import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image/image.dart' as img;
import 'dart:ui';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:async';
import 'dart:io';
import 'package:google_fonts/google_fonts.dart';
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/students/student_detail_screen.dart';
import 'package:zauthentik/src/utils/common_widgets.dart';
import 'package:google_ml_kit/google_ml_kit.dart';

const String geminiApiKey = 'AIzaSyDwtNrDZ6UDRsd3lC0QmKqn9lVrx-W7d_8';

// Énumération pour les phases d'enrôlement améliorées
enum EnrollmentPhase { 
  initial, 
  rectoScan, 
  rectoCapture,
  rectoProcessing,
  versoScan, 
  versoCapture,
  versoProcessing,
  processing, 
  completed, 
  success 
}

class StudentNumerisationCardScreen extends StatefulWidget {
  final String studentId;
  final String studentNom;
  final String studentPrenom;
  final String matricule;
  final Function(bool)? onEnrollmentComplete;

  const StudentNumerisationCardScreen({
    super.key,
    required this.studentId,
    required this.studentNom,
    required this.studentPrenom,
    required this.matricule,
    this.onEnrollmentComplete,
  });

  @override
  State<StudentNumerisationCardScreen> createState() => _StudentNumerisationCardScreenState();
}

class _StudentNumerisationCardScreenState extends State<StudentNumerisationCardScreen> 
    with TickerProviderStateMixin {
  
  // États de l'enrôlement
  EnrollmentPhase _currentPhase = EnrollmentPhase.initial;
  bool _isLoading = false;
  String _statusMessage = 'Préparez votre carte d\'identité pour commencer';
  bool _isProcessing = false;
  
  // Données extraites
  String? _extractedNom;
  String? _extractedPrenom;
  String? _cardNumber;
  Map<String, dynamic>? _cniData;
  
  // Images capturées
  Uint8List? _rectoImageData;
  Uint8List? _versoImageData;
  
  // Camera et contrôleurs
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  
  // Services et modèles
  late FaceDetector _faceDetector;
  
  // Animations améliorées
  late AnimationController _animationController;
  late AnimationController _progressController;
  late AnimationController _scanController;
  late AnimationController _frameController;
  late AnimationController _pulseController;
  late AnimationController _shimmerController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _frameAnimation;
  late Animation<double> _pulseAnimation;

  // Contrôle des états asynchrones
  Timer? _delayTimer;
  Timer? _captureTimer;
  bool _isDisposed = false;
  bool _isNavigating = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _initializeDependencies();
    _initializeAnimations();
    _initializeCamera();
  }

  void _initializeDependencies() {
    _faceDetector = FaceDetector(options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,  // Mode précis pour la qualité
      enableLandmarks: false,         // Pas de landmarks pour la vitesse
      enableClassification: false, // Pas de classification pour la vitesse
      minFaceSize: 0.05,  // CORRECTION: Seuil relatif de 5% au lieu de pixels absolus
      enableContours: false,  // Pas de contours pour la vitesse
      enableTracking: true,   // Tracking activé pour la stabilité
    ));
    
    // Modèle optimisé pour extraction nom/prénom
    
    // Modèle ultra-précis pour numéro à 9 chiffres
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _scanController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    _frameController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );

    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _animationController, 
      curve: Curves.easeInOutCubic
    );

    _frameAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _frameController,
      curve: Curves.elasticOut,
    ));

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    
    _animationController.forward();
    _pulseController.repeat(reverse: true);
    _shimmerController.repeat();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.high,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );
        
        await _cameraController!.initialize();
        
        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
      }
    } catch (e) {
      debugPrint('Erreur initialisation caméra: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _delayTimer?.cancel();
    _captureTimer?.cancel();
    
    // Libération des ressources caméra
    _cameraController?.dispose();
    
    // Animations
    try {
      _animationController.dispose();
      _progressController.dispose();
      _scanController.dispose();
      _frameController.dispose();
      _pulseController.dispose();
      _shimmerController.dispose();
    } catch (e) {
      debugPrint('Erreur dispose animations: $e');
    }
    
    // Face detector
    try {
      _faceDetector.close();
    } catch (e) {
      debugPrint('Erreur fermeture face detector: $e');
    }
    
    super.dispose();
  }

  // Prétraitement d'image ultra-optimisé

  // Capture photo avec feedback visuel
  Future<void> _capturePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized || _isCapturing) {
      return;
    }

    try {
      _isCapturing = true;
      
      // Animation de capture
      _frameController.forward().then((_) {
        _frameController.reverse();
      });

      final XFile photo = await _cameraController!.takePicture();
      final bytes = await photo.readAsBytes();

      if (_currentPhase == EnrollmentPhase.rectoCapture) {
        _rectoImageData = bytes;
        _safeSetState(() {
          _currentPhase = EnrollmentPhase.rectoProcessing;
          _statusMessage = 'Analyse des informations...';
        });
        await _processRectoImage();
      } else if (_currentPhase == EnrollmentPhase.versoCapture) {
        _versoImageData = bytes;
        _safeSetState(() {
          _currentPhase = EnrollmentPhase.versoProcessing;
          _statusMessage = 'Extraction du numéro...';
        });
        await _processVersoImage();
      }

    } catch (e) {
      _showError('Erreur capture: $e');
    } finally {
      _isCapturing = false;
    }
  }

  // Extraction OCR locale du nom/prénom (recto) - version robuste
  Future<Map<String, String>> _extractRectoNamePrenomWithOcr(Uint8List imageBytes) async {
    final image = img.decodeImage(imageBytes);
    if (image == null) throw Exception('Image recto invalide');
    // Crop sur la zone texte (gauche)
    final cropRect = math.Rectangle(
      image.width * 0.05,
      image.height * 0.15,
      image.width * 0.50,
      image.height * 0.7,
    );
    final cropped = img.copyCrop(
      image,
      x: cropRect.left.toInt(),
      y: cropRect.top.toInt(),
      width: cropRect.width.toInt(),
      height: cropRect.height.toInt(),
    );
    final processed = img.adjustColor(cropped, contrast: 1.2, brightness: 1.1, saturation: 0.8);
    final jpg = Uint8List.fromList(img.encodeJpg(processed, quality: 90));
    final inputImage = InputImage.fromFilePath((await _saveTempImage(jpg)).path);
    final textRecognizer = GoogleMlKit.vision.textRecognizer();
    final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
    await textRecognizer.close();
    final lines = recognizedText.text.split('\n').map((l) => l.trim()).toList();
    print('OCR recto brut: ${lines.join(' | ')}');
    String? nom;
    String? prenom;
    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].toUpperCase();
      if ((l.contains('NOM') && !l.contains('PRÉNOM')) || l.contains('NOM/SURNAME')) {
        // Prendre la ligne suivante si elle existe et n'est pas vide
        if (i + 1 < lines.length && lines[i + 1].isNotEmpty) {
          nom = lines[i + 1].trim();
        }
      }
      if (l.contains('PRÉNOM') || l.contains('PRÉNOMS/GIVEN NAMES')) {
        if (i + 1 < lines.length && lines[i + 1].isNotEmpty) {
          prenom = lines[i + 1].trim();
        }
      }
    }
    if (nom == null || nom.isEmpty) throw Exception('NOM non détecté');
    if (prenom == null || prenom.isEmpty) throw Exception('PRENOM non détecté');
    // Formatage
    nom = _normalizeString(nom);
    prenom = _formatPrenom(prenom);
    return {'nom': nom, 'prenom': prenom};
  }

  // Traitement recto optimisé (OCR local)
  Future<void> _processRectoImage() async {
    if (_rectoImageData == null) return;
    try {
      _safeSetState(() {
        _isProcessing = true;
        _statusMessage = 'Lecture des informations personnelles...';
      });
      final extractedData = await _extractRectoNamePrenomWithOcr(_rectoImageData!);
      if (!mounted || _isDisposed) return;
      _safeSetState(() {
        _extractedNom = extractedData['nom'];
        _extractedPrenom = extractedData['prenom'];
        _statusMessage = 'Informations extraites';
        _isProcessing = false;
      });
      await _authenticateWithFirebase();
    } catch (e) {
      _showError('Erreur traitement recto: $e');
      _safeSetState(() {
        _currentPhase = EnrollmentPhase.rectoScan;
        _statusMessage = 'Erreur - Veuillez repositionner la carte';
        _isProcessing = false;
      });
    }
  }

  // Traitement verso ultra-précis (OCR local)
  Future<void> _processVersoImage() async {
    if (_versoImageData == null) return;
    try {
      _safeSetState(() {
        _isProcessing = true;
        _statusMessage = 'Lecture du numéro d\'identification...';
      });
      // Prétraitement (crop, contraste)
      final image = img.decodeImage(_versoImageData!);
      if (image == null) throw Exception('Image verso invalide');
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
      _cardNumber = matches.isNotEmpty ? matches.first.group(0) : null;
      if (_cardNumber == null) {
        throw Exception('Numéro 9 chiffres non détecté');
      }
      if (!mounted || _isDisposed) return;
      _safeSetState(() {
        _statusMessage = 'Extraction terminée avec succès';
        _currentPhase = EnrollmentPhase.completed;
        _isLoading = false;
        _isProcessing = false;
      });
    } catch (e) {
      _showError('Erreur extraction numéro: $e');
      _safeSetState(() {
        _currentPhase = EnrollmentPhase.versoScan;
        _statusMessage = 'Erreur - Veuillez repositionner le verso';
        _isProcessing = false;
      });
    }
  }

  Future<File> _saveTempImage(Uint8List bytes) async {
    final file = File('${Directory.systemTemp.path}/cni_ocr_temp.jpg');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> _authenticateWithFirebase() async {
    if (!mounted || _isDisposed) return;
    
    _safeSetState(() {
      _currentPhase = EnrollmentPhase.processing;
      _statusMessage = 'Vérification des informations...';
    });

    try {
      final doc = await FirebaseFirestore.instance
          .collection('ETUDIANTS')
          .doc(widget.studentId)
          .get();

      if (!mounted || _isDisposed) return;

      if (!doc.exists) throw Exception('Étudiant non trouvé');

      final studentData = doc.data()!;
      final storedNom = _normalizeString(studentData['NOM']?.toString());
      final storedPrenom = _normalizeString(studentData['PRENOM']?.toString());
      final extractedNom = _normalizeString(_extractedNom ?? '');
      final extractedPrenom = _normalizeString(_extractedPrenom ?? '');

      // Debug logs
      print('🔍 Comparaison des données:');
      print('  Stored NOM: "$storedNom"');
      print('  Extracted NOM: "$extractedNom"');
      print('  Stored PRENOM: "$storedPrenom"');
      print('  Extracted PRENOM: "$extractedPrenom"');

      if (storedNom != extractedNom || storedPrenom != extractedPrenom) {
        print('❌ Échec de la comparaison');
        throw Exception('Informations incorrectes - Vérifiez la carte');
      }

      print('✅ Comparaison réussie');
      _safeSetState(() {
        _statusMessage = 'Vérification réussie';
      });

      // Délai puis passage au verso
      _delayTimer?.cancel();
      _delayTimer = Timer(const Duration(seconds: 1), () {
        if (mounted && !_isDisposed && !_isNavigating) {
          _safeSetState(() {
            _currentPhase = EnrollmentPhase.versoScan;
            _statusMessage = 'Retournez votre carte d\'identité';
          });
        }
      });
      
    } catch (e) {
      _safeSetState(() {
        _statusMessage = 'Échec vérification: ${e.toString()}';
        _currentPhase = EnrollmentPhase.rectoScan;
      });
      _showError(e.toString());
    }
  }

  Future<void> _confirmAndSave() async {
    if (!mounted || _isDisposed || _isNavigating) return;
    
    _safeSetState(() {
      _currentPhase = EnrollmentPhase.processing;
      _statusMessage = 'Enregistrement des données...';
      _isLoading = true;
    });

    try {
      await _saveToFirestore();
      
      if (!mounted || _isDisposed || _isNavigating) return;
      
      _safeSetState(() {
        _currentPhase = EnrollmentPhase.success;
        _statusMessage = 'Enrôlement terminé avec succès !';
        _isLoading = false;
      });

      widget.onEnrollmentComplete?.call(true);
      AppWidgets.showSuccessSnackBar(context, 'CNI enregistrée avec succès!');
      
      await Future.delayed(const Duration(milliseconds: 1500));
      
      if (mounted && !_isNavigating) {
        _isNavigating = true;
        
        final updatedStudent = StudentModel(
          id: widget.studentId,
          matricule: widget.matricule,
          nom: widget.studentNom,
          prenom: widget.studentPrenom,
          sexe: '',
          faculte: '',
          departement: '',
          filiere: '',
          niveau: '',
          email: '',
          telephone: '',
          photoUrl: null,
          creationDate: Timestamp.now(),
          modificationDate: null,
          facialData: null,
          cniData: _cniData,
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => StudentDetailScreen(
              student: updatedStudent,
              initialTabIndex: 1,
            ),
          ),
        );
      }
      
    } catch (e) {
      if (!mounted || _isDisposed) return;
      
      _showError('Erreur enregistrement: ${e.toString()}');
      _safeSetState(() {
        _currentPhase = EnrollmentPhase.completed;
        _statusMessage = 'Erreur d\'enregistrement';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveToFirestore() async {
    try {
      final docRef = FirebaseFirestore.instance.collection('ETUDIANTS').doc(widget.studentId);
      
      _cniData = {
        'nom': _extractedNom,
        'prenom': _extractedPrenom,
        'numero_carte': _cardNumber,
        'date_extraction': FieldValue.serverTimestamp(),
        'verification_status': 'verified',
        'extraction_method': 'advanced_gemini_v2',
      };

      await docRef.update({
        'CNI_DATA': _cniData,
        'DATE_VERIFICATION_CNI': FieldValue.serverTimestamp(),
        'statut_verification_cni': 'vérifié'
      });
    } catch (e) {
      throw Exception('Erreur sauvegarde: ${e.toString()}');
    }
  }

  // Méthodes utilitaires
  void _safeSetState(VoidCallback callback) {
    if (!_isDisposed && mounted && !_isNavigating) {
      try {
        setState(callback);
      } catch (e) {
        debugPrint('Erreur setState: $e');
      }
    }
  }

  String _normalizeString(String? input) {
    if (input == null) return '';
    return input
        .toUpperCase()
        .replaceAllMapped(RegExp(r'[ÀÁÂÃÄÅàáâãäå]'), (m) => 'A')
        .replaceAllMapped(RegExp(r'[ÈÉÊËèéêë]'), (m) => 'E')
        .replaceAllMapped(RegExp(r'[ÌÍÎÏìíîï]'), (m) => 'I')
        .replaceAllMapped(RegExp(r'[ÒÓÔÕÖØòóôõöø]'), (m) => 'O')
        .replaceAllMapped(RegExp(r'[ÙÚÛÜùúûü]'), (m) => 'U')
        .replaceAll(RegExp(r'[^A-Z ]'), '')
        .trim();
  }

  String _formatPrenom(String prenom) {
    return prenom
        .split(RegExp(r'[\s-]+'))
        .map((part) => part.isNotEmpty 
            ? part[0].toUpperCase() + part.substring(1).toLowerCase()
            : '')
        .join(' ');
  }


  void _showError(String message) {
    if (mounted && !_isDisposed) {
      AppWidgets.showErrorSnackBar(context, message);
    }
  }

  String _getPhaseTitle() {
    switch (_currentPhase) {
      case EnrollmentPhase.initial:
        return 'Prêt pour l\'enrôlement';
      case EnrollmentPhase.rectoScan:
      case EnrollmentPhase.rectoCapture:
        return 'Recto de la CNI';
      case EnrollmentPhase.rectoProcessing:
        return 'Analyse du recto';
      case EnrollmentPhase.versoScan:
      case EnrollmentPhase.versoCapture:
        return 'Verso de la CNI';
      case EnrollmentPhase.versoProcessing:
        return 'Extraction du numéro';
      case EnrollmentPhase.processing:
        return 'Finalisation';
      case EnrollmentPhase.completed:
        return 'Vérification terminée';
      case EnrollmentPhase.success:
        return 'Enrôlement réussi';
    }
  }

  String _getPhaseDescription() {
    switch (_currentPhase) {
      case EnrollmentPhase.initial:
        return 'Vérifiez que votre CNI est bien visible et lisible';
      case EnrollmentPhase.rectoScan:
      case EnrollmentPhase.rectoCapture:
        return 'Positionnez le côté avec votre photo dans le cadre';
      case EnrollmentPhase.versoScan:
      case EnrollmentPhase.versoCapture:
        return 'Focalisez sur la zone en bas à droite avec le numéro à 9 chiffres';
      default:
        return _statusMessage;
    }
  }

  double _getProgressValue() {
    switch (_currentPhase) {
      case EnrollmentPhase.initial:
        return 0.0;
      case EnrollmentPhase.rectoScan:
      case EnrollmentPhase.rectoCapture:
        return 0.2;
      case EnrollmentPhase.rectoProcessing:
        return 0.35;
      case EnrollmentPhase.versoScan:
      case EnrollmentPhase.versoCapture:
        return 0.5;
      case EnrollmentPhase.versoProcessing:
        return 0.65;
      case EnrollmentPhase.processing:
        return 0.8;
      case EnrollmentPhase.completed:
        return 0.9;
      case EnrollmentPhase.success:
        return 1.0;
    }
  }

  bool _shouldShowCamera() {
    return _currentPhase == EnrollmentPhase.rectoScan ||
           _currentPhase == EnrollmentPhase.rectoCapture ||
           _currentPhase == EnrollmentPhase.versoScan ||
           _currentPhase == EnrollmentPhase.versoCapture;
  }

  // Interface utilisateur avec design moderne
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, {'success': false});
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E21),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0A0E21),
                Color(0xFF1D1E33),
                Color(0xFF0A0E21),
              ],
            ),
          ),
          child: SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  _buildModernAppBar(),
                  Expanded(
                    child: _buildMainContent(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context, {'success': false}),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enrôlement CNI',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  '${widget.studentPrenom} ${widget.studentNom}',
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF00D4AA).withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF00D4AA).withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Text(
              '${(_getProgressValue() * 100).toInt()}%',
              style: GoogleFonts.inter(
                color: const Color(0xFF00D4AA),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          _buildProgressSection(),
          const SizedBox(height: 24),
          Expanded(
            child: _shouldShowCamera() ? _buildModernCameraView() : _buildResultsView(),
          ),
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00D4AA), Color(0xFF00A8CC)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D4AA).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.credit_card_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getPhaseTitle(),
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getPhaseDescription(),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Stack(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeInOutCubic,
                  height: 6,
                  width: MediaQuery.of(context).size.width * _getProgressValue() * 0.8,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00D4AA), Color(0xFF00A8CC)],
                    ),
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00D4AA).withOpacity(0.5),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernCameraView() {
    if (!_isCameraInitialized || _cameraController == null) {
      return _buildCameraInitializingView();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Aperçu caméra
            AspectRatio(
              aspectRatio: 3/4,
              child: CameraPreview(_cameraController!),
            ),
            
            // Overlay avec design moderne
            _buildModernCameraOverlay(),
            
            // Instructions flottantes
            _buildFloatingInstructions(),
            
            // Contrôles modernes
            Positioned(
              bottom: 24,
              left: 24,
              right: 24,
              child: _buildModernControls(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraInitializingView() {
    return Container(
      height: 400,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF00D4AA).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  color: Color(0xFF00D4AA),
                  strokeWidth: 3,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Initialisation de la caméra...',
              style: GoogleFonts.inter(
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

  Widget _buildModernCameraOverlay() {
    bool isRecto = _currentPhase == EnrollmentPhase.rectoScan || _currentPhase == EnrollmentPhase.rectoCapture;
    
    return AnimatedBuilder(
      animation: Listenable.merge([_frameAnimation, _scanController, _pulseAnimation]),
      builder: (context, child) {
        return CustomPaint(
          painter: ModernCNIFramePainter(
            isRecto: isRecto,
            frameAnimation: _frameAnimation.value,
            scanAnimation: _scanController.value,
            pulseAnimation: _pulseAnimation.value,
            isCapturing: _isCapturing,
            isProcessing: _isProcessing,
          ),
          child: Container(),
        );
      },
    );
  }

  Widget _buildFloatingInstructions() {
    bool isRecto = _currentPhase == EnrollmentPhase.rectoScan || _currentPhase == EnrollmentPhase.rectoCapture;
    
    return Positioned(
      top: 24,
      left: 24,
      right: 24,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isRecto ? const Color(0xFF00D4AA) : const Color(0xFF6C5CE7),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (isRecto ? const Color(0xFF00D4AA) : const Color(0xFF6C5CE7)).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isRecto ? Icons.portrait_rounded : Icons.credit_card_rounded,
                    color: isRecto ? const Color(0xFF00D4AA) : const Color(0xFF6C5CE7),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isRecto ? 'Cadrez le recto de la CNI' : 'Cadrez le verso de la CNI',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isRecto 
                  ? 'Assurez-vous que la photo et les informations personnelles sont visibles'
                  : 'Focalisez sur la zone en bas à droite avec le numéro à 9 chiffres',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.white.withOpacity(0.8),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernControls() {
    return Row(
      children: [
        // Bouton retour
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: IconButton(
            onPressed: _currentPhase == EnrollmentPhase.rectoScan 
                ? () => _safeSetState(() => _currentPhase = EnrollmentPhase.initial)
                : () => _safeSetState(() => _currentPhase = EnrollmentPhase.rectoScan),
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          ),
        ),
        
        const Spacer(),
        
        // Bouton capture principal
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return GestureDetector(
              onTap: _isCapturing ? null : () {
                _frameController.repeat();
                _safeSetState(() {
                  if (_currentPhase == EnrollmentPhase.rectoScan) {
                    _currentPhase = EnrollmentPhase.rectoCapture;
                  } else if (_currentPhase == EnrollmentPhase.versoScan) {
                    _currentPhase = EnrollmentPhase.versoCapture;
                  }
                });
                
                _captureTimer?.cancel();
                _captureTimer = Timer(const Duration(seconds: 2), () {
                  _capturePhoto();
                  _frameController.stop();
                });
              },
              child: Transform.scale(
                scale: _isCapturing ? 0.9 : 1.0,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: _isCapturing 
                        ? const LinearGradient(colors: [Colors.red, Colors.redAccent])
                        : const LinearGradient(colors: [Color(0xFF00D4AA), Color(0xFF00A8CC)]),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isCapturing ? Colors.red : const Color(0xFF00D4AA)).withOpacity(0.4),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isCapturing ? Icons.stop_rounded : Icons.camera_alt_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
            );
          },
        ),
        
        const Spacer(),
        
        // Bouton aide
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: IconButton(
            onPressed: _showHelpDialog,
            icon: const Icon(Icons.help_outline_rounded, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsView() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          if (_extractedNom != null || _extractedPrenom != null || _cardNumber != null) ...[
            _buildExtractedDataCard(),
            const SizedBox(height: 24),
          ],
          
          if (_currentPhase == EnrollmentPhase.initial) ...[
            _buildInitialInstructions(),
            const SizedBox(height: 24),
          ],
          
          const Spacer(),
          _buildActionButton(),
        ],
      ),
    );
  }

  Widget _buildExtractedDataCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF00D4AA).withOpacity(0.1),
            const Color(0xFF00A8CC).withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF00D4AA).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF00D4AA).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF00D4AA),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Informations',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_extractedNom != null)
            _buildDataRow('Nom', _extractedNom!, Icons.person_outline_rounded),
          if (_extractedPrenom != null)
            _buildDataRow('Prénom', _extractedPrenom!, Icons.badge_outlined),
          if (_cardNumber != null)
            _buildDataRow('Numéro CNI', _cardNumber!, Icons.credit_card_outlined),
        ],
      ),
    );
  }

  Widget _buildDataRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.white.withOpacity(0.7),
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(
            '$label:',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialInstructions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prêt pour l\'enrôlement',
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Suivez les étapes pour scanner votre carte d\'identité',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: Colors.white.withOpacity(0.7),
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 24),
        _buildInstructionItem(
          icon: Icons.light_mode_rounded,
          title: 'Éclairage optimal',
          description: 'Assurez-vous d\'avoir un bon éclairage',
          color: const Color(0xFFFFD700),
        ),
        _buildInstructionItem(
          icon: Icons.visibility_rounded,
          title: 'Carte lisible',
          description: 'Tous les textes doivent être nets et visibles',
          color: const Color(0xFF00D4AA),
        ),
        _buildInstructionItem(
          icon: Icons.camera_alt_rounded,
          title: 'Stabilité',
          description: 'Maintenez la caméra stable pendant la capture',
          color: const Color(0xFF6C5CE7),
        ),
      ],
    );
  }

  Widget _buildInstructionItem({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.7),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    String buttonText = '';
    IconData buttonIcon = Icons.play_arrow_rounded;
    VoidCallback? onPressed;
    List<Color> gradientColors = [const Color(0xFF6C5CE7), const Color(0xFF74B9FF)];

    switch (_currentPhase) {
      case EnrollmentPhase.initial:
        buttonText = 'Commencer l\'enrôlement';
        buttonIcon = Icons.camera_alt_rounded;
        onPressed = () => _safeSetState(() => _currentPhase = EnrollmentPhase.rectoScan);
        gradientColors = [const Color(0xFF00D4AA), const Color(0xFF00A8CC)];
        break;
        
      case EnrollmentPhase.completed:
        buttonText = 'Confirmer et enregistrer';
        buttonIcon = Icons.save_rounded;
        onPressed = _isLoading ? null : _confirmAndSave;
        gradientColors = [const Color(0xFF00D4AA), const Color(0xFF00A8CC)];
        break;
        
      case EnrollmentPhase.success:
        return Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00D4AA), Color(0xFF00A8CC)],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00D4AA).withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Enrôlement terminé !',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
        
      default:
        return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: gradientColors[0].withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isLoading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  Icon(buttonIcon, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Text(
                  buttonText,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          margin: const EdgeInsets.symmetric(horizontal: 32),
          decoration: BoxDecoration(
            color: const Color(0xFF1D1E33),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF00D4AA).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    color: Color(0xFF00D4AA),
                    strokeWidth: 3,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _statusMessage,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1E33),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF6C5CE7).withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.help_outline_rounded,
                color: Color(0xFF6C5CE7),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Guide d\'utilisation',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHelpSection(
                'RECTO (Étape 1)',
                'Positionnez le côté avec votre photo. Les textes NOM et PRÉNOMS doivent être parfaitement visibles.',
                Icons.portrait_rounded,
                const Color(0xFF00D4AA),
              ),
              const SizedBox(height: 20),
              _buildHelpSection(
                'VERSO (Étape 2)',
                'Retournez la carte. Le numéro à 9 chiffres en bas à droite doit être dans le cadre.',
                Icons.credit_card_rounded,
                const Color(0xFF6C5CE7),
              ),
              const SizedBox(height: 20),
              _buildHelpSection(
                'Conseils pratiques',
                '• Éclairage uniforme et suffisant\n• Éviter les reflets sur la carte\n• Maintenir la carte bien droite\n• Attendre la fin du compte à rebours',
                Icons.tips_and_updates_rounded,
                const Color(0xFFFFD700),
              ),
            ],
          ),
        ),
        actions: [
          Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6C5CE7), Color(0xFF74B9FF)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(12),
                child: Center(
                  child: Text(
                    'Compris',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpSection(String title, String content, IconData icon, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                content,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Painter moderne pour le cadrage CNI
class ModernCNIFramePainter extends CustomPainter {
  final bool isRecto;
  final double frameAnimation;
  final double scanAnimation;
  final double pulseAnimation;
  final bool isCapturing;
  final bool isProcessing;

  ModernCNIFramePainter({
    required this.isRecto,
    required this.frameAnimation,
    required this.scanAnimation,
    required this.pulseAnimation,
    required this.isCapturing,
    required this.isProcessing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Vérifications de sécurité
    if (size.width <= 0 || size.height <= 0) return;
    
    // Couleurs selon le mode
    final primaryColor = isRecto ? const Color(0xFF00D4AA) : const Color(0xFF6C5CE7);
    final secondaryColor = isRecto ? const Color(0xFF00A8CC) : const Color(0xFF74B9FF);

    // Dimensions du cadre CNI (format standard)
    const aspectRatio = 85.6 / 53.98; // Format ISO/IEC 7810 ID-1
    final frameWidth = size.width * 0.85;
    final frameHeight = frameWidth / aspectRatio;
    
    // Vérifications de sécurité pour les dimensions
    if (frameWidth <= 0 || frameHeight <= 0) return;
    
    final frameLeft = (size.width - frameWidth) / 2;
    final frameTop = (size.height - frameHeight) / 2;

    // Vérifications de sécurité pour les positions
    if (frameLeft < 0 || frameTop < 0 || 
        frameLeft + frameWidth > size.width || 
        frameTop + frameHeight > size.height) return;

    // Overlay sombre
    final overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.6);
    
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    
    final framePath = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(frameLeft, frameTop, frameWidth, frameHeight),
        const Radius.circular(12),
      ));
    
    final finalPath = Path.combine(PathOperation.difference, overlayPath, framePath);
    canvas.drawPath(finalPath, overlayPaint);

    // Cadre principal avec gradient
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    if (isCapturing) {
      framePaint.color = Colors.red.withOpacity(0.8 + 0.2 * frameAnimation);
    } else if (isProcessing) {
      framePaint.color = Colors.orange.withOpacity(0.8 + 0.2 * frameAnimation);
    } else {
      framePaint.shader = LinearGradient(
        colors: [primaryColor, secondaryColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(frameLeft, frameTop, frameWidth, frameHeight));
    }

    // Rectangle principal
    final rect = Rect.fromLTWH(frameLeft, frameTop, frameWidth, frameHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      framePaint,
    );

    // Coins animés avec effet néon
    _drawAnimatedCorners(canvas, rect, frameAnimation, primaryColor);

    // Zone d'intérêt spécifique
    if (isRecto) {
      _drawRectoTargetZones(canvas, rect, primaryColor);
    } else {
      _drawVersoTargetZone(canvas, rect, primaryColor);
    }

    // Ligne de scan pendant la capture
    if (isCapturing) {
      _drawModernScanLine(canvas, rect, scanAnimation);
    }

    // Indicateur de traitement
    if (isProcessing) {
      _drawProcessingIndicator(canvas, size);
    }

    // Effet de respiration du cadre
    if (!isCapturing && !isProcessing) {
      _drawBreathingEffect(canvas, rect, pulseAnimation, primaryColor);
    }
  }

  void _drawAnimatedCorners(Canvas canvas, Rect rect, double animation, Color color) {
    final cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..color = color.withOpacity(0.9)
      ..strokeCap = StrokeCap.round;

    final cornerLength = 30.0 * (0.8 + 0.4 * animation);
    final offset = 8.0;

    // Coins avec effet glow
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..color = color.withOpacity(0.3)
      ..strokeCap = StrokeCap.round;

    // Coin supérieur gauche
    canvas.drawLine(
      Offset(rect.left - offset, rect.top + cornerLength),
      Offset(rect.left - offset, rect.top - offset),
      glowPaint,
    );
    canvas.drawLine(
      Offset(rect.left - offset, rect.top - offset),
      Offset(rect.left + cornerLength, rect.top - offset),
      glowPaint,
    );
    
    canvas.drawLine(
      Offset(rect.left - offset, rect.top + cornerLength),
      Offset(rect.left - offset, rect.top - offset),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.left - offset, rect.top - offset),
      Offset(rect.left + cornerLength, rect.top - offset),
      cornerPaint,
    );

    // Coin supérieur droit
    canvas.drawLine(
      Offset(rect.right - cornerLength, rect.top - offset),
      Offset(rect.right + offset, rect.top - offset),
      glowPaint,
    );
    canvas.drawLine(
      Offset(rect.right + offset, rect.top - offset),
      Offset(rect.right + offset, rect.top + cornerLength),
      glowPaint,
    );
    
    canvas.drawLine(
      Offset(rect.right - cornerLength, rect.top - offset),
      Offset(rect.right + offset, rect.top - offset),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.right + offset, rect.top - offset),
      Offset(rect.right + offset, rect.top + cornerLength),
      cornerPaint,
    );

    // Coin inférieur gauche
    canvas.drawLine(
      Offset(rect.left - offset, rect.bottom - cornerLength),
      Offset(rect.left - offset, rect.bottom + offset),
      glowPaint,
    );
    canvas.drawLine(
      Offset(rect.left - offset, rect.bottom + offset),
      Offset(rect.left + cornerLength, rect.bottom + offset),
      glowPaint,
    );
    
    canvas.drawLine(
      Offset(rect.left - offset, rect.bottom - cornerLength),
      Offset(rect.left - offset, rect.bottom + offset),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.left - offset, rect.bottom + offset),
      Offset(rect.left + cornerLength, rect.bottom + offset),
      cornerPaint,
    );

    // Coin inférieur droit
    canvas.drawLine(
      Offset(rect.right - cornerLength, rect.bottom + offset),
      Offset(rect.right + offset, rect.bottom + offset),
      glowPaint,
    );
    canvas.drawLine(
      Offset(rect.right + offset, rect.bottom + offset),
      Offset(rect.right + offset, rect.bottom - cornerLength),
      glowPaint,
    );
    
    canvas.drawLine(
      Offset(rect.right - cornerLength, rect.bottom + offset),
      Offset(rect.right + offset, rect.bottom + offset),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.right + offset, rect.bottom + offset),
      Offset(rect.right + offset, rect.bottom - cornerLength),
      cornerPaint,
    );
  }

  void _drawRectoTargetZones(Canvas canvas, Rect rect, Color color) {
    // Zone photo (DROITE)
    final photoZone = Rect.fromLTWH(
      rect.left + rect.width * 0.60,
      rect.top + rect.height * 0.25,
      rect.width * 0.35,
      rect.height * 0.6,
    );

    // Zone texte (GAUCHE)
    final textZone = Rect.fromLTWH(
      rect.left + rect.width * 0.05,
      rect.top + rect.height * 0.15,
      rect.width * 0.50,
      rect.height * 0.7,
    );

    final zonePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = color.withOpacity(0.6);

    canvas.drawRRect(
      RRect.fromRectAndRadius(photoZone, const Radius.circular(8)),
      zonePaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(textZone, const Radius.circular(8)),
      zonePaint,
    );

    // Labels
    _drawZoneLabel(canvas, photoZone, 'PHOTO', color);
    _drawZoneLabel(canvas, textZone, 'INFOS', color);
  }

  void _drawVersoTargetZone(Canvas canvas, Rect rect, Color color) {
    // Zone numéro (bas droite)
    final numberZone = Rect.fromLTWH(
      rect.left + rect.width * 0.55,
      rect.top + rect.height * 0.7,
      rect.width * 0.4,
      rect.height * 0.25,
    );

    final zonePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = color.withOpacity(0.8);

    canvas.drawRRect(
      RRect.fromRectAndRadius(numberZone, const Radius.circular(8)),
      zonePaint,
    );

    // Effet de mise en surbrillance
    final highlightPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withOpacity(0.1);

    canvas.drawRRect(
      RRect.fromRectAndRadius(numberZone, const Radius.circular(8)),
      highlightPaint,
    );

    _drawZoneLabel(canvas, numberZone, 'NUMÉRO', color);
  }

  void _drawZoneLabel(Canvas canvas, Rect zone, String label, Color color) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    
    final labelX = zone.left + (zone.width - textPainter.width) / 2;
    final labelY = zone.top - 20;

    // Background du label
    final labelBg = Paint()
      ..color = Colors.black.withOpacity(0.7);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          labelX - 4,
          labelY - 2,
          textPainter.width + 8,
          textPainter.height + 4,
        ),
        const Radius.circular(4),
      ),
      labelBg,
    );

    textPainter.paint(canvas, Offset(labelX, labelY));
  }

  void _drawModernScanLine(Canvas canvas, Rect rect, double animation) {
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          Colors.red.withOpacity(0.8),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(rect.left, rect.top, rect.width, 4));

    final scanY = rect.top + (rect.height * animation);
    
    canvas.drawRect(
      Rect.fromLTWH(rect.left, scanY - 2, rect.width, 4),
      scanPaint,
    );

    // Effet de particules
    final particlePaint = Paint()
      ..color = Colors.red.withOpacity(0.6);

    for (int i = 0; i < 5; i++) {
      final x = rect.left + (rect.width / 4) * i;
      canvas.drawCircle(
        Offset(x, scanY),
        2.0 * (1.0 - animation),
        particlePaint,
      );
    }
  }

  void _drawBreathingEffect(Canvas canvas, Rect rect, double pulse, Color color) {
    final breathPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = color.withOpacity(0.3 * pulse);

    final expansion = 8.0 * pulse;
    final expandedRect = Rect.fromLTWH(
      rect.left - expansion,
      rect.top - expansion,
      rect.width + (expansion * 2),
      rect.height + (expansion * 2),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(expandedRect, const Radius.circular(16)),
      breathPaint,
    );
  }

  void _drawProcessingIndicator(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    
    // Background circulaire
    final bgPaint = Paint()
      ..color = Colors.black.withOpacity(0.8)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 50, bgPaint);

    // Cercle de progression
    final progressPaint = Paint()
      ..color = Colors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, 35, progressPaint);

    // Texte
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'Analyse...',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy + 60,
      ),
    );
  }

  @override
  bool shouldRepaint(ModernCNIFramePainter oldDelegate) {
    return oldDelegate.frameAnimation != frameAnimation ||
           oldDelegate.scanAnimation != scanAnimation ||
           oldDelegate.pulseAnimation != pulseAnimation ||
           oldDelegate.isCapturing != isCapturing ||
           oldDelegate.isProcessing != isProcessing ||
           oldDelegate.isRecto != isRecto;
  }
}