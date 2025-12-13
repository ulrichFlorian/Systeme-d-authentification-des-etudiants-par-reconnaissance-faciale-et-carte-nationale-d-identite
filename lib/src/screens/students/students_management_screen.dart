// lib/src/screens/students/students_management_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/screens/students/student_creation_screen.dart';
import 'package:zauthentik/src/screens/students/student_detail_screen.dart';
import 'package:zauthentik/src/screens/students/components/student_filters.dart';
import 'package:zauthentik/src/screens/students/components/student_card.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/services/auth_service.dart';

class StudentsManagementScreen extends StatefulWidget {
  const StudentsManagementScreen({super.key});

  @override
  State<StudentsManagementScreen> createState() => _StudentsManagementScreenState();
}

class _StudentsManagementScreenState extends State<StudentsManagementScreen> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  
  // Search controller
  final TextEditingController _searchController = TextEditingController();
  
  // State variables
  bool _isLoading = true;
  String _searchQuery = '';
  List<StudentModel> _allStudents = [];
  List<StudentModel> _filteredStudents = [];
  
  // Filters
  String _selectedFaculty = 'Tous';
  String _selectedDepartment = 'Tous';
  String _selectedLevel = 'Tous';
  String _selectedGender = 'Tous';
  String _selectedFiliere = 'Tous';
  
  // Filter options
  final List<String> _faculties = ['Tous', 'FALSH', 'FS', 'FMSB', 'FSE', 'Polytechnique', 'ENS', 'ENSET'];
  List<String> _departments = ['Tous'];
  List<String> _filieres = ['Tous'];
  final List<String> _levels = ['Tous', 'L1', 'L2', 'L3', 'M1', 'M2', 'Doctorat'];
  final List<String> _genders = ['Tous', 'Masculin', 'Féminin'];
  
  // Statistics
  int _totalStudents = 0;
  int _maleStudents = 0;
  int _femaleStudents = 0;
  
  // Filter state
  bool _isFilterMenuOpen = false;
  
  // View mode
  String _viewMode = 'liste'; // 'liste' or 'grid'
  
  // Scroll controller for parallax animations
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    
    // Configure animations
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
    
    // Scroll listener
    _scrollController.addListener(() {
      setState(() {});
    });
    
    // Search listener
    _searchController.addListener(_onSearchChanged);
    
    // Load student data
    _loadStudents();
    
    // Start animation after initial build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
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
      _filterStudents();
    });
  }
  
  Future<void> _loadStudents() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final snapshot = await FirebaseFirestore.instance.collection('ETUDIANTS').get();

      int maleCount = 0;
      int femaleCount = 0;
      final students = <StudentModel>[];

      for (var doc in snapshot.docs) {
        try {
          final student = StudentModel.fromSnapshot(doc);
          students.add(student);

          if (student.sexe.toLowerCase() == 'masculin') {
            maleCount++;
          } else if (student.sexe.toLowerCase() == 'féminin') {
            femaleCount++;
          }
        } catch (e) {
          debugPrint('Erreur lors du traitement de l\'étudiant ${doc.id}: $e');
          // Optionnel : Loggez l'erreur ou marquez l'étudiant comme invalide
        }
      }

      final Set<String> departments = {'Tous'};
      final Set<String> filieres = {'Tous'};
      for (var student in students) {
        if (student.departement.isNotEmpty) {
          departments.add(student.departement);
        }
        if (student.filiere.isNotEmpty) {
          filieres.add(student.filiere);
        }
      }

      setState(() {
        _allStudents = students;
        _totalStudents = students.length;
        _maleStudents = maleCount;
        _femaleStudents = femaleCount;
        _departments = departments.toList();
        _filieres = filieres.toList();
        _filterStudents();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Erreur lors du chargement des étudiants: ${e.toString()}');
    }
  }
  
  void _filterStudents() {
    List<StudentModel> result = List.from(_allStudents);
    
    // Filter by faculty
    if (_selectedFaculty != 'Tous') {
      result = result.where((student) => student.faculte == _selectedFaculty).toList();
    }
    
    // Filter by department
    if (_selectedDepartment != 'Tous') {
      result = result.where((student) => student.departement == _selectedDepartment).toList();
    }
    
    // Filter by level
    if (_selectedLevel != 'Tous') {
      result = result.where((student) => student.niveau == _selectedLevel).toList();
    }
    
    // Filter by gender
    if (_selectedGender != 'Tous') {
      result = result.where((student) => student.sexe == _selectedGender).toList();
    }
    
    // Filter by filiere
    if (_selectedFiliere != 'Tous') {
      result = result.where((student) => student.filiere == _selectedFiliere).toList();
    }
    
    // Text search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result.where((student) {
        final name = student.nom.toLowerCase();
        final firstName = student.prenom.toLowerCase();
        final matricule = student.matricule.toLowerCase();
        final email = student.email.toLowerCase();
        
        return name.contains(query) || 
               firstName.contains(query) || 
               matricule.contains(query) || 
               email.contains(query);
      }).toList();
    }
    
    // Sort by name
    result.sort((a, b) => a.nom.compareTo(b.nom));
    
    setState(() {
      _filteredStudents = result;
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
      _selectedLevel = 'Tous';
      _selectedGender = 'Tous';
      _selectedFiliere = 'Tous';
      _searchController.clear();
    });
    
    _filterStudents();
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
          children: const [
            Icon(Icons.error_outline, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text('message')),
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
          children: const [
            Icon(Icons.check_circle_outline, color: Colors.white),
            SizedBox(width: 12),
            Expanded(child: Text('message')),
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
  
  Future<void> _deleteStudent(StudentModel student) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Êtes-vous sûr de vouloir supprimer l\'étudiant "${student.nom} ${student.prenom}" ?'),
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
        await FirebaseFirestore.instance.collection('ETUDIANTS').doc(student.id).delete();
        
        // Reload the list
        await _loadStudents();
        
        _showSuccessSnackBar('Étudiant supprimé avec succès');
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        
        _showErrorSnackBar('Erreur lors de la suppression: ${e.toString()}');
      }
    }
  }
  
  void _navigateToDetailScreen(StudentModel student) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => StudentDetailScreen(
          student: student,
          initialTabIndex: 0,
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
        transitionDuration: const Duration(milliseconds: 400),
      ),
    ).then((_) => _loadStudents()); // Refresh after return
  }
  
  void _navigateToStudentCreationScreen() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const StudentCreationScreen(),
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
    ).then((_) => _loadStudents()); // Refresh after return
  }

  @override
  Widget build(BuildContext context) {
    // Apply status bar styles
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
          // Security pattern background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Opacity(
                  opacity: _animationController.value * 0.1,
                  child: CustomPaint(
                    painter: SecurityPatternPainter(
                      primaryColor: AppColors.success,
                      secondaryColor: AppColors.info,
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
                        _buildSearchBar(),
                        if (_isFilterMenuOpen) 
                          StudentFilters(
                            selectedFaculty: _selectedFaculty,
                            selectedDepartment: _selectedDepartment,
                            selectedLevel: _selectedLevel,
                            selectedGender: _selectedGender,
                            selectedFiliere: _selectedFiliere,
                            faculties: _faculties,
                            departments: _departments,
                            filieres: _filieres,
                            levels: _levels,
                            genders: _genders,
                            onFacultyChanged: (value) {
                              setState(() {
                                _selectedFaculty = value;
                                _filterStudents();
                              });
                            },
                            onDepartmentChanged: (value) {
                              setState(() {
                                _selectedDepartment = value;
                                _filterStudents();
                              });
                            },
                            onLevelChanged: (value) {
                              setState(() {
                                _selectedLevel = value;
                                _filterStudents();
                              });
                            },
                            onGenderChanged: (value) {
                              setState(() {
                                _selectedGender = value;
                                _filterStudents();
                              });
                            },
                            onFiliereChanged: (value) {
                              setState(() {
                                _selectedFiliere = value;
                                _filterStudents();
                              });
                            },
                            onReset: _resetFilters,
                          ),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildStatsRow(),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildViewToggle(),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _viewMode == 'liste' 
                            ? _buildStudentsList() 
                            : _buildStudentsGrid(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          // FAB for adding a student
          _buildFloatingActionButton(),
          
          // Loading indicator
          if (_isLoading)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Container(
                  color: Colors.black.withOpacity( 0.3),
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
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 50,
                            height: 50,
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.success,
                              ),
                              strokeWidth: 4,
                            ),
                          ),
                          SizedBox(height: AppSizes.paddingLarge),
                          Text(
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
      backgroundColor: AppColors.success,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        onPressed: () {
          // Navigation robuste vers le dashboard administrateur
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => AdminDashboard(
                admin: AdminData(
                  id: 'admin',
                  name: 'Administrateur',
                  email: 'admin@example.com',
                  password: '',
                  phone: '', 
                  docId: '',
                ),
              ),
            ),
            (route) => false, // Supprime toute la pile de navigation
          );
        },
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
          onPressed: _loadStudents,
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
                    'Gestion des Étudiants',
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
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.success,
                              AppColors.info,
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                
                // Background pattern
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
                
                // Student icon watermark
                Positioned(
                  right: 30,
                  bottom: 50,
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _animationController.value * 0.2,
                        child: const Icon(
                          Icons.school,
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
                
                // Students count badge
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
                            color: Colors.white.withOpacity(0.9),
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
                                Icons.people,
                                size: 16,
                                color: AppColors.success,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$_totalStudents étudiants',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.success,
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
          hintText: 'Rechercher un étudiant...',
          prefixIcon: const Icon(Icons.search, color: AppColors.success),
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
            _filterStudents();
          });
        },
      ),
    );
  }

  Widget _buildStatsRow() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSizes.paddingMedium,
        horizontal: AppSizes.paddingMedium,
      ),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildStatItem(
            icon: Icons.people,
            value: _totalStudents.toString(),
            label: 'Étudiants',
            color: AppColors.success,
          ),
          Container(
            height: 40,
            width: 1,
            color: Colors.grey[200],
          ),
          _buildStatItem(
            icon: Icons.male,
            value: _maleStudents.toString(),
            label: 'Hommes',
            color: AppColors.info,
          ),
          Container(
            height: 40,
            width: 1,
            color: Colors.grey[200],
          ),
          _buildStatItem(
            icon: Icons.female,
            value: _femaleStudents.toString(),
            label: 'Femmes',
            color: AppColors.tertiary,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textLight,
              fontSize: 12,
            ),
          ),
        ],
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
              isSelected: _viewMode == 'grid',
              onTap: () => _switchViewMode('grid'),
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
            color: isSelected ? AppColors.success : Colors.transparent,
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
  
  Widget _buildStudentsList() {
    if (_filteredStudents.isEmpty) {
      return _buildEmptyState();
    }
    
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _filteredStudents.length,
      itemBuilder: (context, index) {
        final student = _filteredStudents[index];
        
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
          child: StudentCard(
            student: student,
            onTap: () => _navigateToDetailScreen(student),
            onDelete: () => _deleteStudent(student),
            displayMode: StudentCardDisplayMode.list,
          ),
        );
      },
    );
  }
  
  Widget _buildStudentsGrid() {
    if (_filteredStudents.isEmpty) {
      return _buildEmptyState();
    }
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75, // Adjusted for better proportions
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _filteredStudents.length,
      itemBuilder: (context, index) {
        final student = _filteredStudents[index];
        
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 400 + (index * 50)),
          curve: Curves.easeOutQuad,
          builder: (context, value, child) {
            return Transform.scale(
              scale: 0.8 + (0.2 * value),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: _buildGridStudentCard(student),
        );
      },
    );
  }

  Widget _buildGridStudentCard(StudentModel student) {
    // Optimized card for grid view to prevent overflow
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _navigateToDetailScreen(student),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar with initials
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _getAvatarColor(student.nom),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      _getInitials(student.nom, student.prenom),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 8),
                
                // Student name (truncated to prevent overflow)
                Text(
                  '${student.prenom} ${student.nom}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 4),
                
                // Matricule
                Text(
                  student.matricule,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 6),
                
                // Faculty badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getFacultyColor(student.faculte).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    student.faculte,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: _getFacultyColor(student.faculte),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                
                const SizedBox(height: 6),
                
                // Level
                Text(
                  student.niveau,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.success,
                  ),
                ),
                
                const Spacer(),
                
                // Action buttons row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Suppression du bouton d'édition - ne garder que la suppression
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity( 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        onPressed: () => _deleteStudent(student),
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 16,
                          color: Colors.red,
                        ),
                        padding: EdgeInsets.zero,
                      ),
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

  // Helper methods for grid cards
  String _getInitials(String firstName, String lastName) {
    String firstInitial = firstName.isNotEmpty ? firstName[0].toUpperCase() : '';
    String lastInitial = lastName.isNotEmpty ? lastName[0].toUpperCase() : '';
    return '$firstInitial$lastInitial';
  }

  Color _getAvatarColor(String name) {
    const colors = [
      AppColors.success,
      AppColors.info,
      AppColors.tertiary,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
    ];
    
    int index = name.hashCode % colors.length;
    return colors[index.abs()];
  }

  Color _getFacultyColor(String faculty) {
    switch (faculty.toUpperCase()) {
      case 'FALSH':
        return Colors.blue;
      case 'FS':
        return Colors.green;
      case 'FMSB':
        return Colors.red;
      case 'FSE':
        return Colors.orange;
      case 'POLYTECHNIQUE':
        return Colors.purple;
      case 'ENS':
        return Colors.teal;
      case 'ENSET':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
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
              _searchQuery.isEmpty && _selectedFaculty == 'Tous' && 
              _selectedDepartment == 'Tous' && _selectedLevel == 'Tous' &&
              _selectedGender == 'Tous' && _selectedFiliere == 'Tous'
                  ? 'Aucun étudiant enregistré'
                  : 'Aucun étudiant ne correspond aux critères',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (_searchQuery.isNotEmpty || _selectedFaculty != 'Tous' || 
               _selectedDepartment != 'Tous' || _selectedLevel != 'Tous' ||
               _selectedGender != 'Tous' || _selectedFiliere != 'Tous')
              ElevatedButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh),
                label: const Text('Réinitialiser les filtres'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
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
              onPressed: _navigateToStudentCreationScreen,
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              elevation: 4,
              icon: const Icon(Icons.add),
              label: const Text(
                'Nouvel étudiant',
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

// Same AppBarPatternPainter as in admin_dashboard.dart
class AppBarPatternPainter extends CustomPainter {
  final Color color;
  final double opacity;
  final double animationValue;
  
  const AppBarPatternPainter({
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
      ..color = color.withOpacity( opacity * 2)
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