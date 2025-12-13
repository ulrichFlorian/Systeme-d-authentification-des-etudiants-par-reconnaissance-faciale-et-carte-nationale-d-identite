// lib/src/screens/sessions/components/stats_widget.dart
import 'package:flutter/material.dart';
import 'package:zauthentik/src/utils/constants.dart';

class StatsWidget extends StatelessWidget {
  final int totalSessions;
  final int sessionsEnCours;
  final int sessionsProgrammees;
  final int sessionsTerminees;
  final int sessionsAnnulees;

  const StatsWidget({
    Key? key,
    required this.totalSessions,
    required this.sessionsEnCours,
    required this.sessionsProgrammees,
    required this.sessionsTerminees,
    this.sessionsAnnulees = 0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.analytics,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Statistiques',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 100,
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    title: 'Programmées',
                    value: sessionsProgrammees,
                    icon: Icons.schedule,
                    color: Colors.amber,
                  ),
                ),
                Expanded(
                  child: _buildStatCard(
                    title: 'En cours',
                    value: sessionsEnCours,
                    icon: Icons.play_circle_fill,
                    color: Colors.green,
                  ),
                ),
                Expanded(
                  child: _buildStatCard(
                    title: 'Terminées',
                    value: sessionsTerminees,
                    icon: Icons.check_circle,
                    color: Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildStatCard(
                    title: 'Total',
                    value: totalSessions,
                    icon: Icons.event_note,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(seconds: 1),
            builder: (context, value, child) {
              return Text(
                '$value',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              );
            },
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: color.withOpacity(0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}