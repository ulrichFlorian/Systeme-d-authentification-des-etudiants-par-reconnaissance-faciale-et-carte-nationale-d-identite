// lib/src/screens/sessions/components/calendar_view.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/services/services.dart';

class CalendarView extends StatefulWidget {
  final List<SessionModel> sessions;
  final Function(SessionModel) onSessionTap;
  final String supervisorName;

  const CalendarView({
    Key? key,
    required this.sessions,
    required this.onSessionTap,
    required this.supervisorName,
  }) : super(key: key);

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> with SingleTickerProviderStateMixin {
  late DateTime _currentMonth;
  late Map<DateTime, List<SessionModel>> _calendarSessions;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime.now();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    _animationController.forward();
    _initializeCalendar();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CalendarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sessions != oldWidget.sessions) {
      _initializeCalendar();
    }
  }

  void _initializeCalendar() {
    // Créer un map des dates avec les sessions
    final Map<DateTime, List<SessionModel>> calendarSessions = {};
    
    // Initialiser les dates du mois
    final lastDay = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    
    // Initialiser toutes les dates du mois
    for (int i = 0; i < lastDay.day; i++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, i + 1);
      calendarSessions[date] = [];
    }
    
    // Ajouter les sessions à leurs dates respectives
    for (var session in widget.sessions) {
      try {
        final date = DateFormat('dd-MM-yyyy').parse(session.date);
        final normalizedDate = DateTime(date.year, date.month, date.day);
        
        if (normalizedDate.month == _currentMonth.month && 
            normalizedDate.year == _currentMonth.year) {
          if (calendarSessions.containsKey(normalizedDate)) {
            calendarSessions[normalizedDate]!.add(session);
          } else {
            calendarSessions[normalizedDate] = [session];
          }
        }
      } catch (e) {
        // Ignorer les dates non valides
      }
    }
    
    setState(() {
      _calendarSessions = calendarSessions;
    });
  }

  void _goToPreviousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
      _animationController.reset();
      _animationController.forward();
    });
    _initializeCalendar();
  }

  void _goToNextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
      _animationController.reset();
      _animationController.forward();
    });
    _initializeCalendar();
  }

  Future<bool> _isAssignedSurveillant(SessionModel session) async {
    final supervisorNames = await SupervisorService.getSupervisorNames(session.surveillantIds);
    return supervisorNames.any((name) => 
      name.toLowerCase().contains(widget.supervisorName.toLowerCase())
    );
  }

  void _showSessionsForDate(DateTime date, List<SessionModel> sessions) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(20),
            ),
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return Column(
                children: [
                  // Poignée de glissement
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  
                  // Titre
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.event,
                            color: AppColors.secondary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(date),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                            Text(
                              '${sessions.length} session${sessions.length > 1 ? 's' : ''}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Liste des sessions
                  Expanded(
                    child: sessions.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.event_busy,
                                size: 64,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Aucune session pour cette date',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: sessions.length,
                          itemBuilder: (context, index) {
                            final session = sessions[index];
                            return FutureBuilder<bool>(
                              future: _isAssignedSurveillant(session),
                              builder: (context, snapshot) {
                                final isAssignedSurveillant = snapshot.data ?? false;
                                
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: _getStatusColor(session.status).withOpacity(0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.pop(context);
                                      widget.onSessionTap(session);
                                    },
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          // Status indicator
                                          _buildStatusIndicator(session.status),
                                          const SizedBox(width: 12),
                                          
                                          // Session information
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  session.name,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  children: [
                                                    Icon(
                                                      Icons.access_time,
                                                      size: 14,
                                                      color: Colors.grey[600],
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      session.startime,
                                                      style: TextStyle(
                                                        color: Colors.grey[700],
                                                        fontWeight: FontWeight.w500,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Text(
                                                        session.subject,
                                                        style: TextStyle(
                                                          color: Colors.grey[600],
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Row(
                                                  children: [
                                                    Icon(
                                                      Icons.person,
                                                      size: 14,
                                                      color: Colors.grey[600],
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Expanded(
                                                      child: FutureBuilder<List<String>>(
                                                        future: SupervisorService.getSupervisorNames(session.surveillantIds),
                                                        builder: (context, snapshot) {
                                                          final supervisorNames = snapshot.data ?? ['Chargement...'];
                                                          return Text(
                                                            supervisorNames.join(', '),
                                                            style: TextStyle(
                                                              color: Colors.grey[600],
                                                              fontWeight: isAssignedSurveillant ? FontWeight.w500 : FontWeight.normal,
                                                            ),
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                          );
                                                        },
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (session.room.isNotEmpty)
                                                  Padding(
                                                    padding: const EdgeInsets.only(top: 2),
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.location_on,
                                                          size: 14,
                                                          color: Colors.grey[600],
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          'Salle: ${session.room}',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: Colors.grey[600],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          
                                          // Forward arrow for navigation
                                          if (isAssignedSurveillant)
                                            const Icon(
                                              Icons.arrow_forward_ios,
                                              size: 16,
                                              color: AppColors.secondary,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: child,
        );
      },
      child: Container(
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
            // Titre du mois avec navigation
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: Icon(Icons.chevron_left, color: AppColors.secondary),
                  onPressed: _goToPreviousMonth,
                  tooltip: 'Mois précédent',
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: AppColors.secondary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getFormattedMonthYear(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(Icons.chevron_right, color: AppColors.secondary),
                  onPressed: _goToNextMonth,
                  tooltip: 'Mois suivant',
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Jours de la semaine
            Row(
              children: ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'].map((day) {
                return Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            
            // Grille du calendrier
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: lastDayOfMonth.day + _getFirstDayOffset(firstDayOfMonth),
              itemBuilder: (context, index) {
                // Offset pour commencer par le bon jour de la semaine
                final offset = _getFirstDayOffset(firstDayOfMonth);
                
                // Avant le premier jour du mois, afficher des cellules vides
                if (index < offset) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }
                
                // Jour du mois
                final dayNumber = index - offset + 1;
                final date = DateTime(_currentMonth.year, _currentMonth.month, dayNumber);
                final today = DateTime.now();
                final isToday = date.year == today.year && 
                                date.month == today.month && 
                                date.day == today.day;
                
                // Obtenir les sessions pour cette date
                final sessions = _calendarSessions[date] ?? [];
                
                return Container(
                  decoration: BoxDecoration(
                    color: isToday 
                        ? AppColors.secondary.withOpacity(0.1) 
                        : (dayNumber % 2 == 0 ? Colors.white : Colors.grey.withOpacity(0.03)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isToday 
                          ? AppColors.secondary
                          : sessions.isNotEmpty 
                              ? Colors.blueGrey.shade200 
                              : Colors.grey.shade200,
                      width: isToday ? 2 : 1,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: () => _showSessionsForDate(date, sessions),
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayNumber.toString(),
                            style: TextStyle(
                              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                              color: isToday ? AppColors.secondary : Colors.black87,
                            ),
                          ),
                          if (sessions.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusColorForSessions(sessions),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Text(
                                sessions.length.toString(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            
            // Légende
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildCalendarLegendItem('Programmée', Colors.amber),
                const SizedBox(width: 16),
                _buildCalendarLegendItem('En cours', Colors.green),
                const SizedBox(width: 16),
                _buildCalendarLegendItem('Terminée', Colors.blue),
                const SizedBox(width: 16),
                _buildCalendarLegendItem('Annulée', Colors.red),
              ],
            ),
            
            // Statistiques du mois
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.secondary.withOpacity(0.1),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Total pour ${_getFormattedMonthYear()}: ${_getTotalSessionsForMonth()} sessions',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w500,
                      ),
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
  
  String _getFormattedMonthYear() {
    return DateFormat('MMMM yyyy', 'fr_FR').format(_currentMonth);
  }
  
  int _getTotalSessionsForMonth() {
    int total = 0;
    _calendarSessions.values.forEach((sessions) {
      total += sessions.length;
    });
    return total;
  }
  
  Widget _buildCalendarLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }
  
  Widget _buildStatusIndicator(String status) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _getStatusColor(status).withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        _getStatusIcon(status),
        color: _getStatusColor(status),
        size: 24,
      ),
    );
  }
  
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'en_cours':
        return Colors.green;
      case 'programme':
        return Colors.amber;
      case 'termine':
        return Colors.blue;
      case 'annule':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
  
  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'en_cours':
        return Icons.play_circle_fill;
      case 'programme':
        return Icons.event;
      case 'termine':
        return Icons.check_circle;
      case 'annule':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }
  
  int _getFirstDayOffset(DateTime firstDay) {
    // 0 est lundi dans le DateTime.weekday (contrairement au calendrier américain où 0 est dimanche)
    int weekday = firstDay.weekday;
    
    // Adapter pour que lundi soit le premier jour de la semaine
    return weekday - 1;
  }
  
  Color _getStatusColorForSessions(List<SessionModel> sessions) {
    // Prioriser les statuts : en_cours > programme > termine > annule
    bool hasEnCours = false;
    bool hasProgramme = false;
    bool hasTermine = false;
    bool hasAnnule = false;
    
    for (var session in sessions) {
      final status = session.status;
      
      if (status == 'en_cours') {
        hasEnCours = true;
      } else if (status == 'programme') {
        hasProgramme = true;
      } else if (status == 'termine') {
        hasTermine = true;
      } else if (status == 'annule') {
        hasAnnule = true;
      }
    }
    
    if (hasEnCours) return Colors.green;
    if (hasProgramme) return Colors.amber;
    if (hasTermine) return Colors.blue;
    if (hasAnnule) return Colors.red;
    return Colors.grey;
  }
}