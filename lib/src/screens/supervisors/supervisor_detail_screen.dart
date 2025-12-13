// lib/src/screens/supervisors/supervisor_detail_screen.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zauthentik/src/models/supervisor_model.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/services/session_service.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';
import 'package:zauthentik/src/screens/supervisors/supervisor_edit_screen.dart';

class SupervisorDetailScreen extends StatefulWidget {
  final SupervisorModel supervisor;

  const SupervisorDetailScreen({
    Key? key,
    required this.supervisor,
  }) : super(key: key);

  @override
  State<SupervisorDetailScreen> createState() => _SupervisorDetailScreenState();
}

class _SupervisorDetailScreenState extends State<SupervisorDetailScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  
  late SupervisorModel _supervisor;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _supervisor = widget.supervisor;
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    
    _slideAnimation = Tween<double>(
      begin: 50.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutQuint,
    ));
    
    _animationController.forward();
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  Future<void> _refreshSupervisorData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final doc = await FirebaseFirestore.instance
          .collection('SURVEILLANTS')
          .doc(_supervisor.id)
          .get();
      
      if (doc.exists) {
        setState(() {
          _supervisor = SupervisorModel.fromSnapshot(doc);
          _isLoading = false;
        });
      } else {
        // Le surveillant a été supprimé
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ce surveillant n\'existe plus dans la base de données.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement des données: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _navigateToEditScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SupervisorEditScreen(
          supervisor: _supervisor,
      ),
      ),
    ).then((result) {
      if (result == true) {
        _refreshSupervisorData();
      }
    });
  }

  void _resetPassword() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Réinitialiser le mot de passe'),
        content: const Text(
          'Voulez-vous vraiment réinitialiser le mot de passe de ce surveillant? '
          'Un nouveau mot de passe temporaire sera généré qu\'il devra changer lors de sa prochaine connexion.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
            ),
            child: const Text('Réinitialiser'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Générer un mot de passe temporaire
        const String tempPassword = 'Temp123!';

        // Mettre à jour le mot de passe dans Firestore
        await FirebaseFirestore.instance
            .collection('SURVEILLANTS')
            .doc(_supervisor.id)
            .update({
          'PASSWORD': tempPassword,
          'DATE_MODIFICATION': Timestamp.now(),
        });

        setState(() {
          _supervisor = _supervisor.updatePassword(tempPassword);
          _isLoading = false;
        });

        // Afficher le mot de passe temporaire
        if (mounted) {
          _showPasswordDialog(tempPassword);
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la réinitialisation du mot de passe: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showPasswordDialog(String password) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Mot de passe temporaire'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Un mot de passe temporaire a été généré. '
              'Veuillez le communiquer au surveillant:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary),
              ),
              child: SelectableText(
                password,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background security pattern
          Positioned.fill(
            child: CustomPaint(
              painter: SecurityPatternPainter(
                primaryColor: AppColors.primary,
                secondaryColor: AppColors.secondary,
                opacity: 0.05,
                style: PatternStyle.circuit,
              ),
            ),
          ),
          
          // Main content
          CustomScrollView(
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.paddingLarge),
                  child: AnimatedBuilder(
                    animation: _animationController,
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
                        _buildSupervisorOverview(),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildPersonalInfoCard(),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildAssignedSessionsCard(),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildSecurityCard(),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildSystemInfoCard(),
                        const SizedBox(height: 80), // Space for FAB
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          // Edit FAB
          _buildEditFAB(),
          
          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200.0,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.primary,
      elevation: 0,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          return FlexibleSpaceBar(
            title: Text(
              _supervisor.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                // Background gradient
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: AppColors.primaryGradient,
                    ),
                  ),
                ),
                
                // Pattern
                CustomPaint(
                  painter: AppBarPatternPainter(
                    color: Colors.white,
                    opacity: 0.1,
                  ),
                ),
                
                // Supervisor avatar
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 60.0),
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _getInitials(),
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _refreshSupervisorData,
          tooltip: 'Actualiser',
        ),
      ],
    );
  }
  
  Widget _buildSupervisorOverview() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            _supervisor.supervisorId,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStatusChip(),
            ],
          ),
          if (_supervisor.lastLogin != null) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppColors.textLight,
                ),
                const SizedBox(width: 8),
                Text(
                  'Dernière connexion: ${_formatTimestamp(_supervisor.lastLogin!)}',
                  style: TextStyle(
                    color: AppColors.textLight,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
  
  Widget _buildPersonalInfoCard() {
    return _buildCard(
      title: 'Informations personnelles',
      icon: Icons.person,
      color: AppColors.primary,
      children: [
        _buildInfoRow('Nom', _supervisor.name),
        _buildInfoRow('Email', _supervisor.email),
        _buildInfoRow('Téléphone', _supervisor.phone),
        _buildInfoRow('ID Surveillant', _supervisor.supervisorId),
      ],
    );
  }
  
  Widget _buildAssignedSessionsCard() {
    return _buildCard(
      title: 'Sessions assignées',
      icon: Icons.assignment,
      color: AppColors.info,
      children: [
        FutureBuilder<List<DocumentSnapshot>>(
          future: SessionService().getSessionsBySupervisor(_supervisor.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return ListTile(
                leading: const Icon(Icons.error, color: Colors.red),
                title: const Text('Erreur lors du chargement des sessions'),
                subtitle: Text('Erreur: ${snapshot.error}'),
              );
            }

            final sessions = snapshot.data ?? [];
            // Filtrer les sessions pour exclure celles qui sont terminées
            final activeSessions = sessions.where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final status = data['STATUT'] as String? ?? 'programme';
              return status != 'termine';
            }).toList();

            if (activeSessions.isEmpty) {
              return const Center(
                child: Text(
                  'Aucune session active',
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              );
            }

            return Column(
              children: activeSessions.map((doc) {
                final session = SessionModel.fromSnapshot(doc);
                return ListTile(
                  leading: const Icon(Icons.event, color: AppColors.info),
                  title: Text(session.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Matière: ${session.subject}'),
                      Text('Heure: ${session.startime}'),
                      Text('État: ${session.status}'),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
  
  Widget _buildSecurityCard() {
    return _buildCard(
      title: 'Sécurité',
      icon: Icons.security,
      color: AppColors.warning,
      children: [
        _buildInfoRow(
          'Dernière connexion',
          _supervisor.lastLogin != null
              ? _supervisor.lastLogin!.toDate().toString()
              : 'Jamais',
        ),
        _buildInfoRow(
          'Date de création',
          _supervisor.creationDate.toDate().toString(),
        ),
        if (_supervisor.modificationDate != null)
          _buildInfoRow(
            'Dernière modification',
            _supervisor.modificationDate!.toDate().toString(),
          ),
      ],
    );
  }
  
  Widget _buildSystemInfoCard() {
    return _buildCard(
      title: 'Informations système',
      icon: Icons.info,
      color: AppColors.success,
      children: [
        _buildInfoRow('ID Document', _supervisor.id),
        _buildInfoRow('Statut', _supervisor.lastLogin != null &&
                _supervisor.lastLogin!.toDate().isAfter(
                  DateTime.now().subtract(const Duration(days: 30)),
                )
            ? 'Actif'
            : 'Inactif'),
      ],
    );
  }
  
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label :',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatusChip() {
    final bool isActive = _supervisor.lastLogin != null && 
      _supervisor.lastLogin!.toDate().isAfter(
        DateTime.now().subtract(const Duration(days: 30))
      );
    
    final Color statusColor = isActive ? AppColors.success : AppColors.warning;
    final String statusText = isActive ? 'Actif' : 'Inactif';
    final IconData statusIcon = isActive ? Icons.check_circle : Icons.timelapse;
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(
          color: statusColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            statusIcon,
            size: 16,
            color: statusColor,
          ),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildEditFAB() {
    return Positioned(
      bottom: 20,
      right: 20,
      child: FloatingActionButton.extended(
        onPressed: _navigateToEditScreen,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.edit),
        label: const Text('Modifier'),
      ),
    );
  }
  
  String _getInitials() {
    final parts = _supervisor.name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.length == 1 && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return 'S';
  }
  
  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    
    return '$day/$month/$year à $hour:$minute';
  }
}

// Same AppBarPatternPainter as used elsewhere
class AppBarPatternPainter extends CustomPainter {
  final Color color;
  final double opacity;
  
  AppBarPatternPainter({
    this.color = Colors.white,
    this.opacity = 0.1,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double spacing = 20.0;
    
    // Diagonal line pattern
    for (double i = -size.width; i < size.width * 2; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
    
    // Connection points
    final dotPaint = Paint()
      ..color = color.withOpacity(opacity * 2)
      ..style = PaintingStyle.fill;
    
    final random = math.Random(42);
    
    for (int i = 0; i < 20; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      
      canvas.drawCircle(
        Offset(x, y), 
        1.5, 
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant AppBarPatternPainter oldDelegate) => 
    color != oldDelegate.color ||
    opacity != oldDelegate.opacity;
}