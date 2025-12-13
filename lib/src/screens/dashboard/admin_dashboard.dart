// lib/src/screens/dashboard/admin_dashboard.dart
import 'dart:math' as math;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zauthentik/src/screens/sessions/session_creation_screen.dart';
import 'package:zauthentik/src/screens/sessions/sessions_management_screen.dart';
import 'package:zauthentik/src/screens/students/students_management_screen.dart';
import 'package:zauthentik/src/screens/supervisors/supervisors_management_screen.dart';
import 'package:zauthentik/src/screens/profile/admin_profile_edit_screen.dart';
import 'package:zauthentik/src/screens/profile/admin_password_change_screen.dart';
import 'package:zauthentik/src/services/auth_service.dart';
import 'package:zauthentik/src/services/session_service.dart';
import 'package:zauthentik/src/services/student_service.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';
import 'package:zauthentik/src/screens/auth/login_screen.dart';
import 'package:zauthentik/src/widgets/dashboard_card.dart';

enum PatternStyle {
  hexagonal,
  circuit,
  shield,
  diagonal,
}

class AdminDashboard extends StatefulWidget {
  final AdminData admin;

  const AdminDashboard({
    Key? key,
    required this.admin,
  }) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Animation<double>> _animations = [];
  bool _isExpanded = false;
  
  // Animation for statistics
  late Animation<double> _statsAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late PageController _pageController;
  Timer? _autoScrollTimer;
  Timer? _timer;

  // Statistics variables
  int _totalSupervisors = 0;
  int _totalStudents = 0;
  int _totalSessions = 0;
  int _activeSessions = 0;
  bool _isLoadingStats = true;
  int _currentPage = 0;

  // Scroll controller for parallax effects
  final ScrollController _scrollController = ScrollController();
  
  // Services
  final SessionService _sessionService = SessionService();
  final StudentService _studentService = StudentService();

  // Features list
  late List<Map<String, dynamic>> _features;

  @override
  void initState() {
    super.initState();
    
    // Initialize features
    _features = [
  {
    'title': 'Surveillance',
    'icon': Icons.supervisor_account,
    'color': AppColors.primary,
    'description': 'Gestion des comptes',
    'onTap': () => const SupervisorsManagementScreen(),
  },
  {
    'title': 'Étudiants',
    'icon': Icons.school,
    'color': AppColors.success,
    'description': 'Gestion des dossiers',
    'onTap': () => const StudentsManagementScreen(),
  },
  {
    'title': 'Sessions',
    'icon': Icons.event_note,
    'color': AppColors.info,
    'description': 'Examens et contrôles',
    'onTap': () => const SessionsManagementScreen(),
  },
  {
    'title': 'Sécurité',
    'icon': Icons.shield,
    'color': AppColors.error,
    'description': 'Paramètres système',
    'onTap': () {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Module de sécurité en cours de développement'),
          duration: Duration(seconds: 3),
        ),
      );
      return null; // Retourner null pour indiquer qu'il n'y a pas de navigation
    },
  },
];

    _pageController = PageController(viewportFraction: 0.85);
    
    // Delayed initialization
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _pageController = PageController(
          viewportFraction: 0.85,
          initialPage: 0,
        );
      });
    });

    // Setup animations
    _controller = AnimationController(
      duration: AppDurations.extraLong,
      vsync: this,
    );
    
    // Main animation for page elements
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
    ));
    
    // Setup auto scroll
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_currentPage < _features.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: AppDurations.medium,
          curve: Curves.easeInOutQuart,
        );
      }
    });

    // Animations for option cards
    for (int i = 0; i < _features.length; i++) {
      final startInterval = 0.2 + (i * 0.1);
      final endInterval = startInterval + 0.2;
      
      _animations.add(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            startInterval,
            endInterval,
            curve: Curves.easeOutQuart,
          ),
        ),
      );
    }
    
    // Specific animation for statistics
    _statsAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 0.7, curve: Curves.elasticOut),
    );
    
    // Listener for parallax effects
    _scrollController.addListener(() {
      setState(() {
      });
    });

    // Load statistics
    _loadStatistics();
    
    // Start animation after initial build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.forward();
    });

    // Start auto scroll
    _startAutoScroll();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _autoScrollTimer?.cancel();
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        setState(() {
          _currentPage = (_currentPage + 1) % _features.length;
        });
      }
    });
  }

  // Load statistics
  Future<void> _loadStatistics() async {
    setState(() {
      _isLoadingStats = true;
    });
    
    try {
      // Fetch actual data using services
      final studentsCount = await _studentService.getStudentsCount();
      
      // Get sessions data
      final sessionsCount = await _sessionService.getSessionsCount();
      final sessionsCountByStatus = await _sessionService.getSessionsCountByStatus();
      
      // Update state with real data
      setState(() {
        _totalStudents = studentsCount;
        _totalSessions = sessionsCount;
        _activeSessions = sessionsCountByStatus['en_cours'] ?? 0;
        _totalSupervisors = 12; // Could be fetched from a supervisor service
        _isLoadingStats = false;
      });
    } catch (e) {
      print('Error loading statistics: $e');
      
      // Fallback to sample data if fetch fails
      setState(() {
        _totalSupervisors = 12;
        _totalStudents = 0;
        _totalSessions = 0;
        _activeSessions = 0;
        _isLoadingStats = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Configure system UI to adapt to theme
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
          // Background security pattern
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: _controller.value * 0.1,
                  child: CustomPaint(
                    painter: SecurityPatternPainter(
                      primaryColor: AppColors.primary,
                      secondaryColor: AppColors.secondary,
                      opacity: 0.05,
                      style: PatternStyle.hexagonal,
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
                    0, 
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
                        _buildStatsRow(),
                        const SizedBox(height: AppSizes.paddingXLarge),
                        _buildSectionHeader(AppStrings.usersModule),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildDashboardGrid(),
                        const SizedBox(height: AppSizes.paddingXLarge),
                        _buildSectionHeader('Activité récente'),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildRecentActivityList(),
                        const SizedBox(height: AppSizes.paddingXLarge),
                        _buildSectionHeader('Profil'),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _buildInfoCard(),
                        const SizedBox(height: 100), // Space for bottom of screen
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          // Add session floating action button
          _buildFloatingActionButton(),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: AppTextStyles.heading3.copyWith(
              color: AppColors.primary,
              letterSpacing: 0.5,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.1),
                  offset: const Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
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
      stretch: true,
      backgroundColor: AppColors.primary,
      elevation: 0,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          // Parallax effect for background
          final double percentage = (constraints.maxHeight - kToolbarHeight) / (200.0 - kToolbarHeight);
          final double parallaxOffset = math.max(0, 30 * (1 - percentage));
          
          return FlexibleSpaceBar(
            titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
            title: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Opacity(
                  opacity: Curves.easeInOut.transform(
                    math.min(1.0, _controller.value * 2),
                  ),
                  child: const Text(
                    'Tableau de Bord',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      letterSpacing: 0.8,
                    ),
                  ),
                );
              },
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                // Background gradient
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, parallaxOffset),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: AppColors.primaryGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                
                // Security pattern background
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _controller.value * 0.3,
                        child: CustomPaint(
                          painter: AppBarPatternPainter(),
                        ),
                      );
                    },
                  ),
                ),
                
                // Security icon watermark
                Positioned(
                  right: 30,
                  bottom: 50,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _controller.value * 0.2,
                        child: const Icon(
                          Icons.shield,
                          size: 100,
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                ),
                
                // Additional design elements
                Positioned(
                  right: -30,
                  top: -30,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                
                // System status badge
                Positioned(
                  top: 40,
                  right: 16,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: Curves.elasticOut.transform(
                          math.min(1.0, _controller.value * 1.5),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.statusOnline.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(AppSizes.radiusXLarge),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.security,
                                size: AppSizes.iconSizeSmall,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                'Système sécurisé',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        }
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.notifications_none_rounded, 
            color: Colors.white, 
            size: AppSizes.iconSizeLarge
          ),
          splashRadius: 24,
          onPressed: () {
            // Show notifications
            _showSnackBar(
              'Le système de notifications sera bientôt disponible',
              icon: Icons.info_outline,
            );
          },
        ),
        IconButton(
          icon: Icon(
            Icons.logout_rounded, 
            color: Colors.white, 
            size: AppSizes.iconSizeLarge
          ),
          splashRadius: 24,
          tooltip: 'Déconnexion',
          onPressed: _showLogoutDialog,
        ),
        const SizedBox(width: 8),
      ],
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
                borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              ),
              title: const Text(
                'Déconnexion',
                style: TextStyle(
                  color: AppColors.primary,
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
                            // Simulate logout
                            await Future.delayed(AppDurations.medium);
                            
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
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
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
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        ),
        margin: const EdgeInsets.all(AppSizes.paddingMedium),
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

  Widget _buildWelcomeCard() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(
            0,
            40 * (1 - Curves.easeOutQuint.transform(_controller.value)),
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
              borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.1),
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
              borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                onTap: () {
                  // Action on welcome card tap
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                splashColor: AppColors.primary.withOpacity(0.05),
                highlightColor: AppColors.primary.withOpacity(0.05),
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.paddingLarge),
                  child: Row(
                    children: [
                      Hero(
                        tag: 'admin_avatar',
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: AppColors.primaryGradient,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: AppSizes.avatarSizeMedium / 2,
                            backgroundColor: Colors.white,
                            child: Text(
                              widget.admin.name.isNotEmpty
                                  ? widget.admin.name[0].toUpperCase()
                                  : 'A',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.paddingLarge),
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
                                    color: AppColors.textLight,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.statusOnline.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.circle,
                                        size: 8,
                                        color: AppColors.statusOnline,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'En ligne',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.statusOnline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.admin.name,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                border: Border.all(
                                  color: AppColors.primary.withOpacity(0.2),
                                ),
                              ),
                              child: const Text(
                                'Administrateur',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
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

  Widget _buildStatsRow() {
    return _isLoadingStats
      ? Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: Column(
              children: [
                const SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                    strokeWidth: 3,
                  ),
                ),
                const SizedBox(height: AppSizes.paddingMedium),
                Text(
                  'Chargement des données...',
                  style: TextStyle(
                    color: AppColors.textLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        )
      : AnimatedBuilder(
          animation: _statsAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _statsAnimation.value,
              child: Opacity(
                opacity: _statsAnimation.value,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingMedium),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatCard(
                        icon: Icons.person,
                        title: 'Surveillants',
                        count: _totalSupervisors,
                        color: AppColors.primary,
                        iconBackground: AppColors.primary.withOpacity(0.1),
                      ),
                      _buildDivider(),
                      _buildStatCard(
                        icon: Icons.school,
                        title: 'Étudiants',
                        count: _totalStudents,
                        color: AppColors.success,
                        iconBackground: AppColors.success.withOpacity(0.1),
                      ),
                      _buildDivider(),
                      _buildStatCard(
                        icon: Icons.schedule,
                        title: 'Sessions',
                        count: _totalSessions,
                        color: AppColors.info,
                        iconBackground: AppColors.info.withOpacity(0.1),
                      ),
                      _buildDivider(),
                      _buildStatCard(
                        icon: Icons.timer,
                        title: 'En cours',
                        count: _activeSessions,
                        color: AppColors.error,
                        iconBackground: AppColors.error.withOpacity(0.1),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
  }

  Widget _buildDivider() {
    return Container(
      height: 40,
      width: 1,
      color: Colors.grey[200],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required int count,
    required Color color,
    required Color iconBackground,
  }) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: AppSizes.iconSizeMedium),
          ),
          const SizedBox(height: AppSizes.paddingSmall),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: count),
            duration: const Duration(seconds: 1),
            builder: (context, value, child) {
              return Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardGrid() {
  void handleCardTap(int index) {
    setState(() {
      _currentPage = index;
    });

    final feature = _features[index];
    final destinationWidget = feature['onTap']();
    
    // Si onTap retourne null, ne pas naviguer
    if (destinationWidget == null) {
      return;
    }

    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(
            opacity: animation,
            child: destinationWidget,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  return Column(
    children: [
      SizedBox(
        height: 200,
        child: PageView.builder(
          controller: _pageController,
          itemCount: _features.length,
          onPageChanged: (index) {
            setState(() {
              _currentPage = index;
            });
          },
          itemBuilder: (context, index) {
            final feature = _features[index];
            return TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 300),
              builder: (context, value, child) {
                return Transform.scale(
                  scale: 0.95 + (value * 0.05),
                  child: Opacity(
                    opacity: value,
                    child: child,
                  ),
                );
              },
              child: GestureDetector(
                onTap: () => handleCardTap(index),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                    boxShadow: [
                      BoxShadow(
                        color: feature['color'].withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                      onTap: () => handleCardTap(index),
                      child: DashboardCard(
                        title: feature['title'] as String,
                        icon: feature['icon'] as IconData,
                        color: feature['color'] as Color,
                        description: feature['description'] as String,
                        onTap: () => handleCardTap(index),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),

      // Indicateurs de page
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          _features.length,
          (index) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: _currentPage == index ? 24 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: _currentPage == index
                  ? Theme.of(context).primaryColor
                  : Colors.grey[300],
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    ],
  );
}
  Widget _buildRecentActivityList() {
    // Sample recent activities
    final activities = [
      {
        'icon': Icons.person_add,
        'color': AppColors.primary,
        'title': 'Nouveau surveillant ajouté',
        'description': 'Jean Dupont a été ajouté au système',
        'time': '10:30',
      },
      {
        'icon': Icons.event,
        'color': AppColors.info,
        'title': 'Séance d\'examen créée',
        'description': 'Contrôle de Mathématiques - L3 Informatique',
        'time': '09:45',
      },
      {
        'icon': Icons.school,
        'color': AppColors.success,
        'title': '5 nouveaux étudiants inscrits',
        'description': 'Département d\'Informatique - Niveau L1',
        'time': 'Hier',
      },
      {
        'icon': Icons.security_update_good,
        'color': AppColors.error,
        'title': 'Mise à jour du système',
        'description': 'Version 2.1.0 - Améliorations de sécurité',
        'time': 'Hier',
      },
    ];
    
    return Container(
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
        children: activities.map((activity) {
          final index = activities.indexOf(activity);
          final isLast = index == activities.length - 1;
          
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 200 + (index * 100)),
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - value)),
                  child: child,
                ),
              );
            },
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (activity['color'] as Color).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      activity['icon'] as IconData,
                      color: activity['color'] as Color,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    activity['title'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    activity['description'] as String,
                    style: TextStyle(
                      color: AppColors.textLight,
                      fontSize: 14,
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        activity['time'] as String,
                        style: TextStyle(
                          color: AppColors.textLight,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Divider(
                    height: 1,
                    color: Colors.grey[200],
                    indent: 70,
                    endIndent: 20,
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: AppSizes.paddingMedium),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.all(AppSizes.paddingMedium),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            title: const Text(
              'Informations personnelles',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            subtitle: Text(
              widget.admin.email,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textLight,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Icon(
              _isExpanded ? Icons.expand_less : Icons.expand_more,
              color: AppColors.textLight,
            ),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
          ),
          if (_isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSizes.paddingMedium),
              child: Column(
                children: [
                  _buildInfoRow('Nom', widget.admin.name),
                  const SizedBox(height: 12),
                  _buildInfoRow('Email', widget.admin.email),
                  const SizedBox(height: 12),
                  _buildInfoRow('Rôle', 'Administrateur'),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _navigateToProfileEdit(),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('Modifier'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _navigateToPasswordChange(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text('Mot de passe'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      children: [
        Text(
          '$label :',
          style: const TextStyle(
            color: AppColors.textLight,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textDark,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingActionButton() {
    return Positioned(
      bottom: AppSizes.paddingLarge,
      right: AppSizes.paddingLarge,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: Curves.elasticOut.transform(
              math.min(1.0, _controller.value * 1.3),
            ),
            child: FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SessionCreationScreen(),
                  ),
                );
              },
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: AppSizes.elevationMedium,
              icon: const Icon(Icons.add),
              label: const Text(
                'Nouvelle session',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _navigateToProfileEdit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminProfileEditScreen(admin: widget.admin),
      ),
    );
  }

  void _navigateToPasswordChange() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminPasswordChangeScreen(admin: widget.admin),
      ),
    );
  }
}

class AppBarPatternPainter extends CustomPainter {
  final Color color;
  final double opacity;
  final double animationValue;
  
  AppBarPatternPainter({
    this.color = Colors.white,
    this.opacity = 0.1,
    this.animationValue = 0.0,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double spacing = 20.0;
    final double offsetX = animationValue * spacing;
    
    // Diagonal line pattern for appBar
    for (double i = -size.width; i < size.width * 2; i += spacing) {
      // Diagonal lines with subtle animation
      canvas.drawLine(
        Offset(i + offsetX, 0),
        Offset(i + size.height + offsetX, size.height),
        paint,
      );
    }
    
    // Connection points for network effect
    final dotPaint = Paint()
      ..color = color.withOpacity(opacity * 2)
      ..style = PaintingStyle.fill;
    
    // Use fixed seed so points always start at the same initial position
    final random = math.Random(42);
    
    for (int i = 0; i < 20; i++) {
      // Base position
      final baseX = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      
      // Subtle animation with sine/cosine
      final phase = random.nextDouble() * math.pi * 2;
      final amplitude = 3.0 + random.nextDouble() * 5.0;
      
      final x = baseX + amplitude * math.sin((animationValue * math.pi * 2) + phase);
      final y = baseY + amplitude * math.cos((animationValue * math.pi * 2) + phase);
      
      canvas.drawCircle(
        Offset(x, y), 
        1.5, 
        dotPaint..color = color.withOpacity((opacity * 2) * 
          (0.5 + 0.5 * math.sin((animationValue * math.pi * 4) + i))),
      );
      
      // Connection lines between certain points
      if (i > 0 && i % 3 == 0) {
        final prevX = baseX + amplitude * math.sin((animationValue * math.pi * 2) + phase + 1);
        final prevY = baseY + amplitude * math.cos((animationValue * math.pi * 2) + phase + 1);
        
        canvas.drawLine(
          Offset(x, y),
          Offset(prevX, prevY),
          Paint()
            ..color = color.withOpacity(opacity * 0.5)
            ..strokeWidth = 0.5,
        );
      }
    }
    
    // Moving particle effect
    for (int i = 0; i < 10; i++) {
      final baseX = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;
      
      // Particle movement
      final x = baseX + 100 * math.cos((animationValue * math.pi * 2) + i);
      final y = baseY + 20 * math.sin((animationValue * math.pi * 2) + i);
      
      // Slightly vary size
      final particleSize = 0.5 + math.sin((animationValue * math.pi * 4) + i) * 0.5;
      
      canvas.drawCircle(
        Offset(x, y),
        particleSize,
        Paint()
          ..color = color.withOpacity(opacity * 2)
          ..style = PaintingStyle.fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant AppBarPatternPainter oldDelegate) => 
    color != oldDelegate.color ||
    opacity != oldDelegate.opacity ||
    animationValue != oldDelegate.animationValue;
}