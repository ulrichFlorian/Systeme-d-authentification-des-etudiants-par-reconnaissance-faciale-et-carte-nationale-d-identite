/// Constantes de l'application ZAUTHENTIK
class AppConstants {
  // API Keys
  static const String geminiApiKey = 'AIzaSyDwtNrDZ6UDRsd3lC0QmKqn9lVrx-W7d_8';
  
  // Configuration CNI
  static const int cniNumberLength = 9;
  static const String cniNumberPattern = r'\b\d{9}\b';
  
  // Configuration des sessions
  static const String sessionStatusActive = 'en_cours';
  static const String sessionStatusScheduled = 'programme';
  static const String sessionStatusCompleted = 'termine';
  static const String sessionStatusCancelled = 'annule';
  
  // Méthodes d'authentification
  static const String authMethodFacial = 'facial_recognition';
  static const String authMethodCNI = 'cni_authentication';
  
  // Collections Firestore
  static const String studentsCollection = 'ETUDIANTS';
  static const String sessionsCollection = 'SESSIONS';
  static const String attendanceCollection = 'SESSION_ATTENDANCE';
  static const String presencesCollection = 'PRESENCES';
  
  // Champs de données
  static const String fieldMatricule = 'MATRICULE';
  static const String fieldNom = 'NOM';
  static const String fieldPrenom = 'PRENOM';
  static const String fieldFaculte = 'FACULTE';
  static const String fieldDepartement = 'DEPARTEMENT';
  static const String fieldNiveau = 'NIVEAU';
  static const String fieldCNIData = 'CNI_DATA';
  static const String fieldFacialData = 'FACIAL_DATA';
  static const String fieldDernierePresence = 'DERNIERE_PRESENCE';
  
  // Messages d'erreur
  static const String errorNoActiveSession = 'Aucune session d\'examen active';
  static const String errorCardNumberNotFound = 'Numéro de carte non détecté. Veuillez repositionner la carte.';
  static const String errorStudentNotFound = 'Aucun étudiant trouvé avec ce numéro de carte';
  static const String errorStudentNotEligible = 'Cet étudiant n\'est pas éligible pour cette session';
  static const String errorAlreadyPresent = 'Cet étudiant est déjà marqué présent';
  static const String errorAuthenticationFailed = 'Erreur lors de l\'authentification';
  
  // Messages de succès
  static const String successAuthentication = 'Authentification réussie';
  static const String successPresenceRecorded = 'Présence enregistrée avec succès';
  
  // Configuration des images (optimisée pour l'extraction CNI)
  static const int maxImageWidth = 1000;
  static const int imageQuality = 70;
  
  // Paramètres de recadrage optimisés pour le verso de la CNI
  static const double cropStartX = 0.1; // 10% de la largeur
  static const double cropStartY = 0.6; // 60% de la hauteur (zone du numéro)
  static const double cropWidthRatio = 0.8; // 80% de la largeur
  static const double cropHeightRatio = 0.3; // 30% de la hauteur
  
  // Configuration des animations
  static const Duration animationDuration = Duration(milliseconds: 800);
  static const Duration scanAnimationDuration = Duration(seconds: 2);
  static const Duration processingDelay = Duration(milliseconds: 1500);
  
  // Configuration des seuils
  static const double facialRecognitionThreshold = 1.0;
  static const double confidenceThreshold = 70.0;
  
  // Formats de date et heure
  static const String timeFormat = 'HH:mm:ss';
  static const String dateFormat = 'dd-MM-yyyy';
  static const String sessionDateFormat = 'dd-MM-yyyy';
  static const String sessionTimeFormat = 'HH:mm';
  
  // Configuration des rapports
  static const String reportFileName = 'rapport_session';
  static const String reportFileExtension = '.pdf';
  
  // Configuration des permissions
  static const List<String> requiredPermissions = [
    'camera',
    'storage',
    'microphone',
  ];
  
  // Configuration des modèles IA
  static const String geminiModel = 'gemini-1.5-flash';
  static const int geminiMaxTokens = 50;
  static const double geminiTemperature = 0.0;
  static const int geminiTopK = 1;
  
  // Configuration des assets
  static const String faceModelAsset = 'assets/mobile_face_net.tflite';
  static const String logoAsset = 'assets/images/logo.png';
  
  // Configuration des couleurs (si nécessaire)
  static const int primaryColorValue = 0xFF1E3A8A;
  static const int secondaryColorValue = 0xFF00C853;
  static const int backgroundColorValue = 0xFF1E1E1E;
  static const int errorColorValue = 0xFFE53935;
  static const int successColorValue = 0xFF00C853;
  static const int warningColorValue = 0xFFFF9800;
  
  // Configuration des tailles
  static const double buttonHeight = 56.0;
  static const double borderRadius = 12.0;
  static const double iconSize = 24.0;
  static const double avatarSize = 40.0;
  
  // Configuration des marges et paddings
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  static const double defaultMargin = 16.0;
  static const double smallMargin = 8.0;
  static const double largeMargin = 24.0;
} 