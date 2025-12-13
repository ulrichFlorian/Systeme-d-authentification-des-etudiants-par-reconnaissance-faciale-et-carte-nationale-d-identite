import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:zauthentik/src/services/session_service.dart';
import 'package:zauthentik/src/utils/constants.dart';

class SupervisorStatsWidget extends StatelessWidget {
  final String supervisorId;

  const SupervisorStatsWidget({Key? key, required this.supervisorId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<List<DocumentSnapshot>>(
          future: SessionService().getSessionsBySupervisor(supervisorId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(child: Text('Erreur de chargement des statistiques'));
            }
            final sessions = snapshot.data ?? [];
            final stats = _calculateStats(sessions);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vos Statistiques',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCard('En cours', stats['en_cours']!, Colors.green),
                    _buildStatCard('Programmées', stats['programme']!, Colors.amber),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatCard('Terminées', stats['termine']!, Colors.blue),
                    _buildStatCard('Total', stats['total']!, Colors.grey),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Map<String, int> _calculateStats(List<DocumentSnapshot> sessions) {
    int enCours = 0;
    int programme = 0;
    int termine = 0;
    int annule = 0;

    for (var doc in sessions) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['STATUT'] ?? 'unknown';
      switch (status) {
        case 'en_cours':
          enCours++;
          break;
        case 'programme':
          programme++;
          break;
        case 'termine':
          termine++;
          break;
        case 'annule':
          annule++;
          break;
      }
    }

    return {
      'en_cours': enCours,
      'programme': programme,
      'termine': termine,
      'annule': annule,
      'total': enCours + programme + termine + annule,
    };
  }

  Widget _buildStatCard(String title, int count, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: color,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}