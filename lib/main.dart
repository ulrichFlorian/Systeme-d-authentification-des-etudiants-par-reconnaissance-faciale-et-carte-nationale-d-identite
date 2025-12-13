import 'package:flutter/material.dart';
import 'package:zauthentik/src/screens/splash_screen.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/services/firebase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialisation avec gestion d'erreurs
  try {
    // Initialiser Firebase avec la configuration améliorée
    await FirebaseConfig.initializeFirebase();
    print('Firebase initialisé avec succès');
  } catch (e) {
    print('Erreur lors de l\'initialisation de Firebase: $e');
    // L'application se lancera quand même mais en mode hors ligne
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const SplashScreen(),
    );
  }
}