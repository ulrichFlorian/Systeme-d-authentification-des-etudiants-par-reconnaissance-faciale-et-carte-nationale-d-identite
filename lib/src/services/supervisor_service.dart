import 'package:cloud_firestore/cloud_firestore.dart';

class SupervisorService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final Map<String, String> _supervisorNamesCache = {};

  // Récupérer le nom d'un superviseur par son ID
  static Future<String> getSupervisorName1(String supervisorId) async {
    // Vérifier d'abord dans le cache
    if (_supervisorNamesCache.containsKey(supervisorId)) {
      return _supervisorNamesCache[supervisorId]!;
    }

    try {
      // Récupérer le document du superviseur depuis la collection SURVEILLANTS
      final supervisorDoc = await _firestore
          .collection('SURVEILLANTS')
          .doc(supervisorId)
          .get();

      if (!supervisorDoc.exists) {
        print('Superviseur non trouvé pour ID: $supervisorId');
        return 'Superviseur inconnu';
      }

      // Récupérer le nom du superviseur depuis le champ NOM
      final data = supervisorDoc.data();
      if (data == null) {
        print('Données nulles pour le superviseur: $supervisorId');
        return 'Données manquantes';
      }

      // Vérifier si le champ NOM existe
      if (!data.containsKey('NOM')) {
        print('Champ NOM manquant pour le superviseur: $supervisorId');
        return 'Nom non défini';
      }

      final name = data['NOM'] as String? ?? 'Nom non défini';
      
      // Mettre en cache pour les futures requêtes
      _supervisorNamesCache[supervisorId] = name;
      
      print('Nom récupéré pour $supervisorId: $name'); // Debug log
      return name;

    } catch (e) {
      print('Erreur lors de la récupération du superviseur $supervisorId: $e');
      return 'Erreur de chargement';
    }
  }

  // Récupérer les noms de plusieurs superviseurs
  static Future<List<String>> getSupervisorNames(List<String> supervisorIds) async {
    try {
      print('Récupération des noms pour les IDs: $supervisorIds'); // Debug log
      
      if (supervisorIds.isEmpty) {
        print('Liste des IDs de superviseurs vide');
        return [];
      }

      final List<String> names = [];
      for (final id in supervisorIds) {
        final name = await getSupervisorName1(id);
        names.add(name);
      }

      print('Noms récupérés: $names'); // Debug log
      return names;
    } catch (e) {
      print('Erreur lors de la récupération des noms des superviseurs: $e');
      return ['Erreur de chargement'];
    }
  }

  // Effacer le cache
  static void clearCache() {
    _supervisorNamesCache.clear();
  }
} 