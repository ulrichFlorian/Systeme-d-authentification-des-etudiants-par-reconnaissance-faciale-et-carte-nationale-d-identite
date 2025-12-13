import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

class FirebaseConfig {
  static bool _isOfflineMode = false;
  static bool get isOfflineMode => _isOfflineMode;
  static StreamSubscription? _connectivitySubscription;
  static Timer? _reconnectTimer;
  static int _reconnectAttempts = 0;
  static final int _maxReconnectAttempts = 5;
  static const Duration _baseReconnectDelay = Duration(seconds: 2);

  // Initialisation de Firebase avec gestion du mode hors ligne
  static Future<void> initializeFirebase() async {
    try {
      await Firebase.initializeApp();
      print('Firebase initialisé avec succès');

      // Activer la persistance hors ligne de Firestore
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      // Démarrer la surveillance de la connectivité
      await _startConnectivityMonitoring();
      
      // Tester initialement la connexion à Firestore
      bool isConnected = await testFirestoreConnection();
      if (!isConnected && !_isOfflineMode) {
        print('Connexion réseau détectée mais impossible de se connecter à Firestore, planification de nouvelles tentatives');
        _scheduleReconnect();
      }
    } catch (e) {
      print('Erreur d\'initialisation de Firebase: $e');
      _isOfflineMode = true;
    }
  }

  // Surveillance de l'état de la connexion
  static Future<void> _startConnectivityMonitoring() async {
    try {
      // Vérifier l'état initial
      List<ConnectivityResult> connectivityResults = await Connectivity().checkConnectivity();
      _updateConnectionStatus(connectivityResults);

      // Surveiller les changements de connectivité
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
        _updateConnectionStatus(results);
      });
    } catch (e) {
      print('Erreur de surveillance de connectivité: $e');
      _isOfflineMode = true;
    }
  }

  // Mettre à jour l'état de la connexion
  static void _updateConnectionStatus(List<ConnectivityResult> results) {
    // Vérifier si au moins une connexion est active
    bool hasConnection = results.contains(ConnectivityResult.wifi) || 
                         results.contains(ConnectivityResult.mobile) ||
                         results.contains(ConnectivityResult.ethernet);
    
    bool previousState = _isOfflineMode;
    _isOfflineMode = !hasConnection;
    
    print('État de connexion mis à jour: ${_isOfflineMode ? "HORS LIGNE" : "EN LIGNE"}');
    
    // Agir seulement si l'état a changé
    if (previousState != _isOfflineMode) {
      _cancelReconnectTimer(); // Annuler tout timer en cours
      
      if (_isOfflineMode) {
        // Passer en mode hors ligne
        FirebaseFirestore.instance.disableNetwork().catchError((e) {
          print('Erreur lors de la désactivation du réseau: $e');
        });
      } else {
        // Passer en mode en ligne et vérifier la connexion à Firestore
        FirebaseFirestore.instance.enableNetwork().catchError((e) {
          print('Erreur lors de l\'activation du réseau: $e');
        }).then((_) {
          testFirestoreConnection().then((isConnected) {
            if (!isConnected) {
              print('Échec de connexion à Firestore malgré une connexion réseau');
              // Ne pas mettre _isOfflineMode à true ici, mais planifier des tentatives de reconnexion
              _scheduleReconnect();
            } else {
              _resetReconnectAttempts();
            }
          });
        });
      }
    }
  }

  // Tester la connexion à Firestore avec gestion plus robuste des timeouts
  static Future<bool> testFirestoreConnection() async {
    try {
      // Timeout après 5 secondes
      await FirebaseFirestore.instance.collection('test')
          .limit(1)
          .get(const GetOptions(source: Source.server)) // Force un accès au serveur
          .timeout(const Duration(seconds: 5));
      return true;
    } on FirebaseException catch (e) {
      // Gérer spécifiquement les erreurs Firebase
      print('Erreur Firebase lors de la connexion à Firestore: ${e.code} - ${e.message}');
      
      // Si c'est un problème de permission, on peut considérer qu'on est connecté
      // mais avec des problèmes d'autorisation (différent d'être hors ligne)
      if (e.code == 'permission-denied') {
        print('Problème de permission Firebase - l\'application est connectée mais non autorisée');
        return true;  // On est connecté mais avec des problèmes de permission
      }
      return false;
    } catch (e) {
      print('Erreur de connexion à Firestore: $e');
      return false;
    }
  }
  
  // Planifier des tentatives de reconnexion avec backoff exponentiel
  static void _scheduleReconnect() {
    _cancelReconnectTimer();
    
    if (_reconnectAttempts < _maxReconnectAttempts) {
      // Backoff exponentiel avec un peu de jitter
      int delaySeconds = (_baseReconnectDelay.inSeconds * (1 << _reconnectAttempts))
          + (DateTime.now().millisecondsSinceEpoch % 1000) ~/ 100;
      
      print('Planification de tentative de reconnexion #${_reconnectAttempts + 1} dans $delaySeconds secondes');
      
      _reconnectTimer = Timer(Duration(seconds: delaySeconds), () async {
        _reconnectAttempts++;
        print('Tentative de reconnexion #$_reconnectAttempts à Firestore...');
        
        try {
          // Réinitialiser la connexion
          await FirebaseFirestore.instance.disableNetwork();
          await FirebaseFirestore.instance.enableNetwork();
          
          bool isConnected = await testFirestoreConnection();
          if (isConnected) {
            print('Reconnexion à Firestore réussie!');
            _resetReconnectAttempts();
          } else if (_reconnectAttempts < _maxReconnectAttempts) {
            print('Échec de la tentative de reconnexion #$_reconnectAttempts');
            _scheduleReconnect();
          } else {
            print('Nombre maximum de tentatives de reconnexion atteint');
          }
        } catch (e) {
          print('Erreur lors de la tentative de reconnexion: $e');
          if (_reconnectAttempts < _maxReconnectAttempts) {
            _scheduleReconnect();
          }
        }
      });
    }
  }
  
  // Réinitialiser le compteur de tentatives de reconnexion
  static void _resetReconnectAttempts() {
    _reconnectAttempts = 0;
    _cancelReconnectTimer();
  }
  
  // Annuler le timer de reconnexion
  static void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }
  
  // Nettoyer les ressources lors de la fermeture de l'application
  static void dispose() {
    _connectivitySubscription?.cancel();
    _cancelReconnectTimer();
  }
  
  // Méthode pour forcer la synchronisation
  static Future<void> syncData() async {
    if (!_isOfflineMode) {
      try {
        await FirebaseFirestore.instance.disableNetwork();
        await FirebaseFirestore.instance.enableNetwork();
        print('Synchronisation forcée réussie');
        
        // Vérifier si la synchronisation a réellement fonctionné
        bool isConnected = await testFirestoreConnection();
        if (!isConnected) {
          print('La synchronisation forcée n\'a pas rétabli la connexion');
          _scheduleReconnect();
        }
      } catch (e) {
        print('Erreur lors de la synchronisation forcée: $e');
      }
    } else {
      print('Impossible de forcer la synchronisation en mode hors ligne');
    }
  }
  
  // Méthode permettant de récupérer des règles de sécurité simplifiées pour le développement
  static String getFirestoreRulesForDevelopment() {
    return '''
    rules_version = '2';
    service cloud.firestore {
      match /databases/{database}/documents {
        match /{document=**} {
          // Pour le développement uniquement:
          allow read, write: if true;
          
          // Pour la production, utilisez plutôt:
          // allow read, write: if request.auth != null;
        }
      }
    }
    ''';
  }
}