// lib/src/screens/students/student_detail_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/students/biometric_enrollment.dart';
import 'package:zauthentik/src/screens/students/student_edit_screen.dart';
import 'package:zauthentik/src/screens/students/students_management_screen.dart';
import 'package:zauthentik/src/services/student_service.dart';
import 'package:zauthentik/src/utils/app_patterns.dart';
import 'package:zauthentik/src/utils/common_widgets.dart';
import 'package:zauthentik/src/screens/students/cni_enrollment.dart'; 
import 'package:zauthentik/src/screens/students/document_type_selection_screen.dart';

/// Affiche les détails d'un étudiant avec des onglets pour les informations, l'authentification et les présences.
class StudentDetailScreen extends StatefulWidget {
  final StudentModel student;
  final int? initialTabIndex; 

  const StudentDetailScreen({
    Key? key, 
    required this.student,
    this.initialTabIndex, 
  }) : super(key: key);

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;

  late StudentModel _student;
  bool _isLoading = false;
  bool _isEditing = false;
  bool _hasBiometricAuth = false;
  bool _hasIdCardAuth = false;
  int _currentTabIndex = 0;

  final _studentService = StudentService();

 @override
  void initState() {
    super.initState();
    _student = widget.student;
    _hasBiometricAuth = _student.facialData != null
      && _student.facialData!['embeddings'] != null
      && (_student.facialData!['embeddings'] as List).isNotEmpty;
    _hasIdCardAuth = _student.cniData != null && _student.cniData!.isNotEmpty;
    
    // Définir l'onglet initial (1 = Authentification)
    _currentTabIndex = widget.initialTabIndex ?? 0;

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<double>(begin: 30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _animationController.forward();

    // NOUVEAU: Auto-refresh si on arrive sur l'onglet Authentification
    if (_currentTabIndex == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _refreshStudentData();
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Rafraîchit les données de l'étudiant depuis Firestore.
  Future<void> _refreshStudentData() async {
    if (!mounted) return;
    
    setState(() => _isLoading = true);
    
    try {
      // Rafraîchir directement depuis Firestore pour avoir les données les plus récentes
      final doc = await FirebaseFirestore.instance
          .collection('ETUDIANTS')
          .doc(_student.id)
          .get();
      
      if (!mounted) return;
      
      if (doc.exists) {
        final data = doc.data()!;
        
        // Mettre à jour le modèle étudiant avec les nouvelles données
        final updatedStudent = StudentModel(
          id: _student.id,
          matricule: _student.matricule,
          nom: data['NOM'] ?? _student.nom,
          prenom: data['PRENOM'] ?? _student.prenom,
          sexe: data['SEXE'] ?? _student.sexe,
          faculte: data['FACULTE'] ?? _student.faculte,
          departement: data['DEPARTEMENT'] ?? _student.departement,
          filiere: data['FILIERE'] ?? _student.filiere,
          niveau: data['NIVEAU'] ?? _student.niveau,
          email: data['EMAIL'] ?? _student.email,
          telephone: data['TELEPHONE'] ?? _student.telephone,
          photoUrl: data['PHOTO_URL'] ?? _student.photoUrl,
          creationDate: data['DATE_CREATION'] ?? _student.creationDate,
          modificationDate: data['DATE_MODIFICATION'],
          facialData: data['FACIAL_DATA'],
          cniData: data['CNI_DATA'],
        );
        
        setState(() {
          _student = updatedStudent;
          _hasBiometricAuth = updatedStudent.facialData != null
            && updatedStudent.facialData!['embeddings'] != null
            && (updatedStudent.facialData!['embeddings'] as List).isNotEmpty;
          _hasIdCardAuth = updatedStudent.cniData != null && updatedStudent.cniData!.isNotEmpty;
          _isLoading = false;
          // Conserver l'onglet actuel lors du refresh
        });
        
        // Invalider le cache du service
        _studentService.invalidateCache(_student.id);
        
      } else {
        if (mounted) {
          Navigator.pop(context);
          AppWidgets.showErrorSnackBar(context, 'Cet étudiant n\'existe plus.');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppWidgets.showErrorSnackBar(context, 'Erreur lors du chargement: $e');
      }
    }
  }

  /// Navigue vers l'écran d'édition.
  void _navigateToEditScreen() async {
    final updated = await Navigator.push(
      context,
      AppWidgets.buildSlideTransitionRoute(StudentEditScreen(student: _student)),
    );
    if (updated == true) _refreshStudentData();
  }

  /// Démarre l'enrôlement biométrique.
  void _startBiometricEnrollment() async {
    if (_student.matricule.isEmpty) {
      AppWidgets.showErrorSnackBar(context, 'Matricule manquant.');
      return;
    }
    
    AppWidgets.showInfoDialog(
      context: context,
      title: 'Enrôlement biométrique',
      content: 'Vérification et enregistrement des données faciales pour l\'authentification.',
      primaryButtonText: 'Commencer',
      primaryAction: () async {
        if (!mounted) return;
        Navigator.of(context).pop(); // Fermer le dialog

        try {
          // CORRECTION: Navigation directe sans attendre de retour
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BiometricEnrollment(
                matricule: _student.matricule,
                studentName: '${_student.nom} ${_student.prenom}',
                etudiant: _student,
                onEnrollmentComplete: (success) {
                  debugPrint('Enrôlement biométrique en cours: $success');
                },
              ),
            ),
          );
        } catch (e) {
          if (mounted) {
            AppWidgets.showErrorSnackBar(context, 'Erreur lors de l\'enrôlement biométrique: ${e.toString()}');
          }
        }
      },
    );
  }

  void _startIdCardEnrollment() async {
    if (_student.matricule.isEmpty) {
      AppWidgets.showErrorSnackBar(context, 'Matricule manquant.');
      return;
    }

    AppWidgets.showInfoDialog(
      context: context,
      title: 'Enregistrement de Pièce d\'identité',
      content: 'Capture et analyse des informations de la piece d\'identité.',
      primaryButtonText: 'Continuer',
      primaryAction: () async {
        if (!mounted) return;
        Navigator.of(context).pop(); // Fermer le dialog

        try {
          // CORRECTION: Navigation directe sans attendre de retour
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DocumentTypeSelectionScreen(
                student: _student,
                onEnrollmentComplete: (success) {
                  debugPrint('CNI en cours d\'enregistrement: $success');
                },
              ),
            ),
          );
        } catch (e) {
          if (mounted) {
            AppWidgets.showErrorSnackBar(
              context, 
              'Erreur lors de l\'enrôlement: ${e.toString()}'
            );
          }
        }
      },
    );
  }

  /// Réinitialise les données d'authentification.
  void _resetAuthentication() async {
    AppWidgets.showInfoDialog(
      context: context,
      title: 'Réinitialiser l\'authentification',
      content: 'Supprimer toutes les données d\'authentification ? Cette action est irréversible.',
      primaryButtonText: 'Réinitialiser',
      isDanger: true,
      primaryAction: () async {
        setState(() => _isLoading = true);
        try {
          await FirebaseFirestore.instance.collection('ETUDIANTS').doc(_student.id).update({
            'FACIAL_DATA': null,
            'CNI_DATA': null,
            'DATE_MODIFICATION': Timestamp.now(),
          });
          _studentService.invalidateCache(_student.id);

          // Relire les données depuis Firestore pour garantir la fraîcheur
          final doc = await FirebaseFirestore.instance
              .collection('ETUDIANTS')
              .doc(_student.id)
              .get();

          if (doc.exists) {
            final data = doc.data()!;
            setState(() {
              _student = StudentModel(
                id: _student.id,
                matricule: _student.matricule,
                nom: data['NOM'] ?? _student.nom,
                prenom: data['PRENOM'] ?? _student.prenom,
                sexe: data['SEXE'] ?? _student.sexe,
                faculte: data['FACULTE'] ?? _student.faculte,
                departement: data['DEPARTEMENT'] ?? _student.departement,
                filiere: data['FILIERE'] ?? _student.filiere,
                niveau: data['NIVEAU'] ?? _student.niveau,
                email: data['EMAIL'] ?? _student.email,
                telephone: data['TELEPHONE'] ?? _student.telephone,
                photoUrl: data['PHOTO_URL'] ?? _student.photoUrl,
                creationDate: data['DATE_CREATION'] ?? _student.creationDate,
                modificationDate: data['DATE_MODIFICATION'],
                facialData: data['FACIAL_DATA'],
                cniData: data['CNI_DATA'],
              );
              _hasBiometricAuth = _student.facialData != null
                && _student.facialData!['embeddings'] != null
                && (_student.facialData!['embeddings'] as List).isNotEmpty;
              _hasIdCardAuth = _student.cniData != null && _student.cniData!.isNotEmpty;
              _isLoading = false;
            });
          } else {
            setState(() => _isLoading = false);
            AppWidgets.showErrorSnackBar(context, 'Étudiant introuvable.');
          }
          AppWidgets.showSuccessSnackBar(context, 'Authentification réinitialisée.');
        } catch (e) {
          setState(() => _isLoading = false);
          AppWidgets.showErrorSnackBar(context, 'Erreur lors de la réinitialisation: $e');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FC),
      body: Stack(
        children: [
          CustomPaint(
            painter: SecurityPatternPainter(
              primaryColor: const Color(0xFF1E3A8A),
              secondaryColor: const Color(0xFF2563EB),
              opacity: 0.05,
              style: PatternStyle.diagonal,
            ),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: AnimatedBuilder(
                      animation: _fadeAnimation,
                      builder: (context, child) => Opacity(
                        opacity: _fadeAnimation.value,
                        child: Transform.translate(
                          offset: Offset(0, _slideAnimation.value),
                          child: child,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTabsBar(),
                          const SizedBox(height: 20),
                          _buildTabContent(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isLoading)
            AppWidgets.buildLoadingOverlay(),
        ],
      ),
      floatingActionButton: _isEditing
          ? FloatingActionButton(
              onPressed: _navigateToEditScreen,
              backgroundColor: const Color(0xFF1E3A8A),
              child: const Icon(Icons.save),
            )
          : null,
    );
  }

  /// Construit la barre d'application avec un avatar et un dégradé.
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 300.0,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF1E3A8A),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios),
        onPressed: () {
          // Navigation vers StudentsManagementScreen au lieu de pop()
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const StudentsManagementScreen(),
            ),
          );
        },
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _refreshStudentData,
          tooltip: 'Actualiser',
        ),
        if (!_isEditing)
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => setState(() => _isEditing = true),
            tooltip: 'Modifier',
          ),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final percent = (constraints.maxHeight - kToolbarHeight) / (300.0 - kToolbarHeight);
          final avatarSize = 150 * (percent.clamp(0.4, 1.0));
          return FlexibleSpaceBar(
            title: percent < 0.4
                ? Text(
                    '${_student.nom} ${_student.prenom}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  )
                : null,
            background: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                    ),
                  ),
                ),
                CustomPaint(painter: AppBarPatternPainter()),
                SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Hero(
                        tag: 'avatar_${_student.id}',
                        child: Container(
                          width: avatarSize,
                          height: avatarSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                            image: _student.photoUrl?.isNotEmpty == true
                                ? DecorationImage(
                                    image: NetworkImage(_student.photoUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: _student.photoUrl?.isEmpty != false
                              ? Center(
                                  child: Text(
                                    _getInitials(),
                                    style: TextStyle(
                                      fontSize: avatarSize * 0.4,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF1E3A8A),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (percent > 0.6) ...[
                        Text(
                          '${_student.nom} ${_student.prenom}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.badge, size: 16, color: Colors.white),
                              const SizedBox(width: 6),
                              Text(
                                'Matricule: ${_student.matricule}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (percent > 0.8 && (_hasBiometricAuth || _hasIdCardAuth)) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_hasBiometricAuth)
                              AppWidgets.buildBadge(
                                icon: Icons.face,
                                label: 'Authentification faciale',
                                color: Colors.blue,
                              ),
                            if (_hasBiometricAuth && _hasIdCardAuth) const SizedBox(width: 8),
                            if (_hasIdCardAuth)
                              AppWidgets.buildBadge(
                                icon: Icons.credit_card,
                                label: 'CNI enregistrée',
                                color: Colors.green,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Construit la barre d'onglets.
  Widget _buildTabsBar() {
    return AppWidgets.buildTabsBar(
      tabs: const [
        {'title': 'Informations', 'icon': Icons.info_outline},
        {'title': 'Authentification', 'icon': Icons.security},
        {'title': 'Présences', 'icon': Icons.history},
      ],
      currentIndex: _currentTabIndex,
      onTap: (index) => setState(() => _currentTabIndex = index),
    );
  }

  /// Construit le contenu de l'onglet actif.
  Widget _buildTabContent() {
    switch (_currentTabIndex) {
      case 0:
        return _buildInformationsTab();
      case 1:
        return _buildAuthenticationTab();
      case 2:
        return _buildPresencesTab();
      default:
        return const SizedBox();
    }
  }

  /// Construit l'onglet des informations.
  Widget _buildInformationsTab() {
    return AppWidgets.buildInfoCard(
      title: 'Informations personnelles',
      icon: Icons.person,
      color: const Color(0xFF1E3A8A),
      children: [
        AppWidgets.buildInfoRow('Nom', _student.nom),
        AppWidgets.buildInfoRow('Prénom', _student.prenom),
        AppWidgets.buildInfoRow('Sexe', _student.sexe),
      ],
      additionalSections: [
        {
          'title': 'Informations académiques',
          'icon': Icons.school,
          'color': const Color(0xFF2563EB),
          'children': [
            AppWidgets.buildInfoRow('Faculté', _student.faculte),
            AppWidgets.buildInfoRow('Département', _student.departement),
            AppWidgets.buildInfoRow('Niveau', _student.niveau),
          ],
        },
        {
          'title': 'Coordonnées',
          'icon': Icons.contact_mail,
          'color': Colors.green,
          'children': [
            AppWidgets.buildInfoRow('Email', _student.email),
            AppWidgets.buildInfoRow('Téléphone', _student.telephone),
          ],
        },
        {
          'title': 'Informations système',
          'icon': Icons.info,
          'color': Colors.grey,
          'children': [
            AppWidgets.buildInfoRow('Date de création', _formatTimestamp(_student.creationDate)),
            if (_student.modificationDate != null)
              AppWidgets.buildInfoRow(
                  'Dernière modification', _formatTimestamp(_student.modificationDate!)),
            AppWidgets.buildInfoRow('ID', _student.id),
          ],
        },
      ],
    );
  }

  /// Construit l'onglet d'authentification.
  Widget _buildAuthenticationTab() {
    return Column(
      children: [
        AppWidgets.buildAuthCard(
          title: 'Authentification faciale',
          icon: Icons.face,
          isActive: _hasBiometricAuth,
          description:
              'Vérifie l\'identité de l\'étudiant via la reconnaissance faciale pour les évaluations.',
          buttonText: _hasBiometricAuth ? 'Enrôlement terminé' : 'Démarrer l\'enrôlement',
          buttonIcon: _hasBiometricAuth ? Icons.check_circle : Icons.add,
          onButtonPressed: _hasBiometricAuth ? null : _startBiometricEnrollment,
          activeColor: Colors.blue,
        ),
        const SizedBox(height: 16),
        AppWidgets.buildAuthCard(
          title: 'Carte Nationale d\'Identité',
          icon: Icons.credit_card,
          isActive: _hasIdCardAuth,
          description: 'Vérifie l\'identité via la carte d\'identité pour les évaluations.',
          buttonText: _hasIdCardAuth ? 'CNI enregistrée' : 'Enregistrer la CNI',
          buttonIcon: _hasIdCardAuth ? Icons.check_circle : Icons.add,
          onButtonPressed: _hasIdCardAuth ? null : _startIdCardEnrollment,
          activeColor: Colors.green,
        ),
        if (_hasBiometricAuth || _hasIdCardAuth) ...[
          const SizedBox(height: 16),
          AppWidgets.buildActionCard(
            title: 'Actions d\'authentification',
            actions: [
              AppWidgets.buildActionTile(
                icon: Icons.refresh,
                title: 'Réinitialiser l\'authentification',
                subtitle: 'Efface toutes les données d\'authentification.',
                onTap: _resetAuthentication,
                iconColor: Colors.red,
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Construit l'onglet des présences.
  Widget _buildPresencesTab() {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('SESSION_ATTENDANCE')
          .where('studentId', isEqualTo: _student.id)
          .orderBy('date', descending: true)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return AppWidgets.buildErrorWidget('Erreur lors du chargement des présences.');
        }
        final presences = snapshot.data?.docs ?? [];
        if (presences.isEmpty) {
          return AppWidgets.buildEmptyWidget('Aucune présence enregistrée.');
        }
        return AppWidgets.buildInfoCard(
          title: 'Historique des présences',
          icon: Icons.history,
          color: const Color(0xFF1E3A8A),
          children: presences
              .map((doc) => AppWidgets.buildPresenceItem(doc.data() as Map<String, dynamic>))
              .toList(),
        );
      },
    );
  }

  /// Obtient les initiales de l'étudiant.
  String _getInitials() {
    final nom = _student.nom.isNotEmpty ? _student.nom[0].toUpperCase() : '';
    final prenom = _student.prenom.isNotEmpty ? _student.prenom[0].toUpperCase() : '';
    return '$nom$prenom';
  }

  /// Formate un timestamp en chaîne lisible.
  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    return DateFormat('dd/MM/yyyy à HH:mm').format(date);
  }
}

// Classe pour le painter de l'AppBar (à ajouter si elle n'existe pas)
class AppBarPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..strokeWidth = 1;

    final path = Path();
    
    // Dessiner un motif géométrique subtil
    for (int i = 0; i < 10; i++) {
      final y = (size.height / 10) * i;
      path.moveTo(0, y);
      path.lineTo(size.width, y + 20);
    }
    
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}