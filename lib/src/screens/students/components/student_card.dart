// lib/src/screens/students/components/student_card.dart
import 'package:flutter/material.dart';
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/utils/constants.dart';

enum StudentCardDisplayMode {
  list,
  grid,
}

class StudentCard extends StatelessWidget {
  final StudentModel student;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final StudentCardDisplayMode displayMode;

  const StudentCard({
    Key? key,
    required this.student,
    required this.onTap,
    required this.onDelete,
    this.displayMode = StudentCardDisplayMode.list,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return displayMode == StudentCardDisplayMode.list
        ? _buildListCard(context)
        : _buildGridCard(context);
  }

  Widget _buildListCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar or Photo
                _buildAvatar(),
                const SizedBox(width: 16),
                
                // Student Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${student.nom} ${student.prenom}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        student.matricule,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildInfoChip(
                            icon: Icons.school,
                            label: student.niveau,
                            color: AppColors.info,
                          ),
                          const SizedBox(width: 8),
                          _buildInfoChip(
                            icon: student.sexe.toLowerCase() == 'masculin' ? Icons.male : Icons.female,
                            label: student.sexe,
                            color: student.sexe.toLowerCase() == 'masculin' ? AppColors.info : AppColors.tertiary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // État d'enrôlement
                      _buildInfoChip(
                        icon: Icons.fingerprint,
                        label: _getEnrollmentStatus(),
                        color: _getEnrollmentColor(),
                      ),
                    ],
                  ),
                ),
                
                // Actions
                _buildActions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGridCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingMedium),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Avatar or Photo
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.success.withOpacity(0.5),
                      width: 2,
                    ),
                  ),
                  child: student.photoUrl != null && student.photoUrl!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(40),
                          child: Image.network(
                            student.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Center(
                                child: Text(
                                  _getInitials(),
                                  style: TextStyle(
                                    color: AppColors.success,
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      : Center(
                          child: Text(
                            _getInitials(),
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                
                // Student name
                Text(
                  "${student.nom} ${student.prenom}",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                
                // Matricule
                Text(
                  student.matricule,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMedium,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                
                // Info row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildInfoChip(
                      icon: Icons.school,
                      label: student.niveau,
                      color: AppColors.info,
                    ),
                    const SizedBox(width: 8),
                    _buildInfoChip(
                      icon: student.sexe.toLowerCase() == 'masculin' ? Icons.male : Icons.female,
                      label: student.sexe,
                      color: student.sexe.toLowerCase() == 'masculin' ? AppColors.info : AppColors.tertiary,
                    ),
                  ],
                ),
                
                // État d'enrôlement
                const SizedBox(height: 8),
                _buildInfoChip(
                  icon: Icons.fingerprint,
                  label: _getEnrollmentStatus(),
                  color: _getEnrollmentColor(),
                ),
                
                // Actions row (suppression de l'icône de modification)
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Suppression du bouton d'édition
                    IconButton(
                      icon: const Icon(Icons.delete, size: 20),
                      color: AppColors.error,
                      onPressed: onDelete,
                      tooltip: 'Supprimer',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.success.withOpacity(0.5),
          width: 2,
        ),
      ),
      child: student.photoUrl != null && student.photoUrl!.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Image.network(
                student.photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Text(
                      _getInitials(),
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            )
          : Center(
              child: Text(
                _getInitials(),
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusXSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Column(
      children: [
        IconButton(
          icon: const Icon(Icons.delete, size: 20),
          color: AppColors.error,
          onPressed: onDelete,
          tooltip: 'Supprimer',
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(8),
        ),
      ],
    );
  }

  String _getInitials() {
    final nom = student.nom.isNotEmpty ? student.nom[0].toUpperCase() : '';
    final prenom = student.prenom.isNotEmpty ? student.prenom[0].toUpperCase() : '';
    return '$nom$prenom';
  }

  /// Détermine l'état d'enrôlement de l'étudiant
  String _getEnrollmentStatus() {
    bool hasFacialData = student.facialData != null
      && student.facialData!['embeddings'] != null
      && (student.facialData!['embeddings'] as List).isNotEmpty;
    bool hasCniData = student.cniData != null && student.cniData!.isNotEmpty;
    
    if (hasFacialData && hasCniData) {
      return 'Facial + CNI';
    } else if (hasFacialData) {
      return 'Facial';
    } else if (hasCniData) {
      return 'CNI';
    } else {
      return 'Non enrôlé';
    }
  }

  /// Retourne la couleur correspondant à l'état d'enrôlement
  Color _getEnrollmentColor() {
    String status = _getEnrollmentStatus();
    switch (status) {
      case 'Facial + CNI':
        return Colors.green;
      case 'Facial':
        return Colors.blue;
      case 'CNI':
        return Colors.orange;
      case 'Non enrôlé':
      default:
        return Colors.grey;
    }
  }
}