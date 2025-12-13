// lib/src/screens/dashboard/supervisor_dashboard.dart
import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:intl/intl.dart';
import 'package:zauthentik/src/screens/auth/login_screen.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/services/auth_service.dart';
import 'package:zauthentik/src/services/services.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';
import 'package:zauthentik/src/screens/sessions/components/session_card.dart';
import 'package:zauthentik/src/screens/sessions/components/session_filters.dart';
import 'package:zauthentik/src/screens/sessions/session_detail_screen.dart';
import 'package:zauthentik/src/screens/sessions/components/calendar_view.dart';


class SupervisorDashboard extends StatefulWidget {
  final SupervisorData supervisor;

  const SupervisorDashboard({
    Key? key,
    required this.supervisor,
  }) : super(key: key);

  @override
  State<SupervisorDashboard> createState() => _SupervisorDashboardState();
}

class _SupervisorDashboardState extends State<SupervisorDashboard> with TickerProviderStateMixin {
  // Controllers
  late TabController _tabController;
  late AnimationController _tabAnimationController;
  late AnimationController _fadeAnimationController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // Search
  String _searchQuery = '';
  late FocusNode _searchFocusNode;
  
  // Filters
  bool _isFilterMenuOpen = false;
  String _selectedFaculty = 'Tous';
  String _selectedDepartment = 'Tous';
  String _selectedFiliere = 'Tous';
  String _selectedLevel = 'Tous';
  
  // View mode
  bool _isCalendarView = false;
  
  // Data
  List<SessionModel> _sessions = [];
  bool _isLoading = true;
  bool _isScanning = false;

  // Animation values
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    print('Supervisor Document ID in Dashboard: ${widget.supervisor.id}'); // Log pour confirmer id    
    // Initialize tab controller
    _tabController = TabController(length: 4, vsync: this);
    
    // Focus node for search
    _searchFocusNode = FocusNode();
    _searchFocusNode.addListener(_onSearchFocusChange);
    
    // Tab animation controller
    _tabAnimationController = AnimationController(
      duration: AppDurations.medium,
      vsync: this,
    );
    
    // Tab change listener
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _tabAnimationController.reset();
        _tabAnimationController.forward();
      }
    });
    
    // Fade animation controller
    _fadeAnimationController = AnimationController(
      duration: AppDurations.extraLong,
      vsync: this,
    );
    
    // Animation setup
    _fadeAnimation = CurvedAnimation(
      parent: _fadeAnimationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeAnimationController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
    ));
    
    
    // Start initial animations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tabAnimationController.forward();
      _fadeAnimationController.forward();
    });
    
    // Fetch sessions
    _fetchSessions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tabAnimationController.dispose();
    _fadeAnimationController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchFocusChange() {
    setState(() {});
  }
  
  Future<void> _fetchSessions() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Récupérer les sessions depuis Firestore
      final QuerySnapshot sessionsSnapshot = await FirebaseFirestore.instance
          .collection('SESSIONS')
          .orderBy('DATE', descending: false)
          .get();

      final List<SessionModel> fetchedSessions = sessionsSnapshot.docs
          .map((doc) => SessionModel.fromFirestore(
                doc.id,
                doc.data() as Map<String, dynamic>,
              ))
          .toList();
    
    setState(() {
        _sessions = fetchedSessions;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors de la récupération des sessions: $e');
      setState(() {
        _isLoading = false;
        _sessions = [];
      });
      _showErrorSnackBar('Erreur lors du chargement des sessions');
    }
  }

  List<SessionModel> _filteredSessions(String status) {
    return _sessions.where((session) {
      // Status filter
      final matchesStatus = status == 'tous' || session.status == status;
      
      // Text search filter
      final matchesSearch = _searchQuery.isEmpty || 
          session.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          session.subject.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          session.surveillantIds.any((id) => id.toLowerCase().contains(_searchQuery.toLowerCase()));
      
      // Additional filters
      final matchesFaculty = _selectedFaculty == 'Tous' || 
                            session.faculty == _selectedFaculty;
      
      final matchesDepartment = _selectedDepartment == 'Tous' || 
                               session.department == _selectedDepartment;

      final matchesFiliere = _selectedFiliere == 'Tous' ||
                              session.filiere == _selectedFiliere;
      
      final matchesLevel = _selectedLevel == 'Tous' || 
                          session.level == _selectedLevel;
      
      // Combine all filters
      return matchesStatus && matchesSearch && 
             matchesFaculty && matchesDepartment && matchesFiliere && matchesLevel;
    }).toList();
  }

  void _resetFilters() {
    setState(() {
      _selectedFaculty = 'Tous';
      _selectedDepartment = 'Tous';
      _selectedFiliere = 'Tous';
      _selectedLevel = 'Tous';
      _searchController.clear();
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _fadeAnimationController,
              builder: (context, child) {
                return Opacity(
                  opacity: _fadeAnimationController.value * 0.1,
                  child: CustomPaint(
                    painter: SecurityPatternPainter(
                      primaryColor: AppColors.secondary,
                      secondaryColor: AppColors.primary,
                      opacity: 0.05,
                      style: PatternStyle.shield,
                    ),
                  ),
                );
              },
            ),
          ),
          
          CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildAppBar(),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.paddingMedium, 
                    AppSizes.paddingSmall, 
                    AppSizes.paddingMedium, 
                    AppSizes.paddingMedium
                  ),
                  child: AnimatedBuilder(
                    animation: _fadeAnimation,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeCard(),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildScanCard(),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildStatisticsWidget(),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildSearchField(),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildViewToggle(),
                        if (_isFilterMenuOpen) ...[
                          _buildFiltersWidget(),
                        ],
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildTabBar(),
                        const SizedBox(height: AppSizes.paddingSmall),
                        _buildSessionsView(),
                        const SizedBox(height: 100), // Bottom spacing
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSessionList(String status) {
  final sessions = _filteredSessions(status);
  
  if (sessions.isEmpty) {
    return _buildEmptyState(status);
  }
  
  final Map<String, List<SessionModel>> groupedSessions = {};
  
  for (var session in sessions) {
    if (!groupedSessions.containsKey(session.date)) {
      groupedSessions[session.date] = [];
    }
    groupedSessions[session.date]!.add(session);
  }
  
  final sortedDates = groupedSessions.keys.toList()..sort((a, b) {
    try {
      final dateA = DateFormat('dd-MM-yyyy').parse(a);
      final dateB = DateFormat('dd-MM-yyyy').parse(b);
      return dateA.compareTo(dateB);
    } catch (e) {
      return a.compareTo(b);
    }
  });
  
  return AnimationLimiter(
    child: ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        final dateStr = sortedDates[index];
        final dateSessions = groupedSessions[dateStr]!;
        
        return AnimationConfiguration.staggeredList(
          position: index,
          duration: const Duration(milliseconds: 375),
          child: SlideAnimation(
            verticalOffset: 50.0,
            child: FadeInAnimation(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 8, top: 16),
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
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '(${dateSessions.length} session${dateSessions.length > 1 ? 's' : ''})',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...dateSessions.map((session) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SessionCard(
                      session: session,
                      onTap: () => _navigateToSessionDetails(session),
                      onDelete: () => _deleteSession(session.id),
                      onStatusUpdate: (newStatus) => _updateSessionStatus(session.id, newStatus),
                      supervisorDocId: widget.supervisor.id, // Changement ici : utiliser l'ID du document Firestore
                    ),
                  )).toList(),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

  Widget _buildEmptyState(String status) {
    IconData icon;
    String message;
    Color iconColor;
    
    switch (status) {
      case 'en_cours':
        icon = Icons.play_circle_outline;
        iconColor = Colors.blue;
        message = _searchQuery.isNotEmpty || _selectedFaculty != 'Tous' || 
                 _selectedDepartment != 'Tous' || _selectedFiliere != 'Tous' || 
                 _selectedLevel != 'Tous'
                 ? 'Aucune session en cours ne correspond à vos critères de recherche'
                 : 'Aucune session n\'est en cours actuellement';
        break;
      case 'programme':
        icon = Icons.event_available;
        iconColor = Colors.green;
        message = _searchQuery.isNotEmpty || _selectedFaculty != 'Tous' || 
                 _selectedDepartment != 'Tous' || _selectedFiliere != 'Tous' || 
                 _selectedLevel != 'Tous'
                 ? 'Aucune session programmée ne correspond à vos critères de recherche'
                 : 'Aucune session n\'est programmée pour le moment';
        break;
      case 'termine':
        icon = Icons.check_circle_outline;
        iconColor = Colors.grey;
        message = _searchQuery.isNotEmpty || _selectedFaculty != 'Tous' || 
                 _selectedDepartment != 'Tous' || _selectedFiliere != 'Tous' || 
                 _selectedLevel != 'Tous'
                 ? 'Aucune session terminée ne correspond à vos critères de recherche'
                 : 'Aucune session terminée n\'est disponible';
        break;
      case 'annule':
        icon = Icons.cancel;
        iconColor = Colors.red;
        message = _searchQuery.isNotEmpty || _selectedFaculty != 'Tous' || 
                 _selectedDepartment != 'Tous' || _selectedFiliere != 'Tous' || 
                 _selectedLevel != 'Tous'
                 ? 'Aucune session annulée ne correspond à vos critères de recherche'
                 : 'Aucune session annulée n\'est disponible. Les sessions annulées ne peuvent pas être modifiées.';
        break;
      default:
        icon = Icons.info_outline;
        iconColor = Colors.grey;
        message = 'Aucune session à afficher';
    }
    
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        padding: const EdgeInsets.all(24),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 64,
              color: iconColor,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textDark,
                height: 1.5,
              ),
            ),
            if (_searchQuery.isNotEmpty || _selectedFaculty != 'Tous' || 
               _selectedDepartment != 'Tous' || _selectedFiliere != 'Tous' || 
               _selectedLevel != 'Tous') ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                child: ElevatedButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Réinitialiser les filtres'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, 
                        vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 180.0,
      floating: false,
      pinned: true,
      stretch: true,
      backgroundColor: AppColors.secondary,
      elevation: 4,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(15),
        ),
      ),
      leading: GestureDetector(
        onTap: _showProfileModal,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Hero(
            tag: 'supervisor_avatar',
            child: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                widget.supervisor.name.isNotEmpty
                    ? widget.supervisor.name[0].toUpperCase()
                    : 'S',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.secondary,
                ),
              ),
            ),
          ),
        ),
      ),
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final double percentage = (constraints.maxHeight - kToolbarHeight) / (180.0 - kToolbarHeight);
          final double parallaxOffset = math.max(0, 20 * (1 - percentage));
          
          return FlexibleSpaceBar(
            titlePadding: const EdgeInsets.only(left: 60, bottom: 16),
            title: AnimatedBuilder(
              animation: _fadeAnimationController,
              builder: (context, child) {
                return Opacity(
                  opacity: Curves.easeInOut.transform(
                    math.min(1.0, _fadeAnimationController.value * 2),
                  ),
                  child: const Text(
                    'Sessions d\'Examens',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      letterSpacing: 0.8,
                    ),
                  ),
                );
              },
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: _fadeAnimationController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, parallaxOffset),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.secondary.withOpacity(0.9),
                              AppColors.secondary,
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Positioned.fill(
                        child: CustomPaint(
                          painter: AppBarPatternPainter(opacity: 0.15),
                        ),
                  ),
                Positioned(
                  top: 40,
                  right: 16,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildActionButton(
                        icon: Icons.notifications_none_rounded,
                        label: 'Notifications',
                        onTap: () => _showSnackBar('Le système de notifications sera bientôt disponible'),
                      ),
                      const SizedBox(width: 8),
                      _buildActionButton(
                        icon: Icons.logout_rounded,
                        label: 'Déconnexion',
                        onTap: _showLogoutDialog,
                      ),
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

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
              Icon(icon, color: Colors.white, size: 20),
                              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
            ),
          );
        }

  void _showProfileModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
            color: Colors.white, 
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.secondary,
                    child: Text(
                      widget.supervisor.name[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
            color: Colors.white, 
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.supervisor.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Surveillant Principal',
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildProfileInfoItem(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: widget.supervisor.email,
                  ),
                  const Divider(height: 32),
                  Row(
          children: [
                      Expanded(
                        child: _buildProfileButton(
                          icon: Icons.edit,
                          label: 'Modifier le profil',
                          onTap: () => _showSnackBar('Module de modification du profil en cours de développement'),
                          isPrimary: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildProfileButton(
                          icon: Icons.lock_reset,
                          label: 'Reset password',
                          onTap: () => _showSnackBar('Module de changement de mot de passe en cours de développement'),
                          isPrimary: false,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileInfoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.secondary, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isPrimary,
  }) {
    return ElevatedButton(
      onPressed: onTap,
                  style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary ? AppColors.secondary : Colors.white,
        foregroundColor: isPrimary ? Colors.white : AppColors.secondary,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        elevation: isPrimary ? 2 : 0,
                    shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: isPrimary ? BorderSide.none : BorderSide(
            color: AppColors.secondary.withOpacity(0.3),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return AnimatedBuilder(
      animation: _fadeAnimationController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            40 * (1 - Curves.easeOutQuint.transform(_fadeAnimationController.value)),
          ),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: AppSizes.paddingMedium),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white,
                  const Color(0xFFF1F5F9),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                  spreadRadius: 0,
                ),
              ],
              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {},
                splashColor: AppColors.secondary.withOpacity(0.05),
                highlightColor: AppColors.secondary.withOpacity(0.05),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Hero(
                        tag: 'supervisor_avatar',
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.secondary.withOpacity(0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.secondary.withOpacity(0.9),
                                AppColors.secondary,
                              ],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white,
                            child: Text(
                              widget.supervisor.name.isNotEmpty
                                  ? widget.supervisor.name[0].toUpperCase()
                                  : 'S',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.secondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Bienvenue,',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                    Icon(
                                      Icons.circle,
                                      size: 8,
                                        color: Colors.green,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'En ligne',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                          color: Colors.green,
                                      ),
                                    ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.supervisor.name,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.secondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.secondary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.secondary.withOpacity(0.2),
                                ),
                              ),
                              child: const Text(
                                'Surveillant Principal',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildScanCard() {
    return AnimatedBuilder(
      animation: _fadeAnimationController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            40 * (1 - Curves.easeOutQuint.transform(_fadeAnimationController.value)),
          ),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.accent.withOpacity(0.9),
                  AppColors.accent,
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _startScan,
                splashColor: Colors.white.withOpacity(0.05),
                highlightColor: Colors.white.withOpacity(0.05),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: _isScanning
                            ? SizedBox(
                                width: 24,
                                height: 24,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 3,
                                ),
                              )
                            : Icon(
                                Icons.qr_code_scanner,
                                color: Colors.white,
                                size: 24,
                              ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Scanner un QR Code',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Scannez le QR Code de la session ou de l\'étudiant pour commencer',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatisticsWidget() {
    // Compter les sessions par statut
    final int totalSessions = _sessions.length;
    final int activeCount = _sessions.where((s) => s.status == 'en_cours').length;
    final int upcomingCount = _sessions.where((s) => s.status == 'programme').length;
    final int completedCount = _sessions.where((s) => s.status == 'termine').length;
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.analytics,
                  size: 20,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 12),
            const Text(
                'Statistiques',
              style: TextStyle(
                  fontSize: 18,
                fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
              ),
            ),
          ],
        ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _buildStatCard(
                      icon: Icons.calendar_today,
                      color: AppColors.secondary,
                      title: 'Total',
                      value: totalSessions.toString(),
                      subtitle: 'Sessions',
                    ),
                    const SizedBox(width: 12),
                    _buildStatCard(
                      icon: Icons.play_circle,
                      color: Colors.blue,
                      title: 'En cours',
                      value: activeCount.toString(),
                      subtitle: 'Sessions',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildStatCard(
                      icon: Icons.event_available,
                      color: Colors.green,
                      title: 'À venir',
                      value: upcomingCount.toString(),
                      subtitle: 'Sessions',
                    ),
                    const SizedBox(width: 12),
                    _buildStatCard(
                icon: Icons.check_circle,
                      color: Colors.grey,
                      title: 'Terminées',
                      value: completedCount.toString(),
                      subtitle: 'Sessions',
          ),
        ],
      ),
              ],
            ),
          ),
        ],
        ),
      );
    }

  Widget _buildStatCard({
    required IconData icon,
    required Color color,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1,
          ),
        ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
              Text(
              value,
                style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: color.withOpacity(0.8),
                fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

  Widget _buildSearchField() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: 'Rechercher une session...',
          hintStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: const Icon(Icons.search, color: AppColors.secondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_searchQuery.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                    });
                  },
                ),
              IconButton(
                icon: Icon(
                  _isFilterMenuOpen ? Icons.filter_list_off : Icons.filter_list,
                  color: _isFilterMenuOpen ? AppColors.secondary : Colors.grey,
                ),
                onPressed: () {
                  setState(() {
                    _isFilterMenuOpen = !_isFilterMenuOpen;
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildViewToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            'Vue calendrier',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _isCalendarView ? AppColors.secondary : Colors.grey[600],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: _isCalendarView,
            onChanged: (value) {
              setState(() {
                _isCalendarView = value;
              });
            },
            activeColor: AppColors.secondary,
            activeTrackColor: AppColors.secondary.withOpacity(0.4),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltersWidget() {
    // Extract unique faculties, departments, and levels from sessions
    final faculties = ['Tous', ..._sessions.map((s) => s.faculty).toSet().toList()];
    final departments = ['Tous', ..._sessions.map((s) => s.department).toSet().toList()];
    final filieres = ['Tous', ..._sessions.map((s) => s.filiere).toSet().toList()];
    final levels = ['Tous', ..._sessions.map((s) => s.level).toSet().toList()];
    final statuses = ['Tous', 'programme', 'en_cours', 'termine'];
    
    return SessionFilters(
      selectedFaculty: _selectedFaculty,
      selectedDepartment: _selectedDepartment,
      selectedFiliere: _selectedFiliere,
      selectedLevel: _selectedLevel,
      selectedStatus: 'Tous', // We use tabs for status, so this is always 'Tous'
      faculties: faculties,
      departments: departments,
      filieres: filieres,
      levels: levels,
      statuses: statuses,
      onFacultyChanged: (value) => setState(() => _selectedFaculty = value),
      onDepartmentChanged: (value) => setState(() => _selectedDepartment = value),
      onFiliereChanged: (value) => setState(() => _selectedFiliere = value),
      onLevelChanged: (value) => setState(() => _selectedLevel = value),
      onStatusChanged: (_) {}, // Not used, we use tabs instead
      onReset: _resetFilters,
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey[600],
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.secondary.withOpacity(0.9),
              AppColors.secondary,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_circle_fill, size: 16),
                const SizedBox(width: 6),
                const Text(
                  '',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                      child: Text(
                    '${_filteredSessions('en_cours').length}',
                        style: const TextStyle(
                      fontSize: 10,
                          fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event, size: 16),
                const SizedBox(width: 6),
                const Text(
                  '',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_filteredSessions('programme').length}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Tab(
                      child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                Icon(Icons.check_circle, size: 16),
                const SizedBox(width: 6),
                const Text(
                  '',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                          ),
                          const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_filteredSessions('termine').length}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.cancel, size: 16),
                            const SizedBox(width: 6),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_filteredSessions('annule').length}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
    );
  }

  Widget _buildSessionsView() {
    if (_isCalendarView) {
      return CalendarView(
        sessions: _sessions.where((session) {
          final matchesSearch = _searchQuery.isEmpty || 
              session.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              session.subject.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              session.surveillantIds.any((id) => id.toLowerCase().contains(_searchQuery.toLowerCase()));
          
          final matchesFaculty = _selectedFaculty == 'Tous' || 
                                session.faculty == _selectedFaculty;
          
          final matchesDepartment = _selectedDepartment == 'Tous' || 
                                   session.department == _selectedDepartment;

          final matchesFiliere = _selectedFiliere == 'Tous' ||
                                  session.filiere == _selectedFiliere;
          
          final matchesLevel = _selectedLevel == 'Tous' || 
                              session.level == _selectedLevel;
          
          return matchesSearch && matchesFaculty && matchesDepartment && matchesFiliere && matchesLevel;
        }).toList(),
        onSessionTap: _navigateToSessionDetails,
        supervisorName: widget.supervisor.name,
      );
    }

    if (_isLoading) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.secondary),
        ),
      );
    }
    
    return Container(
      constraints: const BoxConstraints(
        minHeight: 300,
        maxHeight: 600,
      ),
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildSessionList('en_cours'),
          _buildSessionList('programme'),
          _buildSessionList('termine'),
          _buildSessionList('annule'),
        ],
      ),
    );
  }

  Future<void> _startScan() async {
    // Simulate scanning
    setState(() {
      _isScanning = true;
    });
    
    await Future.delayed(const Duration(seconds: 2));
    
    setState(() {
      _isScanning = false;
    });
    
    _showScanSuccessDialog();
  }
  
  void _showScanSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Text(
              'Scan réussi',
              style: TextStyle(
                color: AppColors.textDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('Scan QR Code réussi !'),
            SizedBox(height: 16),
            Text(
              'Détails identifiés:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('• Session: Examen Mathématiques - L1'),
            Text('• Date: 20 Avril 2025, 10:00'),
            Text('• Salle: A-101'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(color: AppColors.textLight),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              _showSnackBar(
                'Session validée avec succès',
                icon: Icons.check_circle,
              );
            },
            child: const Text('Valider'),
          ),
        ],
      ),
    );
  }

  void _navigateToSessionDetails(SessionModel session) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => SessionDetailScreen(
          session: session,
          sessionId: session.id,
          sessionName: session.name,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);
          
          return SlideTransition(
            position: offsetAnimation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    ).then((_) => _fetchSessions());
  }

  void _deleteSession(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Confirmation'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cette session ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              
              setState(() {
                _sessions.removeWhere((session) => session.id == id);
              });
              
              _showSnackBar(
                'Session supprimée avec succès',
                icon: Icons.delete,
              );
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _updateSessionStatus(String id, String newStatus) {
    setState(() {
      for (int i = 0; i < _sessions.length; i++) {
        if (_sessions[i].id == id) {
          // Create a copy of the session with updated status
          _sessions[i] = _sessions[i].copyWith(
            status: newStatus,
            modificationDate: Timestamp.now(),
          );
          break;
        }
      }
    });
    
    String statusMessage;
    switch (newStatus) {
      case 'en_cours':
        statusMessage = 'démarrée';
        break;
      case 'termine':
        statusMessage = 'terminée';
        break;
      default:
        statusMessage = 'mise à jour';
    }
    
    _showSnackBar(
      'Session $statusMessage avec succès',
      icon: Icons.check_circle,
    );
  }

  void _showLogoutDialog() {
    bool isLoggingOut = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Déconnexion',
                style: TextStyle(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: const Text(
                'Êtes-vous sûr de vouloir vous déconnecter ?',
                style: TextStyle(fontSize: 16),
              ),
              actions: [
                TextButton(
                  onPressed: isLoggingOut
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text(
                    'Annuler',
                    style: TextStyle(color: AppColors.textLight),
                  ),
                ),
                ElevatedButton(
                  onPressed: isLoggingOut
                      ? null
                      : () async {
                          setState(() => isLoggingOut = true);
                          
                          try {
                            // Simulate logout process
                            await Future.delayed(const Duration(seconds: 1));
                            
                            if (!mounted) return;
                            Navigator.of(context).pop();
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Erreur de déconnexion: $e')),
                            );
                            Navigator.pop(context);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: isLoggingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Déconnecter'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _showSnackBar(String message, {IconData icon = Icons.info_outline}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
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
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 5),
      ),
    );
  }

}

// Custom painter for app bar pattern
class AppBarPatternPainter extends CustomPainter {
  final double opacity;
  
  AppBarPatternPainter({this.opacity = 0.2});
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    
    final double spacing = 20.0;
    
    // Draw a grid of small shield-like patterns
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        if ((x / spacing).floor() % 2 == (y / spacing).floor() % 2) {
          final path = Path();
          path.moveTo(x, y);
          path.lineTo(x + 5, y);
          path.lineTo(x + 10, y + 5);
          path.lineTo(x + 5, y + 10);
          path.lineTo(x, y + 5);
          path.close();
          
          canvas.drawPath(path, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}