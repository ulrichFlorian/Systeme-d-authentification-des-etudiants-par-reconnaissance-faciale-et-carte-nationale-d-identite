import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/dashboard/surveillant_dashboard.dart';
import 'package:zauthentik/src/services/auth_service.dart';
import 'package:zauthentik/src/services/session_service.dart';
import 'package:zauthentik/src/services/student_service.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/services/supervisor_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart' show rootBundle;

class RapportSeance extends StatefulWidget {
  final SessionModel session;

  const RapportSeance({
    Key? key,
    required this.session,
  }) : super(key: key);

  @override
  _RapportSeanceState createState() => _RapportSeanceState();
}

class _RapportSeanceState extends State<RapportSeance> {
  bool _isLoading = false;
  bool _isGeneratingReport = false;
  List<Map<String, dynamic>> _studentsData = [];
  late SessionModel _session;
  final TextEditingController _commentsController = TextEditingController();
  Map<String, bool> _authenticationStatus = {};

  @override
  void initState() {
    super.initState();
    _session = widget.session;
    _commentsController.text = _session.comments;
    _fetchStudentsData();
    _fetchAuthenticationStatus();
  }

  Future<void> _updateSessionStatus(String newStatus) async {
    setState(() => _isLoading = true);
    try {
      if (newStatus == 'termine') {
        await _downloadAndShareReport();
      }

      await FirebaseFirestore.instance
          .collection('SESSIONS')
          .doc(_session.id)
          .update({
        'STATUT': newStatus,
        'DATE_MODIFICATION': Timestamp.now(),
        'COMMENTS': _commentsController.text,
      });

      if (newStatus == 'termine') {
        await SessionService().updateSessionEndTime(_session.id);
        final doc = await FirebaseFirestore.instance
            .collection('SESSIONS')
            .doc(_session.id)
            .get();
        if (doc.exists) {
          _session = SessionModel.fromMap(doc.data()!, doc.id);
        }
      }

      setState(() {
        _session = _session.copyWith(
          status: newStatus,
          modificationDate: Timestamp.now(),
          comments: _commentsController.text,
        );
      });

      if (newStatus == 'termine' && !mounted) return;
      if (newStatus == 'termine') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => SupervisorDashboard(
              supervisor: SupervisorData(
                id: _session.surveillantIds.isNotEmpty ? _session.surveillantIds.first : '',
                name: '',
                email: '',
                phone: '',
              ),
            ),
          ),
        );
      }

      _showSuccessSnackBar('Statut mis à jour à "${newStatus == 'termine' ? 'Terminée' : newStatus == 'en_cours' ? 'En cours' : 'Programmée'}"');
    } catch (e) {
      _showErrorSnackBar('Erreur: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _requestStoragePermission() async {
    try {
      final status = await Permission.storage.status;
      if (!status.isGranted) {
        await Permission.storage.request();
      }
    } catch (e) {
      debugPrint('Permission error: $e');
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        _showErrorSnackBar('Storage permission required to save reports');
      }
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

  Future<void> _fetchAuthenticationStatus() async {
    try {
      _authenticationStatus.clear();
      final snapshot = await FirebaseFirestore.instance
          .collection('SESSION_ATTENDANCE')
          .where('sessionId', isEqualTo: _session.id)
          .get();
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final matricule = data['matricule'] as String?;
        if (matricule != null) {
          _authenticationStatus[matricule] = true;
        }
      }
      setState(() {});
    } catch (e) {
      _showErrorSnackBar('Erreur lors du chargement des statuts: $e');
    }
  }

  Future<void> _fetchStudentsData() async {
    setState(() => _isLoading = true);
    try {
      final students = await _fetchStudentsForSession();
      
      final authSnapshot = await FirebaseFirestore.instance
          .collection('SESSION_ATTENDANCE')
          .where('sessionId', isEqualTo: widget.session.id)
          .get();

      final authDetails = authSnapshot.docs.fold(<String, Map<String, dynamic>>{}, (map, doc) {
        final data = doc.data();
        final matricule = data['matricule'] as String?;
        if (matricule != null) {
          map[matricule] = {
            'timestamp': data['timestamp'] as Timestamp?,
            'verificationMethod': data['verificationMethod'] as String? ?? 'unknown',
            'exactTime': data['exactTime'] as String? ?? '--:--:--',
            'date': data['date'] as String? ?? '--/--/----',
            'confidence': data['confidence'] as double? ?? 0.0,
            'source': data['source'] as String? ?? 'unknown',
            'studentName': data['studentName'] as String? ?? '',
          };
        }
        return map;
      });

      final studentsData = students.map((student) {
        final matricule = student.matricule;
        final authInfo = authDetails[matricule];
        final isPresent = authDetails.containsKey(matricule);
        
        return {
          'matricule': matricule,
          'nom': student.nom,
          'prenom': student.prenom,
          'present': isPresent,
          'timestamp': authInfo?['timestamp'],
          'verificationMethod': authInfo?['verificationMethod'] ?? 'unknown',
          'exactTime': authInfo?['exactTime'] ?? '--:--:--',
          'date': authInfo?['date'] ?? '--/--/----',
          'confidence': authInfo?['confidence'] ?? 0.0,
          'source': authInfo?['source'] ?? 'unknown',
          'studentName': authInfo?['studentName'] ?? '${student.prenom} ${student.nom}',
        };
      }).toList();

      setState(() {
        _studentsData = studentsData;
      });
    } catch (e) {
      _showErrorSnackBar('Erreur lors du chargement des données: $e');
    } finally {
      setState(() => _isLoading = false);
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
        await _fetchStudentsData();
      } else {
        _showErrorSnackBar('Session introuvable');
      }
    } catch (e) {
      _showErrorSnackBar('Erreur: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _downloadAndShareReport() async {
    try {
      setState(() => _isGeneratingReport = true);
      
      await _requestStoragePermission();
      
      final pdf = pw.Document();
      List<String> supervisorNames = [];
      
      try {
        supervisorNames = await SupervisorService.getSupervisorNames(
          widget.session.surveillantIds.isEmpty ? [] : widget.session.surveillantIds
        );
      } catch (e) {
        supervisorNames = ["Informations non disponibles"];
      }

      final logoBytes = await rootBundle.load('assets/images/logo.png');
      final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Image(logoImage, width: 80, height: 80),
                  pw.Text(
                    'Rapport de séance - ${widget.session.name}',
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Surveillants: ${supervisorNames.join(", ")}',
                style: const pw.TextStyle(fontSize: 12),
              ),
              pw.Divider(),
            ],
          ),
          build: (pw.Context context) => [
            pw.Text(
              'Détails de la session',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            _buildPdfInfoRow('Matière', widget.session.subject),
            _buildPdfInfoRow('Date', widget.session.date),
            _buildPdfInfoRow('Heure debut', widget.session.startime),
            _buildPdfInfoRow('Heure fin', widget.session.endtime),
            _buildPdfInfoRow('Salle', widget.session.room),
            _buildPdfInfoRow('Faculté', widget.session.faculty),
            _buildPdfInfoRow('Département', widget.session.department),
            _buildPdfInfoRow('Niveau', widget.session.level),
            pw.SizedBox(height: 20),
            pw.Text(
              'Liste des étudiants',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.Table.fromTextArray(
              headers: ['No', 'Matricule', 'Nom', 'Prénom', 'Présence', 'Méthode', 'Heure exacte'],
              data: List.generate(_studentsData.length, (index) {
                final student = _studentsData[index];
                final verificationMethod = student['verificationMethod'] as String? ?? 'unknown';
                final exactTime = student['exactTime'] as String? ?? '--:--:--';
                
                String methodText = 'Inconnue';
                switch (verificationMethod) {
                  case 'facial_recognition':
                    methodText = 'faciale';
                    break;
                  case 'cni_authentication':
                    methodText = 'CNI';
                    break;
                  default:
                    methodText = 'Inconnue';
                }
                
                final presenceIcon = _session.status == 'termine' && !student['present']
                    ? '❌ '
                    : '';
                    
                return [
                  (index + 1).toString(),
                  student['matricule'],
                  '$presenceIcon${student['nom']}',
                  student['prenom'],
                  student['present'] ? 'Présent' : 'Absent',
                  methodText,
                  exactTime,
                ];
              }),
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Statistiques d\'authentification',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 10),
            _buildAuthenticationStatsPDF(),
            pw.SizedBox(height: 20),
            pw.Text(
              'Commentaires',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              _commentsController.text.isEmpty ? 'Aucun commentaire' : _commentsController.text,
              style: const pw.TextStyle(fontSize: 12),
            ),
          ],
        ),
      );

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/rapport_${widget.session.id}.pdf');
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Rapport de séance - ${widget.session.name}',
      );

      _showSuccessSnackBar('Rapport téléchargé et partagé avec succès');
    } catch (e) {
      _showErrorSnackBar('Erreur lors du téléchargement du rapport: $e');
    } finally {
      setState(() => _isGeneratingReport = false);
    }
  }

  pw.Widget _buildPdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Row(
        children: [
          pw.Container(
            width: 100,
            child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ),
          pw.Text(': $value'),
        ],
      ),
    );
  }

  pw.Column _buildAuthenticationStatsPDF() {
    final facialCount = _studentsData.where((s) => 
        s['present'] == true && s['verificationMethod'] == 'facial_recognition').length;
    final cniCount = _studentsData.where((s) => 
        s['present'] == true && s['verificationMethod'] == 'cni_authentication').length;
    final totalPresent = _studentsData.where((s) => s['present'] == true).length;
    final totalStudents = _studentsData.length;
    
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Total étudiants: $totalStudents'),
        pw.Text('Total présents: $totalPresent'),
        pw.Text('Total absents: ${totalStudents - totalPresent}'),
        pw.SizedBox(height: 10),
        pw.Text('Répartition par méthode d\'authentification:'),
        pw.Text('- Reconnaissance faciale: $facialCount'),
        pw.Text('- Authentification CNI: $cniCount'),
        if (totalPresent > 0) ...[
          pw.SizedBox(height: 5),
          pw.Text('Pourcentages:'),
          pw.Text('- Reconnaissance faciale: ${((facialCount / totalPresent) * 100).toStringAsFixed(1)}%'),
          pw.Text('- Authentification CNI: ${((cniCount / totalPresent) * 100).toStringAsFixed(1)}%'),
        ],
      ],
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
        margin: const EdgeInsets.all(12),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapport de séance'),
        backgroundColor: AppColors.secondary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshSessionData,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _isGeneratingReport ? null : _downloadAndShareReport,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.paddingMedium),
              child: AnimationLimiter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: AnimationConfiguration.toStaggeredList(
                    duration: AppDurations.medium,
                    childAnimationBuilder: (widget) => SlideAnimation(
                      verticalOffset: 50.0,
                      child: FadeInAnimation(child: widget),
                    ),
                    children: [
                      _buildHeaderCard(),
                      const SizedBox(height: AppSizes.paddingMedium),
                      _buildDetailsCard(),
                      const SizedBox(height: AppSizes.paddingMedium),
                      _buildSupervisorsCard(),
                      const SizedBox(height: AppSizes.paddingMedium),
                      _buildAuthenticationStatsCard(),
                      const SizedBox(height: AppSizes.paddingMedium),
                      _buildStudentsList(),
                      const SizedBox(height: AppSizes.paddingMedium),
                      _buildCommentsCard(),
                      const SizedBox(height: AppSizes.paddingMedium),
                      if (_session.status == 'en_cours')
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isLoading
                                ? null
                                : () => _updateSessionStatus('termine'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.info,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Terminer la session',
                                    style: TextStyle(fontSize: 16, color: Colors.white),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildHeaderCard() {
    return Card(
      elevation: AppSizes.elevationMedium,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.session.name,
                      style: AppTextStyles.heading2,
                    ),
                    const SizedBox(height: AppSizes.paddingSmall),
                    Text(
                      widget.session.subject,
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textLight),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(_session.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    border: Border.all(color: _getStatusColor(_session.status)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getStatusIcon(_session.status), 
                        size: AppSizes.iconSmall, 
                        color: _getStatusColor(_session.status)
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _getStatusText(_session.status),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: _getStatusColor(_session.status),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'termine':
        return AppColors.success;
      case 'en_cours':
        return AppColors.info;
      default:
        return AppColors.warning;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'termine':
        return Icons.check_circle;
      case 'en_cours':
        return Icons.play_circle_fill;
      default:
        return Icons.schedule;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'termine':
        return 'Terminée';
      case 'en_cours':
        return 'En cours';
      default:
        return 'Programmée';
    }
  }

  Widget _buildDetailsCard() {
    return Card(
      elevation: AppSizes.elevationMedium,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Détails de la séance',
              style: AppTextStyles.heading3,
            ),
            const SizedBox(height: AppSizes.paddingMedium),
            _buildInfoRow('Date', widget.session.date),
            _buildInfoRow('Heure de début', widget.session.startime),
            _buildInfoRow('Heure de fin', widget.session.endtime),
            _buildInfoRow('Salle', widget.session.room),
            _buildInfoRow('Niveau', widget.session.level),
            _buildInfoRow('Faculté', widget.session.faculty),
            _buildInfoRow('Département', widget.session.department),
          ],
        ),
      ),
    );
  }

  Widget _buildSupervisorsCard() {
    return Card(
      elevation: AppSizes.elevationMedium,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Surveillants présents',
              style: AppTextStyles.heading3,
            ),
            const SizedBox(height: AppSizes.paddingMedium),
            FutureBuilder<List<String>>(
              future: SupervisorService.getSupervisorNames(
                widget.session.surveillantIds.isEmpty ? [] : widget.session.surveillantIds
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Text('Aucun surveillant assigné', style: TextStyle(color: AppColors.textLight));
                }
                return Column(
                  children: snapshot.data!.map((name) => ListTile(
                        leading: const Icon(Icons.person, color: AppColors.primary),
                        title: Text(name, style: AppTextStyles.bodyLarge),
                        trailing: const Icon(Icons.check_circle, color: AppColors.success),
                      )).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthenticationStatsCard() {
    return Card(
      elevation: AppSizes.elevationMedium,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistiques d\'authentification',
              style: AppTextStyles.heading3,
            ),
            const SizedBox(height: AppSizes.paddingMedium),
            _buildAuthenticationStatsUI(),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthenticationStatsUI() {
    final facialCount = _studentsData.where((s) => 
        s['present'] == true && s['verificationMethod'] == 'facial_recognition').length;
    final cniCount = _studentsData.where((s) => 
        s['present'] == true && s['verificationMethod'] == 'cni_authentication').length;
    final totalPresent = _studentsData.where((s) => s['present'] == true).length;
    final totalStudents = _studentsData.length;
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatCard('Total', totalStudents.toString(), Icons.people, AppColors.primary),
            _buildStatCard('Présents', totalPresent.toString(), Icons.check_circle, AppColors.success),
            _buildStatCard('Absents', (totalStudents - totalPresent).toString(), Icons.person_off, AppColors.error),
          ],
        ),
        const SizedBox(height: AppSizes.paddingMedium),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatCard('faciale', facialCount.toString(), Icons.face, Colors.blue),
            _buildStatCard('CNI', cniCount.toString(), Icons.credit_card, Colors.green),
          ],
        ),
        if (totalPresent > 0) ...[
          const SizedBox(height: AppSizes.paddingMedium),
          Text(
            'Répartition des méthodes d\'authentification:',
            style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSizes.paddingSmall),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                'faciale: ${((facialCount / totalPresent) * 100).toStringAsFixed(1)}%',
                style: AppTextStyles.bodySmall.copyWith(color: Colors.blue),
              ),
              Text(
                'CNI: ${((cniCount / totalPresent) * 100).toStringAsFixed(1)}%',
                style: AppTextStyles.bodySmall.copyWith(color: Colors.green),
              ),
            ],
          ),
        ],
      ],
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
            style: TextStyle(fontSize: 12, color: color.withOpacity(0.8)),
            textAlign: TextAlign.center,
          ),
        ],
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
            _studentsData.isEmpty
                ? const Center(
                    child: Text(
                      'Aucun étudiant',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _studentsData.length,
                    itemBuilder: (context, index) {
                      final student = _studentsData[index];
                      final studentName = '${student['prenom']} ${student['nom']}';
                      final isAuthenticated = student['present'] as bool;
                      final verificationMethod = student['verificationMethod'] as String?;
                      final exactTime = student['exactTime'] as String?;
                      final confidence = student['confidence'] as double? ?? 0.0;
                      
                      return ListTile(
                        leading: isAuthenticated
                            ? _buildEnhancedAuthenticationIcon(verificationMethod, confidence)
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
                              student['matricule'] as String,
                              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                            ),
                            if (isAuthenticated) ...[
                              Text(
                                'Présent à $exactTime',
                                style: TextStyle(fontSize: 12, color: Colors.green[700], fontWeight: FontWeight.bold),
                              ),
                              Text(
                                _getMethodDisplayName(verificationMethod),
                                style: TextStyle(fontSize: 11, color: _getMethodColor(verificationMethod), fontStyle: FontStyle.italic),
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
                  ),
          ],
        ),
      ),
    );
  }

  /// Icône améliorée avec couleurs distinctes et design moderne
  Widget _buildEnhancedAuthenticationIcon(String? verificationMethod, double confidence) {
    IconData iconData;
    Color iconColor;
    String tooltip;
    
    switch (verificationMethod) {
      case 'facial_recognition':
        iconData = Icons.face_rounded;
        // Couleur basée sur la confiance pour reconnaissance faciale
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
        return 'faciale';
      case 'cni_authentication':
        return 'CNI';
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

  Widget _buildCommentsCard() {
    return Card(
      elevation: AppSizes.elevationMedium,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Commentaires',
              style: AppTextStyles.heading3,
            ),
            const SizedBox(height: AppSizes.paddingMedium),
            TextField(
              controller: _commentsController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Entrez vos commentaires sur la séance...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingSmall),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textLight,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentsController.dispose();
    super.dispose();
  }
}