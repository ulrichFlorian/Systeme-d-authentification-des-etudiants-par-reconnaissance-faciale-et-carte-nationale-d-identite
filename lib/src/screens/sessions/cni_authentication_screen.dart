import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zauthentik/src/services/cni_authentication_service.dart';
import 'package:zauthentik/src/utils/common_widgets.dart';

/// Écran d'authentification CNI ultra-rapide avec design moderne
class CNIAuthenticationScreen extends StatefulWidget {
  final Function(String)? onAuthenticationComplete;

  const CNIAuthenticationScreen({
    Key? key,
    this.onAuthenticationComplete,
  }) : super(key: key);

  @override
  State<CNIAuthenticationScreen> createState() => _CNIAuthenticationScreenState();
}

class _CNIAuthenticationScreenState extends State<CNIAuthenticationScreen>
    with TickerProviderStateMixin {
  
  final CNIAuthenticationService _cniService = CNIAuthenticationService();
  
  // Camera et contrôleurs
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  
  // États de l'interface
  bool _isProcessing = false;
  bool _isSessionActive = false;
  bool _isCapturing = false;
  String _statusMessage = 'Vérification de la session...';
  
  // Animations modernes
  late AnimationController _animationController;
  late AnimationController _scanController;
  late AnimationController _frameController;
  late AnimationController _pulseController;
  late AnimationController _breathingController;
  late Animation<double> _frameAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _breathingAnimation;

  // Timers pour optimisation
  Timer? _captureTimer;
  Timer? _sessionCheckTimer;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeCamera();
    _checkSessionStatus();
    
    // Vérification périodique de la session
    _sessionCheckTimer = Timer.periodic(
      const Duration(seconds: 30), 
      (timer) => _checkSessionStatus(),
    );
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    
    _scanController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    _frameController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _breathingController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );
    
    _frameAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _frameController, curve: Curves.elasticOut),
    );

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _breathingAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOut),
    );
    
    _animationController.forward();
    _pulseController.repeat(reverse: true);
    _breathingController.repeat(reverse: true);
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
      if (mounted) {
        setState(() {
        });
      }
    }
  }

  @override
  void dispose() {
    _captureTimer?.cancel();
    _sessionCheckTimer?.cancel();
    _cameraController?.dispose();
    
    _animationController.dispose();
    _scanController.dispose();
    _frameController.dispose();
    _pulseController.dispose();
    _breathingController.dispose();
    
    // Retourner un résultat pour indiquer qu'une authentification a eu lieu
    if (mounted && widget.onAuthenticationComplete != null) {
      Navigator.of(context).pop(true);
    }
    
    super.dispose();
  }

  /// Vérifie le statut de la session active
  Future<void> _checkSessionStatus() async {
    if (!mounted) return;
    
    try {
      final isActive = await _cniService.isSessionActive();
      
      if (mounted) {
        setState(() {
          _isSessionActive = isActive;
          _statusMessage = isActive 
              ? 'Session active - Prêt pour scan rapide'
              : 'Aucune session active détectée';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Vérification échouée';
        });
      }
    }
  }

  /// Capture automatique optimisée
  Future<void> _startQuickCapture() async {
    if (!_isSessionActive || _isProcessing || _isCapturing) {
      AppWidgets.showErrorSnackBar(context, 'Session inactive ou traitement en cours');
      return;
    }

    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      AppWidgets.showErrorSnackBar(context, 'Caméra non disponible');
      return;
    }

    setState(() {
      _isCapturing = true;
      _statusMessage = 'Positionnez le verso dans le cadre...';
    });

    // Animations de capture
    _frameController.forward();
    _scanController.repeat();

    // Capture automatique après 2 secondes
    _captureTimer?.cancel();
    _captureTimer = Timer(const Duration(seconds: 2), () async {
      if (mounted && _isCapturing) {
        await _performCapture();
      }
    });
  }

  /// Exécute la capture et traitement
  Future<void> _performCapture() async {
    try {
      if (!_cameraController!.value.isInitialized) return;
      
      setState(() {
        _isProcessing = true;
        _isCapturing = false;
        _statusMessage = 'Analyse en cours...';
      });

      // Capture photo
      final XFile image = await _cameraController!.takePicture();
      final bytes = await image.readAsBytes();

      // Arrêter les animations
      _scanController.stop();
      _frameController.reverse();

      // Authentification
      final result = await _cniService.authenticateWithCNI(bytes);
      
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });

        if (result['success'] == true) {
          _showSuccessDialog(result);
        } else {
          _showErrorDialog(result);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _isCapturing = false;
          _statusMessage = 'Erreur - Réessayez';
        });
        
        _scanController.stop();
        _frameController.reverse();
        
        AppWidgets.showErrorSnackBar(context, 'Erreur: $e');
      }
    }
  }

  /// Arrête la capture en cours
  void _cancelCapture() {
    _captureTimer?.cancel();
    _scanController.stop();
    _frameController.reverse();
    
    setState(() {
      _isCapturing = false;
      _isProcessing = false;
      _statusMessage = _isSessionActive 
          ? 'Prêt pour scan rapide' 
          : 'Aucune session active';
    });
  }

  /// Dialogue de succès moderne avec option de continuer
  void _showSuccessDialog(Map<String, dynamic> result) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icône de succès animée
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4AA).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: Color(0xFF00D4AA),
                    size: 50,
                  ),
                ),
                const SizedBox(height: 20),
                
                // Titre
                Text(
                  'Authentification Réussie !',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                
                // Détails de l'étudiant
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF00D4AA).withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      _buildResultRow('Étudiant', result['studentName'] ?? 'N/A', Icons.person),
                      const SizedBox(height: 8),
                      _buildResultRow('Matricule', result['matricule'] ?? 'N/A', Icons.badge),
                      const SizedBox(height: 8),
                      _buildResultRow('Heure', _formatTime(result['timestamp']), Icons.access_time),
                      const SizedBox(height: 8),
                      _buildResultRow('Performance', result['performance'] ?? 'N/A', Icons.speed),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Boutons d'action
                Row(
                  children: [
                    // Bouton pour continuer (nouveau scan)
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          _resetForNextScan();
                          // Démarrer automatiquement le prochain scan après 1 seconde
                          Timer(const Duration(seconds: 1), () {
                            if (mounted && _isSessionActive) {
                              _startQuickCapture();
                            }
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00D4AA),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Continuer',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    // Bouton pour terminer
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).pop(true); // Retour avec succès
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
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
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
      },
    );
  }

  /// Dialogue d'erreur moderne avec option de réessayer
  void _showErrorDialog(Map<String, dynamic> result) {
    String errorMessage = result['message'] ?? 'Erreur inconnue';
    String errorType = result['error'] ?? 'UNKNOWN_ERROR';
    
    // Messages personnalisés et distincts
    switch (errorType) {
      case 'NO_ACTIVE_SESSION':
        errorMessage = 'Aucune session d\'examen active.';
        break;
      case 'STUDENT_NOT_FOUND':
        errorMessage = 'Aucun étudiant trouvé avec ce numéro de carte.';
        break;
      case 'STUDENT_NOT_ELIGIBLE':
        errorMessage = 'Cet étudiant n\'est pas éligible pour cette session.';
        break;
      case 'ALREADY_PRESENT':
        errorMessage = 'Cet étudiant est déjà marqué présent.';
        break;
      case 'CARD_NUMBER_NOT_FOUND':
        errorMessage = 'Numéro de carte non détecté. Veuillez repositionner la carte.';
        break;
      case 'FACE_NOT_DETECTED':
        errorMessage = 'Visage non détecté ou flou. Veuillez repositionner.';
        break;
      case 'BLURRY_IMAGE':
        errorMessage = 'Image floue. Veuillez stabiliser la carte.';
        break;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icône d'erreur
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 50,
                  ),
                ),
                const SizedBox(height: 20),
                
                // Titre
                Text(
                  'Authentification Échouée',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                
                // Message d'erreur
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Text(
                    errorMessage,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                
                // Boutons d'action
                Row(
                  children: [
                    // Bouton pour réessayer
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          _resetForNextScan();
                          // Démarrer automatiquement le prochain scan après 1 seconde
                          Timer(const Duration(seconds: 1), () {
                            if (mounted && _isSessionActive) {
                              _startQuickCapture();
                            }
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00D4AA),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Réessayer',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    
                    // Bouton pour annuler
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).pop(false); // Retour sans succès
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[700],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Annuler',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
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
      },
    );
  }

  Widget _buildResultRow(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF00D4AA),
          size: 20,
        ),
        const SizedBox(width: 12),
        Text(
          '$label:',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  /// Réinitialise pour le prochain scan
  void _resetForNextScan() {
    setState(() {
      _statusMessage = _isSessionActive 
          ? 'Prêt pour scan rapide' 
          : 'Aucune session active';
    });
  }

  /// Formate l'heure
  String _formatTime(DateTime? timestamp) {
    if (timestamp == null) return 'N/A';
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(parent: _animationController, curve: Curves.easeInOutCubic),
            ),
            child: Column(
              children: [
                _buildModernAppBar(),
                Expanded(
                  child: _isCameraInitialized ? _buildCameraInterface() : _buildLoadingView(),
                ),
              ],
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
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Scan CNI Rapide',
                  style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'Authentification instantanée',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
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
              icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
              onPressed: _checkSessionStatus,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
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

  Widget _buildCameraInterface() {
    return Column(
      children: [
        // Statut de session moderne
        _buildModernSessionStatus(),
        
        // Interface caméra
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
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
                    
                    // Overlay moderne
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _frameAnimation, 
                        _scanController, 
                        _breathingAnimation
                      ]),
                      builder: (context, child) {
                        return CustomPaint(
                          painter: ModernAuthFramePainter(
                            frameAnimation: _frameAnimation.value,
                            scanAnimation: _scanController.value,
                            breathingAnimation: _breathingAnimation.value,
                            isCapturing: _isCapturing,
                            isProcessing: _isProcessing,
                          ),
                          child: Container(),
                        );
                      },
                    ),
                    
                    // Instructions flottantes
                    if (!_isProcessing) _buildFloatingInstructions(),
                    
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
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernSessionStatus() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isSessionActive 
              ? [
                  const Color(0xFF00D4AA).withOpacity(0.1),
                  const Color(0xFF00A8CC).withOpacity(0.1),
                ]
              : [
                  const Color(0xFFFF6B6B).withOpacity(0.1),
                  const Color(0xFFFF5722).withOpacity(0.1),
                ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isSessionActive 
              ? const Color(0xFF00D4AA).withOpacity(0.3)
              : const Color(0xFFFF6B6B).withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (_isSessionActive ? const Color(0xFF00D4AA) : const Color(0xFFFF6B6B)).withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _isSessionActive ? _pulseAnimation.value : 1.0,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isSessionActive 
                          ? [const Color(0xFF00D4AA), const Color(0xFF00A8CC)]
                          : [const Color(0xFFFF6B6B), const Color(0xFFFF5722)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isSessionActive ? const Color(0xFF00D4AA) : const Color(0xFFFF6B6B)).withOpacity(0.4),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isSessionActive ? Icons.radio_button_checked_rounded : Icons.error_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSessionActive ? 'Session active' : 'Session inactive',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _statusMessage,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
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

  Widget _buildFloatingInstructions() {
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
            color: const Color(0xFF6C5CE7).withOpacity(0.5),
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF6C5CE7).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.credit_card_rounded,
                color: Color(0xFF6C5CE7),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isCapturing 
                        ? 'Maintenir la position...'
                        : 'Verso CNI - Zone numéro',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  if (!_isCapturing) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Focalisez sur la zone en bas à droite avec le numéro à 9 chiffres',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ],
                ],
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
        // Bouton annuler (si en cours)
        if (_isCapturing) ...[
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B6B), Color(0xFFFF5722)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF6B6B).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _cancelCapture,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cancel_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Annuler',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        
        const Spacer(),
        
        // Bouton principal
        if (!_isCapturing && !_isProcessing) ...[
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _isSessionActive ? _pulseAnimation.value : 1.0,
                child: GestureDetector(
                  onTap: _isSessionActive ? _startQuickCapture : null,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: _isSessionActive 
                          ? const LinearGradient(
                              colors: [Color(0xFF00D4AA), Color(0xFF00A8CC)],
                            )
                          : LinearGradient(
                              colors: [Colors.grey[600]!, Colors.grey[700]!],
                            ),
                      shape: BoxShape.circle,
                      boxShadow: _isSessionActive ? [
                        BoxShadow(
                          color: const Color(0xFF00D4AA).withOpacity(0.4),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ] : null,
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
        
        // Indicateur de traitement
        if (_isProcessing) ...[
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.orange, Colors.deepOrange],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Analyse',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
        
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
            onPressed: () => _showHelpDialog(),
            icon: const Icon(Icons.help_outline_rounded, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1D1E33),
                Color(0xFF0A0E21),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF6C5CE7).withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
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
              const SizedBox(height: 20),
              
              _buildHelpItem(
                'Session active requise',
                'Une session d\'examen doit être active pour scanner',
                Icons.radio_button_checked_rounded,
                const Color(0xFF00D4AA),
              ),
              _buildHelpItem(
                'Verso de la CNI',
                'Positionnez le verso avec le numéro à 9 chiffres visible',
                Icons.credit_card_rounded,
                const Color(0xFF6C5CE7),
              ),
              _buildHelpItem(
                'Zone ciblée',
                'Focalisez sur la zone en bas à droite de la carte',
                Icons.center_focus_strong_rounded,
                const Color(0xFFFFD700),
              ),
              _buildHelpItem(
                'Résultat instantané',
                'L\'authentification prend moins de 3 secondes',
                Icons.speed_rounded,
                const Color(0xFFFF6B6B),
              ),
              
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6C5CE7), Color(0xFF74B9FF)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Center(
                      child: Text(
                        'Compris',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHelpItem(String title, String description, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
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
                  description,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Painter moderne pour l'authentification CNI
class ModernAuthFramePainter extends CustomPainter {
  final double frameAnimation;
  final double scanAnimation;
  final double breathingAnimation;
  final bool isCapturing;
  final bool isProcessing;

  ModernAuthFramePainter({
    required this.frameAnimation,
    required this.scanAnimation,
    required this.breathingAnimation,
    required this.isCapturing,
    required this.isProcessing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Couleurs dynamiques
    final primaryColor = const Color(0xFF6C5CE7);
    final secondaryColor = const Color(0xFF74B9FF);

    // Dimensions optimisées pour verso CNI
    const aspectRatio = 85.6 / 53.98;
    final frameWidth = size.width * 0.8;
    final frameHeight = frameWidth / aspectRatio;
    
    final frameLeft = (size.width - frameWidth) / 2;
    final frameTop = (size.height - frameHeight) / 2;

    // Overlay sombre avec découpe
    _drawOverlay(canvas, size, frameLeft, frameTop, frameWidth, frameHeight);

    // Cadre principal
    final rect = Rect.fromLTWH(frameLeft, frameTop, frameWidth, frameHeight);
    _drawMainFrame(canvas, rect, primaryColor, secondaryColor);

    // Zone cible pour numéro
    _drawTargetZone(canvas, rect, primaryColor);

    // Coins animés
    _drawAnimatedCorners(canvas, rect, frameAnimation, primaryColor);

    // Effet de respiration
    if (!isCapturing && !isProcessing) {
      _drawBreathingEffect(canvas, rect, breathingAnimation, primaryColor);
    }

    // Ligne de scan pendant la capture
    if (isCapturing) {
      _drawScanLine(canvas, rect, scanAnimation);
    }

    // Indicateur de traitement
    if (isProcessing) {
      _drawProcessingIndicator(canvas, size);
    }
  }

  void _drawOverlay(Canvas canvas, Size size, double frameLeft, double frameTop, double frameWidth, double frameHeight) {
    final overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.7);
    
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    
    final framePath = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(frameLeft, frameTop, frameWidth, frameHeight),
        const Radius.circular(16),
      ));
    
    final finalPath = Path.combine(PathOperation.difference, overlayPath, framePath);
    canvas.drawPath(finalPath, overlayPaint);
  }

  void _drawMainFrame(Canvas canvas, Rect rect, Color primaryColor, Color secondaryColor) {
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    if (isCapturing) {
      framePaint.color = Colors.red.withOpacity(0.9);
    } else if (isProcessing) {
      framePaint.color = Colors.orange.withOpacity(0.9);
    } else {
      framePaint.shader = LinearGradient(
        colors: [primaryColor, secondaryColor],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(16)),
      framePaint,
    );
  }

  void _drawTargetZone(Canvas canvas, Rect rect, Color primaryColor) {
    // Zone cible pour numéro (bas droite)
    final targetZone = Rect.fromLTWH(
      rect.left + rect.width * 0.55,
      rect.top + rect.height * 0.7,
      rect.width * 0.4,
      rect.height * 0.25,
    );

    // Bordure de la zone
    final zonePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = primaryColor.withOpacity(0.8);

    canvas.drawRRect(
      RRect.fromRectAndRadius(targetZone, const Radius.circular(8)),
      zonePaint,
    );

    // Remplissage subtil
    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = primaryColor.withOpacity(0.1);

    canvas.drawRRect(
      RRect.fromRectAndRadius(targetZone, const Radius.circular(8)),
      fillPaint,
    );

    // Label "NUMÉRO"
    _drawZoneLabel(canvas, targetZone, 'NUMÉRO', primaryColor);
  }

  void _drawZoneLabel(Canvas canvas, Rect zone, String label, Color color) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    
    final labelX = zone.left + (zone.width - textPainter.width) / 2;
    final labelY = zone.top - 24;

    // Background du label avec gradient
    final labelBg = Paint()
      ..shader = LinearGradient(
        colors: [Colors.black.withOpacity(0.8), Colors.black.withOpacity(0.6)],
      ).createShader(Rect.fromLTWH(
        labelX - 8,
        labelY - 4,
        textPainter.width + 16,
        textPainter.height + 8,
      ));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          labelX - 8,
          labelY - 4,
          textPainter.width + 16,
          textPainter.height + 8,
        ),
        const Radius.circular(6),
      ),
      labelBg,
    );

    textPainter.paint(canvas, Offset(labelX, labelY));
  }

  void _drawAnimatedCorners(Canvas canvas, Rect rect, double animation, Color color) {
    final cornerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..color = color.withOpacity(0.9)
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..color = color.withOpacity(0.3)
      ..strokeCap = StrokeCap.round;

    final cornerLength = 35.0 * (0.8 + 0.4 * animation);
    final offset = 10.0;

    // Coins avec effet glow
    final corners = [
      // Supérieur gauche
      [
        Offset(rect.left - offset, rect.top + cornerLength),
        Offset(rect.left - offset, rect.top - offset),
        Offset(rect.left + cornerLength, rect.top - offset),
      ],
      // Supérieur droit
      [
        Offset(rect.right - cornerLength, rect.top - offset),
        Offset(rect.right + offset, rect.top - offset),
        Offset(rect.right + offset, rect.top + cornerLength),
      ],
      // Inférieur gauche
      [
        Offset(rect.left - offset, rect.bottom - cornerLength),
        Offset(rect.left - offset, rect.bottom + offset),
        Offset(rect.left + cornerLength, rect.bottom + offset),
      ],
      // Inférieur droit
      [
        Offset(rect.right - cornerLength, rect.bottom + offset),
        Offset(rect.right + offset, rect.bottom + offset),
        Offset(rect.right + offset, rect.bottom - cornerLength),
      ],
    ];

    for (final corner in corners) {
      // Effet glow
      canvas.drawLine(corner[0], corner[1], glowPaint);
      canvas.drawLine(corner[1], corner[2], glowPaint);
      
      // Ligne principale
      canvas.drawLine(corner[0], corner[1], cornerPaint);
      canvas.drawLine(corner[1], corner[2], cornerPaint);
    }
  }

  void _drawBreathingEffect(Canvas canvas, Rect rect, double breathing, Color color) {
    final breathPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = color.withOpacity(0.4 * breathing);

    final expansion = 12.0 * breathing;
    final expandedRect = Rect.fromLTWH(
      rect.left - expansion,
      rect.top - expansion,
      rect.width + (expansion * 2),
      rect.height + (expansion * 2),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(expandedRect, const Radius.circular(20)),
      breathPaint,
    );

    // Effet de particules respiratoires
    final particlePaint = Paint()
      ..color = color.withOpacity(0.3 * breathing);

    for (int i = 0; i < 8; i++) {
      final angle = (i * 45) * (3.14159 / 180);
      final distance = 40.0 + (20.0 * breathing);
      final x = rect.center.dx + (distance * math.cos(angle));
      final y = rect.center.dy + (distance * math.sin(angle));
      
      canvas.drawCircle(
        Offset(x, y),
        3.0 * breathing,
        particlePaint,
      );
    }
  }

  void _drawScanLine(Canvas canvas, Rect rect, double animation) {
    // Ligne de scan moderne avec gradient
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          Colors.red.withOpacity(0.8),
          Colors.redAccent.withOpacity(0.9),
          Colors.red.withOpacity(0.8),
          Colors.transparent,
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(Rect.fromLTWH(rect.left, rect.top, rect.width, 6));

    final scanY = rect.top + (rect.height * animation);
    
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left, scanY - 3, rect.width, 6),
        const Radius.circular(3),
      ),
      scanPaint,
    );

    // Effet de trainée
    final trailPaint = Paint()
      ..color = Colors.red.withOpacity(0.3);

    for (int i = 1; i <= 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            rect.left,
            scanY - (i * 8),
            rect.width,
            2,
          ),
          const Radius.circular(1),
        ),
        trailPaint..color = Colors.red.withOpacity(0.3 / i),
      );
    }
  }

  void _drawProcessingIndicator(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    
    // Background circulaire avec gradient
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.black.withOpacity(0.8),
          Colors.black.withOpacity(0.6),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 60));

    canvas.drawCircle(center, 60, bgPaint);

    // Cercle de progression animé
    final progressPaint = Paint()
      ..color = Colors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;

    // Cercle de base
    canvas.drawCircle(center, 40, Paint()
      ..color = Colors.orange.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0);

    // Arc de progression
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 40),
      -1.5708, // -90 degrés
      4.7124,  // 270 degrés
      false,
      progressPaint,
    );

    // Icône centrale
    final iconPainter = TextPainter(
      text: const TextSpan(
        text: '⚡',
        style: TextStyle(
          fontSize: 24,
          color: Colors.orange,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    iconPainter.layout();
    iconPainter.paint(
      canvas,
      Offset(
        center.dx - iconPainter.width / 2,
        center.dy - iconPainter.height / 2,
      ),
    );

    // Texte "Analyse..."
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'Analyse...',
        style: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy + 70,
      ),
    );
  }

  @override
  bool shouldRepaint(ModernAuthFramePainter oldDelegate) {
    return oldDelegate.frameAnimation != frameAnimation ||
           oldDelegate.scanAnimation != scanAnimation ||
           oldDelegate.breathingAnimation != breathingAnimation ||
           oldDelegate.isCapturing != isCapturing ||
           oldDelegate.isProcessing != isProcessing;
  }
}