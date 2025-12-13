import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zauthentik/src/screens/auth/components/login_form.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/screens/dashboard/surveillant_dashboard.dart';
import 'package:zauthentik/src/services/auth_service.dart';
import 'package:zauthentik/src/services/firebase_config.dart';
import 'package:zauthentik/src/utils/animations.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/widgets/animated_background.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _isOfflineMode = false;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    
    // Vérifier le mode hors ligne
    _checkConnectionStatus();
    
    // Appliquer les styles pour la barre d'état et la barre de navigation
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF3730A3),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
    
    // Initialiser les contrôleurs d'animation
    _animationController = AnimationController(
      vsync: this,
      duration: AppDurations.extraLong,
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    
    _slideAnimation = Tween<double>(
      begin: 50.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 0.8, curve: Curves.easeOut),
      ),
    );
    
    // Démarrer l'animation après que le widget soit construit
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  Future<void> _checkConnectionStatus() async {
    bool isConnected = await FirebaseConfig.testFirestoreConnection();
    setState(() {
      _isOfflineMode = !isConnected || FirebaseConfig.isOfflineMode;
      print('Mode hors ligne : $_isOfflineMode');
    });
  }

  Future<void> _handleLogin(String email, String password, String role) async {
    // Activer le chargement
    setState(() {
      _isLoading = true;
    });

    // Simuler un délai pour montrer l'animation de chargement
    await Future.delayed(const Duration(milliseconds: 1500));

    try {
      // Appeler le service d'authentification
      final result = await _authService.authenticateUser(email, password, role);

      print('Résultat de l\'authentification : success=${result.success}, role=$role, userData=${result.userData}');

      setState(() {
        _isLoading = false;
        _isOfflineMode = result.isOfflineMode;
      });

      if (result.success) {
        // Mettre à jour la date de dernière connexion pour un surveillant
        if (role == 'surveillant' && result.userData is SupervisorData) {
         
          final supervisor = result.userData as SupervisorData;
      
          try {
            // Rechercher le document dans la collection SURVEILLANTS où le champ 'ID_S' correspond à supervisor.id
            final querySnapshot = await FirebaseFirestore.instance
                .collection('SURVEILLANTS')
                .where('ID_S', isEqualTo: supervisor.id) // Changement de 'id' à 'ID_S'
                .limit(1)
                .get();

            if (querySnapshot.docs.isNotEmpty) {
              // Récupérer l'ID du document
              final docId = querySnapshot.docs.first.id;
              // Mettre à jour le champ DERNIERE_CONNEXION
              await FirebaseFirestore.instance
                  .collection('SURVEILLANTS')
                  .doc(docId)
                  .update({
                    'DERNIERE_CONNEXION': Timestamp.now(),
                  });
            }
          } catch (e) {
            print('Erreur lors de la mise à jour de DERNIERE_CONNEXION : $e');
            // Afficher une erreur à l'utilisateur si nécessaire
            AnimationUtils.showErrorAnimation(
              context: context,
              message: 'Erreur lors de la mise à jour de la date de connexion : $e',
            );
          }
        } else {
          print('Condition non satisfaite : role=$role, userData type=${result.userData.runtimeType}');
        }

        // Afficher l'animation de succès
        _showSuccessAnimation(offlineMode: result.isOfflineMode).then((_) {
          // Naviguer vers la page appropriée
          if (role == 'administrateur') {
            _navigateToAdminDashboard(result.userData as AdminData);
          } else {
            _navigateToSupervisorDashboard(result.userData as SupervisorData);
          }
        });
      } else {
        // Afficher un message d'erreur
        AnimationUtils.showErrorAnimation(
          context: context,
          message: result.message,
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      // Afficher un message d'erreur
      AnimationUtils.showErrorAnimation(
        context: context,
        message: 'Erreur de connexion : ${e.toString()}',
      );
    }
  }

  Future<void> _showSuccessAnimation({bool offlineMode = false}) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AnimationUtils.successAnimation(
          context: context,
          onCompleted: () {
            Navigator.of(context).pop();
          },
          title: offlineMode ? 'Connexion réussie (Mode hors ligne)' : 'Connexion réussie!',
        );
      },
    );
  }

  void _navigateToAdminDashboard(AdminData adminData) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, secondaryAnimation) => AdminDashboard(
          admin: adminData,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: AppDurations.long,
      ),
    );
  }

  void _navigateToSupervisorDashboard(SupervisorData supervisorData) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, secondaryAnimation) => SupervisorDashboard(
          supervisor: supervisorData,
        ),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: AppDurations.long,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSecurityBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.paddingLarge),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo et titre
                    AnimatedBuilder(
                      animation: _fadeAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: _fadeAnimation.value,
                          child: Transform.translate(
                            offset: Offset(0, _slideAnimation.value),
                            child: child,
                          ),
                        );
                      },
                      child: Column(
                        children: [
                          // Logo
                          _buildLogo(),
                          const SizedBox(height: AppSizes.paddingLarge),
                          
                          // Titre
                          Text(
                            AppStrings.appName,
                            style: AppTextStyles.heading1.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: AppSizes.paddingSmall),
                          
                          // Slogan
                          Text(
                            AppStrings.appSlogan,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 16,
                              letterSpacing: 1,
                            ),
                          ),
                          
                          // Indicateur de mode hors ligne si nécessaire
                          if (_isOfflineMode) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12, 
                                vertical: 4
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.red.withOpacity(0.5),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.wifi_off,
                                    color: Colors.red[300],
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Mode hors ligne',
                                    style: TextStyle(
                                      color: Colors.red[100],
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          
                          const SizedBox(height: AppSizes.paddingXLarge),
                        ],
                      ),
                    ),
                    
                    // Formulaire de connexion
                    LoginForm(
                      onLogin: _handleLogin,
                      isLoading: _isLoading,
                      isOfflineMode: _isOfflineMode,
                    ),
                    
                    const SizedBox(height: AppSizes.paddingLarge),
                    
                    // Pas de compte
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 4.0,
                        children: [
                          Text(
                            AppStrings.noAccount,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              // Action d'inscription
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 8.0),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              AppStrings.contactAdmin,
                              style: TextStyle(
                                color: AppColors.secondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Instructions pour le mode hors ligne
                    if (_isOfflineMode)
                      AnimatedBuilder(
                        animation: _fadeAnimation,
                        builder: (context, child) {
                          return Opacity(
                            opacity: _fadeAnimation.value,
                            child: child,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Mode hors ligne activé',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Pour tester en mode hors ligne:',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '• Administrateur: admin@zauthentik.cm / admin1234',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '• Surveillant: surv@zauthentik.cm / surv1234',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return AnimationUtils.shieldAnimation(
      child: Hero(
        tag: 'app_logo_login',
        child: Container(
          height: 120,
          width: 120,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Center(
            child: Container(
              height: 100,
              width: 100,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.shield,
                  size: 60,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}