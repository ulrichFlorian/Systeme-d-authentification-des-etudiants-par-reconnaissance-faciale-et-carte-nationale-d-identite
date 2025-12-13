import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;
import 'dart:ui';
import 'package:logger/logger.dart'; // For logging

import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/screens/sessions/components/session_card_admin.dart';
import 'package:zauthentik/src/screens/sessions/session_creation_screen.dart';
import 'package:zauthentik/src/screens/sessions/components/stats_widget.dart';
import 'package:zauthentik/src/screens/sessions/components/session_filters.dart';
import 'package:zauthentik/src/screens/sessions/session_edit_screen.dart';
import 'package:zauthentik/src/utils/academic_structure.dart';
import 'package:zauthentik/src/utils/constants.dart';

class SessionsManagementScreen extends StatefulWidget {
  const SessionsManagementScreen({Key? key}) : super(key: key);

  @override
  State<SessionsManagementScreen> createState() => _SessionsManagementScreenState();
}

class _SessionsManagementScreenState extends State<SessionsManagementScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _slideAnimation;

  // Controller for the search bar
  final TextEditingController _searchController = TextEditingController();

  // State management variables
  bool _isLoading = true;
  bool _isFilterDataLoading = true; // Added for filter data loading state
  String _searchQuery = '';
  List<SessionModel> _allSessions = [];
  List<SessionModel> _filteredSessions = [];

  // Filters
  String _selectedFaculty = 'Tous';
  String _selectedDepartment = 'Tous';
  String _selectedLevel = 'Tous';
  String _selectedStatus = 'Tous';
  String _selectedFiliere = 'Tous';

  // Logger instance
  final Logger _logger = Logger();

  List<String> get _faculties {
    final faculties = academicStructure.keys.toList();
    _logger.d('Faculties: $faculties');
    return ['Tous', ...faculties];
  }

  List<String> get _departments {
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null || _selectedFaculty == 'Tous') {
      _logger.d('Departments: [] (Faculty: $_selectedFaculty)');
      return ['Tous'];
    }
    final departments = facultyData['departments'] as Map<String, dynamic>?;
    final departmentList = departments?.keys.toList() ?? [];
    _logger.d('Departments for $_selectedFaculty: $departmentList');
    return ['Tous', ...departmentList];
  }

  List<String> get _filieres {
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null || _selectedFaculty == 'Tous' || _selectedDepartment == 'Tous') {
      _logger.d('Filieres: [] (Faculty: $_selectedFaculty, Department: $_selectedDepartment)');
      return ['Tous'];
    }
    final departments = facultyData['departments'] as Map<String, dynamic>?;
    final filieres = departments?[_selectedDepartment] as List<dynamic>?;
    final filiereList = filieres?.cast<String>() ?? [];
    _logger.d('Filieres for $_selectedFaculty/$_selectedDepartment: $filiereList');
    return ['Tous', ...filiereList];
  }

  List<String> get _levels {
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null || _selectedFaculty == 'Tous') {
      _logger.d('Levels: [] (Faculty: $_selectedFaculty)');
      return ['Tous'];
    }
    final levelList = (facultyData['levels'] as List<dynamic>?)?.cast<String>() ?? [];
    _logger.d('Levels for $_selectedFaculty: $levelList');
    return ['Tous', ...levelList];
  }

  final List<String> _statuses = ['Tous', 'programme', 'en_cours', 'termine', 'annule'];

  // Statistics
  int _totalSessions = 0;
  int _sessionsEnCours = 0;
  int _sessionsProgrammees = 0;
  int _sessionsTerminees = 0;
  int _sessionsAnnulees = 0;

  // Filter menu state
  bool _isFilterMenuOpen = false;

  // View mode
  String _viewMode = 'liste'; // 'liste', 'grille' ou 'calendrier'

  // Scroll controller for parallax animations
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    // Animation setup
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
    ));

    _slideAnimation = Tween<double>(
      begin: 50.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    ));

    // Scroll listener for parallax
    _scrollController.addListener(() {
      setState(() {});
    });

    // Search listener
    _searchController.addListener(_onSearchChanged);

    // Load session data and initialize filters
    _initializeFilters();
    _loadSessions();

    // Start animation after initial build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  Future<void> _initializeFilters() async {
    setState(() {
      _isFilterDataLoading = true;
    });

    // Simulate fetching academic structure (if it were dynamic)
    await Future.delayed(Duration.zero); // Replace with actual data fetching if needed

    // Ensure initial filter values are valid
    setState(() {
      if (!_faculties.contains(_selectedFaculty)) {
        _selectedFaculty = 'Tous';
      }
      if (!_departments.contains(_selectedDepartment)) {
        _selectedDepartment = 'Tous';
      }
      if (!_filieres.contains(_selectedFiliere)) {
        _selectedFiliere = 'Tous';
      }
      if (!_levels.contains(_selectedLevel)) {
        _selectedLevel = 'Tous';
      }
      if (!_statuses.contains(_selectedStatus)) {
        _selectedStatus = 'Tous';
      }
      _isFilterDataLoading = false;
    });

    _logger.d('Initialized filters: Faculty: $_selectedFaculty, Department: $_selectedDepartment, '
        'Filiere: $_selectedFiliere, Level: $_selectedLevel, Status: $_selectedStatus');
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text;
      _filterSessions();
    });
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final snapshot = await FirebaseFirestore.instance.collection('SESSIONS').get();

      // Statistics
      int enCours = 0;
      int programmees = 0;
      int terminees = 0;
      int annulees = 0;

      // Convert documents to SessionModel objects
      final sessions = snapshot.docs.map((doc) {
        final session = SessionModel.fromSnapshot(doc);

        // Update statistics
        switch (session.status) {
          case 'en_cours':
            enCours++;
            break;
          case 'programme':
            programmees++;
            break;
          case 'termine':
            terminees++;
            break;
          case 'annule':
            annulees++;
            break;
        }

        return session;
      }).toList();

      setState(() {
        _allSessions = sessions;
        _totalSessions = sessions.length;
        _sessionsEnCours = enCours;
        _sessionsProgrammees = programmees;
        _sessionsTerminees = terminees;
        _sessionsAnnulees = annulees;
        _filterSessions();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      _logger.e('Error loading sessions: $e');
      _showErrorSnackBar('Erreur lors du chargement des sessions: ${e.toString()}');
    }
  }

  void _filterSessions() {
    List<SessionModel> result = List.from(_allSessions);

    // Log filter application
    _logger.d('Applying filters: Faculty: $_selectedFaculty, Department: $_selectedDepartment, '
        'Filiere: $_selectedFiliere, Level: $_selectedLevel, Status: $_selectedStatus, '
        'Search: $_searchQuery');

    // Filter by faculty
    if (_selectedFaculty != 'Tous') {
      result = result.where((session) => session.faculty == _selectedFaculty).toList();
    }

    // Filter by department
    if (_selectedDepartment != 'Tous') {
      result = result.where((session) => session.department == _selectedDepartment).toList();
    }

    // Filter by filiere
    if (_selectedFiliere != 'Tous') {
      result = result.where((session) => session.filiere == _selectedFiliere).toList();
    }

    // Filter by level
    if (_selectedLevel != 'Tous') {
      result = result.where((session) => session.level == _selectedLevel).toList();
    }

    // Filter by status
    if (_selectedStatus != 'Tous') {
      result = result.where((session) => session.status == _selectedStatus).toList();
    }

    // Text search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result.where((session) {
        final name = session.name.toLowerCase();
        final subject = session.subject.toLowerCase();
        final description = session.description.toLowerCase();
        final room = session.room.toLowerCase();

        return name.contains(query) ||
               subject.contains(query) ||
               description.contains(query) ||
               room.contains(query);
      }).toList();
    }

    // Sort by date and time
    result.sort((a, b) {
      // First by date
      if (a.date != b.date) {
        try {
          final dateA = DateFormat('dd-MM-yyyy').parse(a.date);
          final dateB = DateFormat('dd-MM-yyyy').parse(b.date);
          return dateA.compareTo(dateB);
        } catch (e) {
          return a.date.compareTo(b.date);
        }
      }

      // If same date, sort by time
      return a.startime.compareTo(b.startime);
    });

    setState(() {
      _filteredSessions = result;
      _logger.d('Filtered sessions count: ${result.length}');
    });
  }

  void _toggleFilterMenu() {
    setState(() {
      _isFilterMenuOpen = !_isFilterMenuOpen;
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedFaculty = 'Tous';
      _selectedDepartment = 'Tous';
      _selectedFiliere = 'Tous';
      _selectedLevel = 'Tous';
      _selectedStatus = 'Tous';
      _searchController.clear();
    });

    _filterSessions();
  }

  void _switchViewMode(String mode) {
    setState(() {
      _viewMode = mode;
    });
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
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 5),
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

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _deleteSession(SessionModel session) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Êtes-vous sûr de vouloir supprimer la session "${session.name}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        await FirebaseFirestore.instance.collection('SESSIONS').doc(session.id).delete();

        // Refresh the session list
        await _loadSessions();

        _showSuccessSnackBar('Session supprimée avec succès');
      } catch (e) {
        setState(() {
          _isLoading = false;
        });

        _logger.e('Error deleting session: $e');
        _showErrorSnackBar('Erreur lors de la suppression: ${e.toString()}');
      }
    }
  }

  void _navigateToEditScreen({required SessionModel session}) async {
    if (session.id.isEmpty) {
      _logger.e('Invalid session ID for edit navigation');
      _showErrorSnackBar('Erreur : Session invalide');
      return;
    }

    try {
      setState(() {
        _isLoading = true;
      });

      _logger.i('Navigating to edit screen for session: ${session.id}');
      final result = await Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => SessionEditScreen(session: session),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.0).animate(animation),
                child: child,
              ),
            );
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );

      if (result != null && result is Map<String, dynamic>) {
        // Update the specific session in the list
        final updatedSession = SessionModel.fromMap(result, session.id);
        setState(() {
          final index = _allSessions.indexWhere((s) => s.id == session.id);
          if (index != -1) {
            _allSessions[index] = updatedSession;
          }
          _filterSessions(); // Reapply filters to update the displayed list
        });
        _showSuccessSnackBar('Session mise à jour avec succès');
      }
    } catch (e) {
      _logger.e('Error navigating to edit screen: $e');
      _showErrorSnackBar('Erreur lors de la navigation: ${e.toString()}');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateToSessionCreationScreen() {
    _logger.i('Navigating to session creation screen');
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const SessionCreationScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.95, end: 1.0).animate(animation),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    ).then((result) {
      _loadSessions();
      if (result != null && result is bool && result) {
        _showSuccessSnackBar('Session créée avec succès');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Apply system UI overlay style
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
          // Background with security pattern
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Opacity(
                  opacity: _animationController.value * 0.1,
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

          // Main content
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
                    AppSizes.paddingMedium,
                  ),
                  child: AnimatedBuilder(
                    animation: _fadeAnimation,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _fadeAnimation.value,
                        child: Transform.scale(
                          scale: _scaleAnimation.value,
                          child: Transform.translate(
                            offset: Offset(0, _slideAnimation.value),
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSearchBar(),
                        if (_isFilterMenuOpen)
                          _isFilterDataLoading
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.0),
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              : SessionFilters(
                                  selectedFaculty: _selectedFaculty,
                                  selectedDepartment: _selectedDepartment,
                                  selectedFiliere: _selectedFiliere,
                                  selectedLevel: _selectedLevel,
                                  selectedStatus: _selectedStatus,
                                  faculties: _faculties,
                                  departments: _departments,
                                  filieres: _filieres,
                                  levels: _levels,
                                  statuses: _statuses,
                                  onFacultyChanged: (value) {
                                    setState(() {
                                      _selectedFaculty = value;
                                      _selectedDepartment = 'Tous'; // Reset dependent filter
                                      _selectedFiliere = 'Tous'; // Reset dependent filter
                                      _filterSessions();
                                    });
                                  },
                                  onDepartmentChanged: (value) {
                                    setState(() {
                                      _selectedDepartment = value;
                                      _selectedFiliere = 'Tous'; // Reset dependent filter
                                      _filterSessions();
                                    });
                                  },
                                  onFiliereChanged: (value) {
                                    setState(() {
                                      _selectedFiliere = value;
                                      _filterSessions();
                                    });
                                  },
                                  onLevelChanged: (value) {
                                    setState(() {
                                      _selectedLevel = value;
                                      _filterSessions();
                                    });
                                  },
                                  onStatusChanged: (value) {
                                    setState(() {
                                      _selectedStatus = value;
                                      _filterSessions();
                                    });
                                  },
                                  onReset: _resetFilters,
                                ),
                        const SizedBox(height: AppSizes.paddingLarge),
                        StatsWidget(
                          totalSessions: _totalSessions,
                          sessionsEnCours: _sessionsEnCours,
                          sessionsProgrammees: _sessionsProgrammees,
                          sessionsTerminees: _sessionsTerminees,
                          sessionsAnnulees: _sessionsAnnulees,
                        ),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildViewToggle(),
                        const SizedBox(height: AppSizes.paddingMedium),
                        if (_viewMode == 'liste')
                          _buildSessionsList()
                        else if (_viewMode == 'grille')
                          _buildSessionsGrid(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          // FAB for adding a session
          _buildFloatingActionButton(),

          // Loading indicator
          if (_isLoading)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(AppSizes.paddingLarge),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 50,
                            height: 50,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                              strokeWidth: 4,
                            ),
                          ),
                          const SizedBox(height: AppSizes.paddingLarge),
                          const Text(
                            'Chargement...',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 180.0,
      floating: false,
      pinned: true,
      stretch: true,
      backgroundColor: AppColors.primary,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _isFilterMenuOpen ? Icons.filter_list_off : Icons.filter_list,
            color: Colors.white,
          ),
          tooltip: 'Filtres',
          onPressed: _toggleFilterMenu,
        ),
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          tooltip: 'Actualiser',
          onPressed: _loadSessions,
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          // Parallax effect for background
          final double percentage = (constraints.maxHeight - kToolbarHeight) / (180.0 - kToolbarHeight);
          final double parallaxOffset = math.max(0, 30 * (1 - percentage));

          return FlexibleSpaceBar(
            titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
            title: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Opacity(
                  opacity: Curves.easeInOut.transform(
                    math.min(1.0, _animationController.value * 2),
                  ),
                  child: const Text(
                    'Gestion des Sessions',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      letterSpacing: 0.5,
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
                  animation: _animationController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, parallaxOffset),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: AppColors.primaryGradient,
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Pattern background
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _animationController.value * 0.3,
                        child: CustomPaint(
                          painter: AppBarPatternPainter(
                            color: Colors.white,
                            opacity: 0.1,
                            animationValue: _animationController.value,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Calendar icon watermark
                Positioned(
                  right: 30,
                  bottom: 50,
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _animationController.value * 0.2,
                        child: const Icon(
                          Icons.calendar_today,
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

                // Session count badge
                Positioned(
                  top: 60,
                  right: 16,
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: Curves.elasticOut.transform(
                          math.min(1.0, _animationController.value * 1.5),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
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
                              const Icon(
                                Icons.event_note,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$_totalSessions sessions',
                                style: const TextStyle(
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
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.only(top: AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Rechercher une session...',
          prefixIcon: const Icon(Icons.search, color: AppColors.primary),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchController.clear();
                  },
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
            _filterSessions();
          });
        },
      ),
    );
  }

  Widget _buildViewToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildViewToggleButton(
              title: 'Liste',
              icon: Icons.view_list,
              isSelected: _viewMode == 'liste',
              onTap: () => _switchViewMode('liste'),
            ),
            _buildViewToggleButton(
              title: 'Grille',
              icon: Icons.grid_view,
              isSelected: _viewMode == 'grille',
              onTap: () => _switchViewMode('grille'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewToggleButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.white : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSessionsList() {
    if (_filteredSessions.isEmpty) {
      return _buildEmptyState();
    }

    // Group sessions by date
    final Map<String, List<SessionModel>> groupedSessions = {};

    for (var session in _filteredSessions) {
      final date = session.date.isNotEmpty ? session.date : 'Date non définie';

      if (!groupedSessions.containsKey(date)) {
        groupedSessions[date] = [];
      }

      groupedSessions[date]!.add(session);
    }

    // Sort dates
    final sortedDates = groupedSessions.keys.toList()..sort((a, b) {
      try {
        final dateA = DateFormat('dd-MM-yyyy').parse(a);
        final dateB = DateFormat('dd-MM-yyyy').parse(b);
        return dateA.compareTo(dateB);
      } catch (e) {
        return a.compareTo(b);
      }
    });

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        final date = sortedDates[index];
        final sessions = groupedSessions[date]!;

        // Format date for display
        String formattedDate = date;
        try {
          final DateTime dateTime = DateFormat('dd-MM-yyyy').parse(date);
          formattedDate = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(dateTime);
          // Capitalize first letter
          formattedDate = formattedDate[0].toUpperCase() + formattedDate.substring(1);
        } catch (e) {
          // Keep original format if parsing fails
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 16, bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.event,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formattedDate,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '(${sessions.length} session${sessions.length > 1 ? 's' : ''})',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            ...sessions.asMap().entries.map((entry) {
              final index = entry.key;
              final session = entry.value;

              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 400 + (index * 50)),
                curve: Curves.easeOutQuad,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: child,
                    ),
                  );
                },
                child: SessionCardAdmin(
                  session: session,
                  editmanage: () => _navigateToEditScreen(session: session),
                  onDelete: () => _deleteSession(session),
                  isGridMode: false,
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  }

  Widget _buildSessionsGrid() {
    if (_filteredSessions.isEmpty) {
      return _buildEmptyState();
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // 2 columns for compact display
        childAspectRatio: 0.67, // Adjust to avoid overflow
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _filteredSessions.length,
      itemBuilder: (context, index) {
        final session = _filteredSessions[index];

        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 400 + (index * 50)),
          curve: Curves.easeOutQuad,
          builder: (context, value, child) {
            return Transform.scale(
              scale: 0.9 + (0.1 * value),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: GestureDetector(
            onTap: () => _navigateToEditScreen(session: session),
            child: SessionCardAdmin(
              session: session,
              editmanage: () => _navigateToEditScreen(session: session),
              onDelete: () => _deleteSession(session),
              isGridMode: true,
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 40),
        padding: const EdgeInsets.all(20),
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
              Icons.search_off,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isEmpty &&
                      _selectedFaculty == 'Tous' &&
                      _selectedDepartment == 'Tous' &&
                      _selectedFiliere == 'Tous' &&
                      _selectedLevel == 'Tous' &&
                      _selectedStatus == 'Tous'
                  ? 'Aucune session enregistrée'
                  : 'Aucune session ne correspond aux critères',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (_searchQuery.isNotEmpty ||
                _selectedFaculty != 'Tous' ||
                _selectedDepartment != 'Tous' ||
                _selectedFiliere != 'Tous' ||
                _selectedLevel != 'Tous' ||
                _selectedStatus != 'Tous')
              ElevatedButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh),
                label: const Text('Réinitialiser les filtres'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return Positioned(
      bottom: 24,
      right: 24,
      child: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return Transform.scale(
            scale: Curves.elasticOut.transform(
              math.min(1.0, _animationController.value * 1.3),
            ),
            child: FloatingActionButton.extended(
              onPressed: _navigateToSessionCreationScreen,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 4,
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
}

// Same AppBarPatternPainter as used elsewhere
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

    final random = math.Random(42);

    for (int i = 0; i < 20; i++) {
      final baseX = random.nextDouble() * size.width;
      final baseY = random.nextDouble() * size.height;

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
  }

  @override
  bool shouldRepaint(covariant AppBarPatternPainter oldDelegate) =>
      color != oldDelegate.color ||
      opacity != oldDelegate.opacity ||
      animationValue != oldDelegate.animationValue;
}