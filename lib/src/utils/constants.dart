import 'package:flutter/material.dart';

// Couleurs de l'application
class AppColors {
  static const Color primary = Color(0xFF4A6BFF);
  static const Color secondary = Color(0xFF6C5CE7);
  
  static const List<Color> primaryGradient = [
    Color(0xFF4A6BFF),
    Color(0xFF6C5CE7),
  ];
  
  static const List<Color> secondaryGradient = [
    Color(0xFF6C5CE7),
    Color(0xFF4A6BFF),
  ];
  // Couleurs principales
  static const Color primaryDark = Color(0xFF3730A3);
  static const Color tertiary = Color(0xFF0EA5E9);
  
  // Couleurs de fond
  static const Color background = Color(0xFFEDF1F5);
  static const Color cardBackground = Colors.white;
  
  // Couleurs de texte
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMedium = Color(0xFF64748B);
  static const Color textLight = Color(0xFF94A3B8);
  
  // Couleurs d'état
  static const Color success = Color(0xFF4ADE80);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF0EA5E9);
  static const Color accent = Color(0xFF6366F1);
  static const Color statusOnline = Color(0xFF22C55E);
}

// Styles de texte
class AppTextStyles {
  static const TextStyle heading1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    letterSpacing: 0.5,
    color: AppColors.textDark,
  );
  
  static const TextStyle heading2 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
  );
  
  static const TextStyle heading3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textDark,
  );
  
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    color: AppColors.textDark,
  );
  
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    color: AppColors.textMedium,
  );
  
  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    color: AppColors.textLight,
  );
  
  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  static const TextStyle badge = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: Colors.white,
  );
}

// Espacements et dimensions
class AppSizes {
  // Ajoutez ces constantes à votre classe AppSizes dans constants.dart

  // Élévations
  static const double elevationLow = 2.0;
  static const double elevationMedium = 4.0;
  static const double elevationHigh = 8.0;
  
  // Tailles des avatars
  static const double avatarSizeSmall = 32.0;
  static const double avatarSizeMedium = 48.0;
  static const double avatarSizeLarge = 64.0;
  static const double avatarSizeXLarge = 80.0;
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;
  
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 24.0;
  
  static const double iconSmall = 16.0;
  static const double iconMedium = 24.0;
  static const double iconLarge = 32.0;
  
  static const double buttonHeight = 56.0;

  // Ajoutez ou assurez-vous que ces constantes existent dans AppSizes dans constants.dart

  // Radius
  static const double radiusXSmall = 4.0;
  
  // Tailles d'icônes
  static const double iconSizeSmall = 16.0;
  static const double iconSizeMedium = 24.0;
  static const double iconSizeLarge = 32.0;
  static const double iconSizeXLarge = 48.0;

  //badge
  static const double badgeSizeSmall = 20.0;
  static const double badgeSizeMedium = 28.0;
}

// Animation Durations
class AppDurations {
  static const Duration short = Duration(milliseconds: 300);
  static const Duration medium = Duration(milliseconds: 500);
  static const Duration long = Duration(milliseconds: 800);
  static const Duration extraLong = Duration(milliseconds: 1500);
}

// Thème de l'application
class AppTheme {
  static ThemeData get theme => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      tertiary: AppColors.tertiary,
    ),
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Poppins',
    useMaterial3: true,
    
    // Styles de boutons
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        ),
        elevation: 2,
      ),
    ),
    
    // Styles de cartes
    cardTheme: CardTheme(
      color: AppColors.cardBackground,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
    ),
    
    // Styles de champs texte
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey[100],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        borderSide: BorderSide(color: Colors.grey.withOpacity(0.3), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 16,
      ),
    ),
    
    // Styles pour les appbar
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: AppColors.textDark,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: IconThemeData(
        color: AppColors.primary,
      ),
    ),

    //snack bar
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.primaryDark,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class AppStrings {
  // Ajoutez ces constantes à votre classe AppStrings dans constants.dart

  // Placeholders et textes de formulaire
  static const emailHint = "Entrez votre adresse email";
  static const passwordHint = "Entrez votre mot de passe";
  static const loginButton = "Se connecter";
  // Titres de l'application
  static const appName = "ZAuthentik";
  static const appSlogan = "Authentifiez, Securisez et Reussisez";
  
  // Authentification
  static const login = "Connexion";
  static const logout = "Déconnexion";
  static const email = "Email";
  static const password = "Mot de passe";
  static const forgotPassword = "Mot de passe oublié?";
  static const noAccount = "Pas encore de compte?";
  static const contactAdmin = "Contacter l'administration";
  
  // Sélection du rôle
  static const chooseRole = "Choisissez votre rôle";
  static const admin = "Administrateur";
  static const supervisor = "Surveillant";
  
  // Dashboard
  static const adminDashboard = "Tableau de bord administrateur";
  static const supervisorDashboard = "Tableau de bord surveillant";
  static const welcomeAdmin = "Bienvenue, Administrateur!";
  static const welcomeSupervisor = "Bienvenue, Surveillant!";
  
  // Messages
  static const errorMessage = "Une erreur s'est produite";
  static const successMessage = "Opération réussie";
  static const inDevelopment = "Composant en cours de développement";
  
  // Modules
  static const usersModule = "Gestion des utilisateurs";
  static const studentsModule = "Gestion des étudiants";
  static const examsModule = "Gestion des examens";
  static const settingsModule = "Paramètres";
  
  // Notifications
  static const notifications = "Notifications";
  static const noNotifications = "Aucune notification";
  
}
