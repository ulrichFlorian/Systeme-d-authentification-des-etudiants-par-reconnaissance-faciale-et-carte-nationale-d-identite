import 'package:flutter/material.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/screens/sessions/session_edit_screen.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/services/supervisor_service.dart';

class SessionCardAdmin extends StatelessWidget {
  final SessionModel session;
  final VoidCallback editmanage;
  final VoidCallback onDelete;
  final bool isGridMode; // Ajout d'un paramètre pour gérer l'affichage en mode grille

  const SessionCardAdmin({
    Key? key,
    required this.session,
    required this.editmanage,
    required this.onDelete,
    //required this.onStatusUpdate,
    this.isGridMode = false, // Par défaut, mode liste
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Déterminer le statut, la couleur et l'icône
    Color statusColor;
    IconData statusIcon;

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
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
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
              // En-tête : Statut et heure
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Cercle de statut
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
                  // Heure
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

              // Nom de la session (code)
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

              // Matière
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

              // Salle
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

              // Niveau, département et faculté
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

              // Surveillants (déplacés ici)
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

                // Boutons d'action (non affichés en mode grille pour économiser de l'espace)
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        'Modifier',
                        Icons.edit,
                        Colors.blue,
                        editmanage,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildActionButton(
                        'Supprimer',
                        Icons.delete_outline,
                        Colors.red,
                        onDelete,
                      ),
                    ),
                  ],
                ),
              ],

              if (isGridMode) ...[
                const Spacer(),
                // Boutons d'action compacts pour le mode grille
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SessionEditScreen(),
                          ),
                        );
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                      onPressed: onDelete,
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