import 'package:flutter/material.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/screens/sessions/session_detail_screen.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/services/supervisor_service.dart';
import 'package:zauthentik/src/screens/sessions/rapport_seance.dart';

class SessionCard extends StatelessWidget {
  final SessionModel session;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final Function(String) onStatusUpdate;
  final bool isGridMode;
  final String supervisorDocId; // ID du document Firestore du surveillant

  const SessionCard({
    Key? key,
    required this.session,
    required this.onTap,
    required this.onDelete,
    required this.onStatusUpdate,
    required this.supervisorDocId,
    this.isGridMode = false,
  }) : super(key: key);

  Future<bool> _isSupervisorAuthorized(BuildContext context) async {
    try {
      // Ajout de logs pour déboguer
      print('Session ID: ${session.id}');
      print('Supervisor Doc ID: $supervisorDocId');
      print('Surveillant IDs in session: ${session.surveillantIds}');

      // Vérification directe avec les données de la session passée
      final isAuthorized = session.surveillantIds.contains(supervisorDocId);
      print('Is Authorized: $isAuthorized');

      // Si non autorisé, mais que le nom du surveillant apparaît, cela indique une incohérence
      if (!isAuthorized) {
        print('Incohérence détectée : le nom du surveillant apparaît mais l\'ID ne correspond pas.');
      }

      return isAuthorized;
    } catch (e) {
      print('Erreur lors de la vérification: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la vérification: $e'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
  }

  void _showUnauthorizedMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text('Vous n\'êtes pas autorisé à gérer cette session.')),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    IconData statusIcon;
    Color cardBackgroundColor = Colors.white;
    Border? cardBorder;

    switch (session.status) {
      case 'en_cours':
        statusColor = Colors.green;
        statusIcon = Icons.play_circle_fill;
        break;
      case 'programme':
        statusColor = Colors.amber;
        statusIcon = Icons.schedule;
        break;
      case 'termine':
        statusColor = Colors.blue;
        statusIcon = Icons.check_circle;
        break;
      case 'annule':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        cardBackgroundColor = Colors.grey[100]!;
        cardBorder = Border.all(color: Colors.red.withOpacity(0.5), width: 1);
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help;
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: cardBackgroundColor,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: cardBorder,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(isGridMode ? 12 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: isGridMode ? 40 : 50,
                    height: isGridMode ? 40 : 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor.withOpacity(0.2),
                      border: Border.all(color: statusColor, width: 2),
                    ),
                    child: Center(
                      child: Icon(
                        statusIcon,
                        color: statusColor,
                        size: isGridMode ? 20 : 24,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isGridMode ? 8 : 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      session.startime,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: isGridMode ? 14 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                session.name,
                style: TextStyle(
                  fontSize: isGridMode ? 14 : 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                session.subject,
                style: TextStyle(
                  fontSize: isGridMode ? 12 : 14,
                  color: Colors.grey[700],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: isGridMode ? 14 : 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Salle: ${session.room}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: isGridMode ? 12 : 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isGridMode ? 8 : 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getLevelColor(session.level),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      session.level,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${session.faculty} (${session.department})',
                      style: TextStyle(
                        color: Colors.grey[800],
                        fontSize: isGridMode ? 12 : 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Surv:',
                    style: TextStyle(
                      color: Colors.grey[800],
                      fontSize: isGridMode ? 12 : 14,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: FutureBuilder<List<String>>(
                      future: SupervisorService.getSupervisorNames(session.surveillantIds),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
                            ),
                          );
                        }
                        if (snapshot.hasError || !snapshot.hasData) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          snapshot.data!.join(', '),
                          style: TextStyle(
                            color: Colors.grey[800],
                            fontSize: isGridMode ? 12 : 14,
                          ),
                          maxLines: isGridMode ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                        );
                      },
                    ),
                  ),
                ],
              ),
              if (!isGridMode) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        session.status == 'en_cours' ? 'Terminer' : 'Démarrer',
                        session.status == 'en_cours' ? Icons.check : Icons.play_arrow,
                        session.status == 'en_cours' ? Colors.blue : Colors.green,
                        () async {
                          if (session.status == 'annule') {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Impossible de modifier une session annulée.'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          final isAuthorized = await _isSupervisorAuthorized(context);
                          if (!isAuthorized) {
                            _showUnauthorizedMessage(context);
                            return;
                          }
                          if (session.status == 'termine') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RapportSeance(session: session),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => SessionDetailScreen(
                                  session: session,
                                  sessionId: session.id,
                                  sessionName: session.name,
                                ),
                              ),
                            ).then((result) {
                              if (result == true) {
                                onStatusUpdate(session.status == 'en_cours' ? 'termine' : 'en_cours');
                              }
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
              if (isGridMode) ...[
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                      onPressed: session.status == 'annule'
                          ? null
                          : () async {
                              final isAuthorized = await _isSupervisorAuthorized(context);
                              if (!isAuthorized) {
                                _showUnauthorizedMessage(context);
                                return;
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SessionDetailScreen(
                                    session: session,
                                    sessionId: session.id,
                                    sessionName: session.name,
                                  ),
                                ),
                              ).then((result) {
                                if (result == true) {
                                  onStatusUpdate(session.status == 'en_cours' ? 'termine' : 'en_cours');
                                }
                              });
                            },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: session.status == 'annule' ? null : onDelete,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16, color: color),
      label: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        backgroundColor: color.withOpacity(0.1),
      ),
    );
  }

  Color _getLevelColor(String level) {
    switch (level) {
      case 'L1':
        return Colors.blue;
      case 'L2':
        return Colors.green;
      case 'L3':
        return Colors.orange;
      case 'M1':
        return Colors.purple;
      case 'M2':
        return Colors.red;
      case 'DOCTORAT':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }
}