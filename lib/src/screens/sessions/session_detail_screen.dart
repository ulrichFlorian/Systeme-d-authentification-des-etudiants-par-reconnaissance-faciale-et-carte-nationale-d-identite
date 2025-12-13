import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/sessions/face_recognition_screen.dart';
import 'package:zauthentik/src/screens/sessions/cni_authentication_screen.dart';
import 'package:zauthentik/src/screens/sessions/rapport_seance.dart';
import 'package:zauthentik/src/screens/sessions/document_authentication_selection_screen.dart';
import 'package:zauthentik/src/services/session_service.dart';
import 'package:zauthentik/src/services/student_service.dart';
import 'package:zauthentik/src/utils/animation_design.dart';
import 'package:zauthentik/src/utils/constants.dart';

class SessionDetailScreen extends StatefulWidget {
  final SessionModel session;

  const SessionDetailScreen({
    Key? key,
    required this.session,
    required String sessionName,
    required String sessionId,
  }) : super(key: key);

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late SessionModel _session;
  bool _isLoading = false;
  Map<String, bool> _authenticationStatus = {};
  Map<String, Map<String, dynamic>> _authenticationDetails = {};
  int _totalStudents = 0;

  @override
  void initState() {
    super.initState();
    _session = widget.session;
    _refreshSessionData();
    _animationController = AnimationController(
      duration: DesignConstants.animationDuration,
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _animationController.forward();
    _pulseController.forward();
    _fetchAuthenticationStatus();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _updateSessionStatus() async {
    try {
      setState(() => _isLoading = true);
      await SessionService().updateSessionStatus(_session.id, 'en_cours');
      await SessionService().updateSessionStartTime(_session.id);
      await _refreshSessionData();
      _showSuccessSnackBar('Session démarrée avec succès');
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la mise à jour du statut: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchAuthenticationStatus() async {
    try {
      _authenticationStatus.clear();
      _authenticationDetails.clear();
      
      final snapshot = await FirebaseFirestore.instance
          .collection('SESSION_ATTENDANCE')
          .where('sessionId', isEqualTo: _session.id)
          .get();
      
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final matricule = data['matricule'] as String?;
        if (matricule != null) {
          _authenticationStatus[matricule] = true;
          _authenticationDetails[matricule] = {
            'verificationMethod': data['verificationMethod'] as String? ?? 'unknown',
            'exactTime': data['exactTime'] as String? ?? '--:--:--',
            'date': data['date'] as String? ?? '',
            'confidence': data['confidence'] as double? ?? 0.0,
            'timestamp': data['timestamp'] as Timestamp?,
            'studentName': data['studentName'] as String? ?? '',
            'cardNumber': data['cardNumber'] as String? ?? '',
            'processingTime': data['processingTime'] as String? ?? '',
            'source': data['source'] as String? ?? '',
          };
        }
      }
      
      final students = await _fetchStudentsForSession();
      setState(() {
        _totalStudents = students.length;
      });
    } catch (e) {
      _showErrorSnackBar('Erreur lors du chargement des statuts: $e');
    }
  }

  Future<void> _refreshSessionData() async {
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('SESSIONS')
          .doc(_session.id)
          .get();
      if (doc.exists) {
        setState(() {
          _session = SessionModel.fromMap(doc.data()!, doc.id);
        });
        await _fetchAuthenticationStatus();
      } else {
        _showErrorSnackBar('Session introuvable');
      }
    } catch (e) {
      _showErrorSnackBar('Erreur: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<List<StudentModel>> _fetchStudentsForSession() async {
    try {
      final facultyStudents = await StudentService().getStudentsByFaculty(_session.faculty);
      final deptStudents = await StudentService().getStudentsByDepartment(_session.department); 
      final levelStudents = await StudentService().getStudentsByLevel(_session.level);

      final facultyIds = facultyStudents.map((doc) => doc.id).toSet();
      final deptIds = deptStudents.map((doc) => doc.id).toSet();
      final levelIds = levelStudents.map((doc) => doc.id).toSet();

      final matchingIds = facultyIds.intersection(deptIds).intersection(levelIds);

      final List<StudentModel> students = [];
      for (var id in matchingIds) {
        final student = await StudentService().getStudentById(id);
        if (student != null) {
          students.add(student);
        }
      }

      return students;
    } catch (e) {
      _showErrorSnackBar('Erreur lors du chargement des étudiants: $e');
      return [];
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
        margin: const EdgeInsets.all(12),
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
        ),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
        margin: const EdgeInsets.all(12),
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
        ),
      ),
    );
  }

  void _showSessionNotStartedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.info_outline, color: AppColors.secondary),
              SizedBox(width: 10),
              Text('Session non démarrée', style: TextStyle(fontSize: 18)),
            ],
          ),
          content: const Text(
            'Cette session n\'est pas encore démarrée. Vous devez d\'abord démarrer la session avant de pouvoir scanner les visages des étudiants.',
            textAlign: TextAlign.center,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
              ),
              child: const Text('OK'),
            ),
            if (_session.status == 'programme')
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _updateSessionStatus();
                },
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                  ),
                ),
                child: const Text('Démarrer la session'),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_session.name),
        backgroundColor: AppColors.secondary,
        actions: [
          if (_session.status == 'programme')
            IconButton(
              icon: const Icon(
                Icons.play_arrow,
                color: Colors.green,
              ),
              tooltip: 'Démarrer la session',
              onPressed: _updateSessionStatus,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshSessionData,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RapportSeance(session: _session),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: _buildSessionHeader(),
                      ),
                      const SizedBox(height: 24),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: _buildAttendanceStats(),
                      ),
                      const SizedBox(height: 24),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: _buildStudentsList(),
                      ),
                    ],
                  ),
                ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: FloatingActionButton.extended(
              onPressed: () {
                if (_session.status != 'en_cours') {
                  _showSessionNotStartedDialog();
                  return;
                }
                _navigateToCNIAuthentication();
              },
              icon: const Icon(Icons.credit_card),
              label: const Text('Scanner CNI'),
              backgroundColor: AppColors.secondary,
              elevation: 20,
            ),
          ),
          const SizedBox(height: 16),
          ScaleTransition(
            scale: _pulseAnimation,
            child: FloatingActionButton.extended(
              onPressed: () {
                if (_session.status != 'en_cours') {
                  _showSessionNotStartedDialog();
                  return;
                }
                _navigateToFaceRecognition();
              },
              icon: const Icon(Icons.face),
              label: const Text('Scanner un visage'),
              backgroundColor: AppColors.secondary,
              elevation: 20,
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  void _navigateToFaceRecognition() async {
    List<StudentModel> students = await _fetchStudentsForSession();
    List<String> studentIds = students.map((student) => student.matricule).toList();
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FaceRecognitionScreen(
          sessionStudentIds: studentIds,
          sessionId: _session.id,
          onRecognitionComplete: (studentId) {
            _fetchAuthenticationStatus();
          },
        ),
      ),
    );
  }

  void _navigateToCNIAuthentication() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentAuthenticationSelectionScreen(
          onAuthenticationComplete: (studentId) {
            _fetchAuthenticationStatus();
          },
        ),
      ),
    );
    
    // Mise à jour automatique après retour de l'écran CNI
    if (result == true || result == null) {
      await _refreshSessionData();
      await _fetchAuthenticationStatus();
      _showSuccessSnackBar('Données mises à jour');
    }
  }

  Widget _buildSessionHeader() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.primary),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _session.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      _session.subject,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _session.status == 'termine'
                    ? Colors.green.withOpacity(0.1)
                    : _session.status == 'en_cours'
                        ? Colors.blue.withOpacity(0.1)
                        : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _session.status == 'termine'
                      ? Colors.green
                      : _session.status == 'en_cours'
                          ? Colors.blue
                          : Colors.orange,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.shield,
                    size: 16,
                    color: _session.status == 'termine'
                        ? Colors.green
                        : _session.status == 'en_cours'
                            ? Colors.blue
                            : Colors.orange,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _session.status == 'termine'
                        ? 'Terminée'
                        : _session.status == 'en_cours'
                            ? 'En cours'
                            : 'Programmée',
                    style: TextStyle(
                      color: _session.status == 'termine'
                          ? Colors.green
                          : _session.status == 'en_cours'
                              ? Colors.blue
                              : Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentsList() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ETUDIANTS',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<StudentModel>>(
              future: _fetchStudentsForSession(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucun étudiant',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                final students = snapshot.data!;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: students.length,
                  itemBuilder: (context, index) {
                    final student = students[index];
                    final studentName = '${student.prenom} ${student.nom}';
                    final isAuthenticated = _authenticationStatus[student.matricule] ?? false;
                    final authDetails = _authenticationDetails[student.matricule];
                    
                    return ListTile(
                      leading: isAuthenticated
                          ? _buildEnhancedAuthenticationIcon(authDetails)
                          : CircleAvatar(
                              backgroundColor: AppColors.primary.withOpacity(0.1),
                              child: Text(
                                studentName.isNotEmpty
                                    ? studentName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(color: Colors.black87),
                              ),
                            ),
                      title: Text(studentName, style: const TextStyle(fontSize: 16)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student.matricule,
                            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                          ),
                          if (isAuthenticated && authDetails != null) ...[
                            Text(
                              'Présent à ${authDetails['exactTime']}',
                              style: TextStyle(
                                fontSize: 12, 
                                color: Colors.green[700], 
                                fontWeight: FontWeight.bold
                              ),
                            ),
                            Text(
                              _getMethodDisplayName(authDetails['verificationMethod']),
                              style: TextStyle(
                                fontSize: 11, 
                                color: _getMethodColor(authDetails['verificationMethod']), 
                                fontStyle: FontStyle.italic
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Color.fromARGB(255, 12, 93, 158)),
                        onPressed: () {
                          _showErrorSnackBar('Fonctionnalité en cours de développement');
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Icône améliorée avec animation et couleurs distinctes
  Widget _buildEnhancedAuthenticationIcon(Map<String, dynamic>? authDetails) {
    if (authDetails == null) {
      return const Icon(Icons.check_circle, color: Colors.green, size: 24);
    }
    
    final verificationMethod = authDetails['verificationMethod'] as String?;
    final confidence = authDetails['confidence'] as double? ?? 0.0;
    
    IconData iconData;
    Color iconColor;
    String tooltip;
    
    switch (verificationMethod) {
      case 'facial_recognition':
        iconData = Icons.face_rounded;
        // Couleur basée sur la confiance
        if (confidence >= 95) {
          iconColor = Colors.blue[800]!;
        } else if (confidence >= 85) {
          iconColor = Colors.blue[600]!;
        } else {
          iconColor = Colors.blue[400]!;
        }
        tooltip = 'Reconnaissance faciale (${confidence.toStringAsFixed(1)}%)';
        break;
      case 'cni_authentication':
        iconData = Icons.credit_card_rounded;
        iconColor = Colors.green[700]!;
        tooltip = 'Authentification CNI (100%)';
        break;
      default:
        iconData = Icons.verified_rounded;
        iconColor = Colors.grey[600]!;
        tooltip = 'Méthode inconnue';
    }
    
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: iconColor.withOpacity(0.3), width: 1),
        ),
        child: Icon(
          iconData,
          color: iconColor,
          size: 20,
        ),
      ),
    );
  }

  String _getMethodDisplayName(String? verificationMethod) {
    switch (verificationMethod) {
      case 'facial_recognition':
        return 'Reconnaissance faciale';
      case 'cni_authentication':
        return 'Authentification CNI';
      default:
        return 'Méthode inconnue';
    }
  }

  Color _getMethodColor(String? verificationMethod) {
    switch (verificationMethod) {
      case 'facial_recognition':
        return Colors.blue[700]!;
      case 'cni_authentication':
        return Colors.green[700]!;
      default:
        return Colors.grey[600]!;
    }
  }

  Widget _buildAttendanceStats() {
    final presentCount = _authenticationStatus.length;
    final absentCount = _totalStudents - presentCount;
    final attendanceRate = _totalStudents > 0
        ? ((presentCount / _totalStudents) * 100).toStringAsFixed(1)
        : '0.0';

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistiques de présence',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatCard('Présents', presentCount.toString(), Icons.check_circle, AppColors.success),
                _buildStatCard('Absents', absentCount.toString(), Icons.person_off, AppColors.error),
                _buildStatCard('Taux', '$attendanceRate%', Icons.percent, AppColors.info),
              ],
            ),
            const SizedBox(height: 16),
            _buildReportButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontSize: 14, color: color.withOpacity(0.8)),
          ),
        ],
      ),
    );
  }

  Widget _buildReportButton() {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RapportSeance(session: _session),
            ),
          );
        },
        icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
        label: const Text('RAPPORT', style: TextStyle(color: Colors.white)),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.secondary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}