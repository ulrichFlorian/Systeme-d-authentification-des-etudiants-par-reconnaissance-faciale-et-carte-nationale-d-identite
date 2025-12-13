import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' as math;
import 'dart:ui';

import 'package:zauthentik/src/models/supervisor_model.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/screens/supervisors/supervisor_creation_screen.dart';
import 'package:zauthentik/src/screens/supervisors/supervisor_detail_screen.dart';
import 'package:zauthentik/src/screens/supervisors/components/supervisor_card.dart';
import 'package:zauthentik/src/utils/constants.dart';

class SupervisorsManagementScreen extends StatefulWidget {
  const SupervisorsManagementScreen({Key? key}) : super(key: key);

  @override
  State<SupervisorsManagementScreen> createState() => _SupervisorsManagementScreenState();
}

class _SupervisorsManagementScreenState extends State<SupervisorsManagementScreen> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  
  // Search controller
  final TextEditingController _searchController = TextEditingController();
  
  // State variables
  bool _isLoading = true;
  String _searchQuery = '';
  List<SupervisorModel> _allSupervisors = [];
  List<SupervisorModel> _filteredSupervisors = [];
  
  // View mode
  String _viewMode = 'liste'; // 'liste' or 'grid'
  
  // Statistics
  int _totalSupervisors = 0;
  int _activeSupervisors = 0;
  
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
    
    // Load supervisors data
    _loadSupervisors();
    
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
      _filterSupervisors();
    });
  }
  
  Future<void> _loadSupervisors() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final snapshot = await FirebaseFirestore.instance.collection('SURVEILLANTS').get();
      
      // Statistics
      int activeCount = 0;
      
      // Convert documents to SupervisorModel objects
      final supervisors = snapshot.docs.map((doc) {
        final supervisor = SupervisorModel.fromSnapshot(doc);
        
        // Update statistics
        if (supervisor.lastLogin != null) {
          activeCount++;
        }
        
        return supervisor;
      }).toList();
      
      setState(() {
        _allSupervisors = supervisors;
        _totalSupervisors = supervisors.length;
        _activeSupervisors = activeCount;
        _filterSupervisors();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      _showErrorSnackBar('Erreur lors du chargement des surveillants: ${e.toString()}');
    }
  }
  
  void _filterSupervisors() {
    List<SupervisorModel> result = List.from(_allSupervisors);
    
    // Text search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      result = result.where((supervisor) {
        final name = supervisor.name.toLowerCase();
        final email = supervisor.email.toLowerCase();
        final phone = supervisor.phone.toLowerCase();
        final id = supervisor.supervisorId.toLowerCase();
        
        return name.contains(query) || 
               email.contains(query) || 
               phone.contains(query) || 
               id.contains(query);
      }).toList();
    }
    
    // Sort by name
    result.sort((a, b) => a.name.compareTo(b.name));
    
    setState(() {
      _filteredSupervisors = result;
    });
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
  
  Future<void> _deleteSupervisor(SupervisorModel supervisor) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Êtes-vous sûr de vouloir supprimer le surveillant "${supervisor.name}" ?'),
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
        await FirebaseFirestore.instance.collection('SURVEILLANTS').doc(supervisor.id).delete();
        
        // Reload the list
        await _loadSupervisors();
        
        _showSuccessSnackBar('Surveillant supprimé avec succès');
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
        
        _showErrorSnackBar('Erreur lors de la suppression: ${e.toString()}');
      }
    }
  }
  
  void _navigateToDetailScreen(SupervisorModel supervisor) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => SupervisorDetailScreen(
          supervisor: supervisor,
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
    ).then((_) => _loadSupervisors()); // Refresh after return
  }
  
  void _navigateToSupervisorCreationScreen() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const SupervisorCreationScreen(),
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
    ).then((_) => _loadSupervisors()); // Refresh after return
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
                      primaryColor: AppColors.primary,
                      secondaryColor: AppColors.secondary,
                      opacity: 0.05,
                      style: PatternStyle.circuit,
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
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildStatsRow(),
                        const SizedBox(height: AppSizes.paddingLarge),
                        _buildViewToggle(),
                        const SizedBox(height: AppSizes.paddingMedium),
                        _viewMode == 'liste' 
                            ? _buildSupervisorsList() 
                            : _buildSupervisorsGrid(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          // FAB for adding a supervisor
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
          icon: const Icon(Icons.refresh, color: Colors.white),
          tooltip: 'Actualiser',
          onPressed: _loadSupervisors,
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
                    'Gestion des Surveillants',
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
                
                // Supervisor icon watermark
                Positioned(
                  right: 30,
                  bottom: 50,
                  child: AnimatedBuilder(
                    animation: _animationController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _animationController.value * 0.2,
                        child: const Icon(
                          Icons.supervisor_account,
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
                
                // Supervisors count badge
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
                              Icon(
                                Icons.people,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$_totalSupervisors surveillants',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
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
          hintText: 'Rechercher un surveillant...',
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
            _filterSupervisors();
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
            icon: Icons.supervisor_account,
            value: _totalSupervisors.toString(),
            label: 'Total',
            color: AppColors.primary,
          ),
          Container(
            height: 40,
            width: 1,
            color: Colors.grey[200],
          ),
          _buildStatItem(
            icon: Icons.check_circle,
            value: _activeSupervisors.toString(),
            label: 'Actifs',
            color: AppColors.success,
          ),
          Container(
            height: 40,
            width: 1,
            color: Colors.grey[200],
          ),
          _buildStatItem(
            icon: Icons.schedule,
            value: '${_totalSupervisors > 0 ? (_activeSupervisors / _totalSupervisors * 100).round() : 0}%',
            label: 'Taux activité',
            color: AppColors.info,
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
            style: TextStyle(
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
  
  Widget _buildSupervisorsList() {
    if (_filteredSupervisors.isEmpty) {
      return _buildEmptyState();
    }
    
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _filteredSupervisors.length,
      itemBuilder: (context, index) {
        final supervisor = _filteredSupervisors[index];
        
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
          child: SupervisorCard(
            supervisor: supervisor,
            onTap: () => _navigateToDetailScreen(supervisor),
            onDelete: () => _deleteSupervisor(supervisor),
            displayMode: SupervisorCardDisplayMode.list,
          ),
        );
      },
    );
  }
  
  Widget _buildSupervisorsGrid() {
    if (_filteredSupervisors.isEmpty) {
      return _buildEmptyState();
    }
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // 2 colonnes pour un affichage compact
        childAspectRatio: 0.75, // Ajustement pour éviter les débordements
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _filteredSupervisors.length,
      itemBuilder: (context, index) {
        final supervisor = _filteredSupervisors[index];
        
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
          child: _buildSupervisorGridItem(supervisor),
        );
      },
    );
  }
  
  Widget _buildSupervisorGridItem(SupervisorModel supervisor) {
    // Couleur selon l'état actif/inactif
    final bool isActive = supervisor.lastLogin != null;
    final Color statusColor = isActive ? Colors.green : Colors.grey;

    return GestureDetector(
      onTap: () => _navigateToDetailScreen(supervisor),
      child: Container(
        padding: const EdgeInsets.all(12),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cercle représentant le superviseur
            Align(
              alignment: Alignment.center,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusColor.withOpacity(0.2),
                  border: Border.all(color: statusColor, width: 2),
                ),
                child: Center(
                  child: Icon(
                    Icons.person,
                    color: statusColor,
                    size: 24,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Nom du superviseur
            Text(
              supervisor.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            // ID du superviseur
            Text(
              'ID: ${supervisor.supervisorId}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            // Indicateur d'état actif/inactif
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isActive ? 'ACTIF' : 'INACTIF',
                style: TextStyle(
                  fontSize: 10,
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Spacer(),
            // Boutons d'action
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                  onPressed: () => _navigateToDetailScreen(supervisor),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                  onPressed: () => _deleteSupervisor(supervisor),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ],
        ),
      ),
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
              _searchQuery.isEmpty
                  ? 'Aucun surveillant enregistré'
                  : 'Aucun surveillant ne correspond aux critères',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (_searchQuery.isNotEmpty)
              ElevatedButton.icon(
                onPressed: () {
                  _searchController.clear();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Effacer la recherche'),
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
              onPressed: _navigateToSupervisorCreationScreen,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 4,
              icon: const Icon(Icons.add),
              label: const Text(
                'Nouveau surveillant',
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