import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  FirebaseService();

  Future<bool> addUser(String username, Map<String, dynamic> userData) async {
    try {
      await _db.collection('users').doc(username).set(userData);
      return true;
    } catch (e) {
      print('Erreur lors de l\'ajout d\'un utilisateur: $e');
      return false;
    }
  }
  
  Future<DocumentSnapshot<Map<String, dynamic>>?> getUser(String username) async {
    try {
      DocumentSnapshot<Map<String, dynamic>> doc = await _db.collection('users').doc(username).get();
      return doc;
    } catch (e) {
      print('Erreur lors de la récupération d\'un utilisateur: $e');
      return null;
    }
  }
  
  Future<bool> updateUserData(String username, Map<String, dynamic> newData) async {
    try {
      await _db.collection('users').doc(username).update(newData);
      return true;
    } catch (e) {
      print('Erreur lors de la mise à jour d\'un utilisateur: $e');
      return false;
    }
  }
  
  Future<bool> deleteUser(String username) async {
    try {
      await _db.collection('users').doc(username).delete();
      return true;
    } catch (e) {
      print('Erreur lors de la suppression d\'un utilisateur: $e');
      return false;
    }
  }
  
  Stream<QuerySnapshot<Map<String, dynamic>>> getUsersStream() {
    return _db.collection('users').snapshots();
  }
}