// lib/src/screens/students/student_edit_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/utils/academic_structure.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';

// Extension pour gérer les listes vides
extension ListExtensions<T> on List<T> {
  T? get firstOrNull => isNotEmpty ? first : null;
}

class StudentEditScreen extends StatefulWidget {
  final StudentModel student;

  const StudentEditScreen({
    Key? key,
    required this.student,
  }) : super(key: key);

  @override
  State<StudentEditScreen> createState() => _StudentEditScreenState();
}

class _StudentEditScreenState extends State<StudentEditScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  
  // Form controllers
  late TextEditingController _nomController;
  late TextEditingController _prenomController;
  late TextEditingController _emailController;
  late TextEditingController _telephoneController;
  late TextEditingController _matriculeController;
  
  // Dropdown selections
  String? _selectedFaculty;
  String? _selectedDepartment;
  String? _selectedFiliere;
  String? _selectedLevel;
  String? _selectedGender;
  
  // Lists for dropdowns
  List<String> get _faculties => academicStructure.keys.toList();
  
  List<String> get _departments {
    if (_selectedFaculty == null) return [];
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null) return [];
    final departments = facultyData['departments'] as Map<String, dynamic>;
    return departments.keys.toList();
  }
  
  List<String> get _filieres {
    if (_selectedFaculty == null || _selectedDepartment == null) return [];
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null) return [];
    final departments = facultyData['departments'] as Map<String, dynamic>;
    final filieres = departments[_selectedDepartment] as List<dynamic>?;
    return filieres?.cast<String>() ?? [];
  }
  
  List<String> get _levels {
    if (_selectedFaculty == null) return [];
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null) return [];
    return (facultyData['levels'] as List<dynamic>).cast<String>();
  }
  
  final List<String> _genders = ['Masculin', 'Féminin'];
  
  bool _isLoading = false;
  bool _matriculeModified = false;
  
  @override
  void initState() {
    super.initState();
    
    // Initialize controllers with current student data
    _nomController = TextEditingController(text: widget.student.nom);
    _prenomController = TextEditingController(text: widget.student.prenom);
    _emailController = TextEditingController(text: widget.student.email);
    _telephoneController = TextEditingController(text: widget.student.telephone);
    _matriculeController = TextEditingController(text: widget.student.matricule);
    
    // Initialize dropdown selections with validation
    _selectedFaculty = _faculties.contains(widget.student.faculte) ? widget.student.faculte : _faculties.firstOrNull;
    _selectedDepartment = _departments.contains(widget.student.departement) ? widget.student.departement : _departments.firstOrNull;
    _selectedFiliere = _filieres.contains(widget.student.filiere) ? widget.student.filiere : _filieres.firstOrNull;
    _selectedLevel = _levels.contains(widget.student.niveau) ? widget.student.niveau : _levels.firstOrNull;
    _selectedGender = _genders.contains(widget.student.sexe) ? widget.student.sexe : _genders.firstOrNull;
    
    _setupAnimations();
  }
  
  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutQuint,
      ),
    );
    
    _animationController.forward();
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _matriculeController.dispose();
    super.dispose();
  }
  
  Future<void> _updateStudent() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String matricule = _matriculeModified 
          ? _matriculeController.text.trim()
          : widget.student.matricule;

      // Create updated student object
      final StudentModel updatedStudent = widget.student.copyWith(
        matricule: matricule,
        nom: _nomController.text.trim().toUpperCase(),
        prenom: _prenomController.text.trim(),
        sexe: _selectedGender ?? _genders.firstOrNull ?? '',
        faculte: _selectedFaculty ?? _faculties.firstOrNull ?? '',
        departement: _selectedDepartment ?? _departments.firstOrNull ?? '',
        filiere: _selectedFiliere ?? _filieres.firstOrNull ?? '',
        niveau: _selectedLevel ?? _levels.firstOrNull ?? '',
        email: _emailController.text.trim(),
        telephone: _telephoneController.text.trim(),
        modificationDate: Timestamp.now(),
      );

      // Update in Firestore
      await FirebaseFirestore.instance
          .collection('ETUDIANTS')
          .doc(widget.student.id)
          .update(updatedStudent.toMap());

      _showSuccessSnackBar('Étudiant mis à jour avec succès');
      
      // Return to previous screen with success indicator
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la mise à jour: ${e.toString()}');
      setState(() => _isLoading = false);
    }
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
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 5),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier Étudiant'),
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _updateStudent,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background security pattern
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
                      style: PatternStyle.diagonal,
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Main content
          AnimatedBuilder(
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Matricule field
                    TextFormField(
                      controller: _matriculeController,
                      decoration: const InputDecoration(
                        labelText: 'Matricule',
                        prefixIcon: Icon(Icons.badge),
                      ),
                      readOnly: _matriculeModified,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer le matricule';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Personal information
                    TextFormField(
                      controller: _nomController,
                      decoration: const InputDecoration(
                        labelText: 'Nom',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer le nom';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _prenomController,
                      decoration: const InputDecoration(
                        labelText: 'Prénom',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer le prénom';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    DropdownButtonFormField<String>(
                      value: _selectedGender,
                      decoration: const InputDecoration(
                        labelText: 'Sexe',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      items: _genders.map((String gender) {
                        return DropdownMenuItem<String>(
                          value: gender,
                          child: Text(gender),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedGender = newValue;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez sélectionner un sexe';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Academic information
                    DropdownButtonFormField<String>(
                      value: _selectedFaculty,
                      decoration: const InputDecoration(
                        labelText: 'Faculté',
                        prefixIcon: Icon(Icons.school),
                      ),
                      items: _faculties.map((String faculty) {
                        return DropdownMenuItem<String>(
                          value: faculty,
                          child: Text(faculty),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedFaculty = newValue;
                          _selectedDepartment = null;
                          _selectedFiliere = null;
                          _selectedLevel = null;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez sélectionner une faculté';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    DropdownButtonFormField<String>(
                      value: _selectedDepartment,
                      decoration: const InputDecoration(
                        labelText: 'Département',
                        prefixIcon: Icon(Icons.business),
                      ),
                      items: _departments.map((String department) {
                        return DropdownMenuItem<String>(
                          value: department,
                          child: Text(department),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedDepartment = newValue;
                          _selectedFiliere = null;
                        });
                      },
                      validator: (value) {
                        if (_departments.isNotEmpty && (value == null || value.isEmpty)) {
                          return 'Veuillez sélectionner un département';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    DropdownButtonFormField<String>(
                      value: _selectedFiliere,
                      decoration: const InputDecoration(
                        labelText: 'Filière',
                        prefixIcon: Icon(Icons.book),
                      ),
                      items: _filieres.map((String filiere) {
                        return DropdownMenuItem<String>(
                          value: filiere,
                          child: Text(filiere),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedFiliere = newValue;
                        });
                      },
                      validator: (value) {
                        if (_filieres.isNotEmpty && (value == null || value.isEmpty)) {
                          return 'Veuillez sélectionner une filière';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    DropdownButtonFormField<String>(
                      value: _selectedLevel,
                      decoration: const InputDecoration(
                        labelText: 'Niveau',
                        prefixIcon: Icon(Icons.grade),
                      ),
                      items: _levels.map((String level) {
                        return DropdownMenuItem<String>(
                          value: level,
                          child: Text(level),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedLevel = newValue;
                        });
                      },
                      validator: (value) {
                        if (_levels.isNotEmpty && (value == null || value.isEmpty)) {
                          return 'Veuillez sélectionner un niveau';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Contact information
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer l\'email';
                        }
                        if (!value.contains('@')) {
                          return 'Veuillez entrer un email valide';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _telephoneController,
                      decoration: const InputDecoration(
                        labelText: 'Téléphone',
                        prefixIcon: Icon(Icons.phone),
                      ),
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer le numéro de téléphone';
                        }
                        if (value.length < 8) {
                          return 'Le numéro doit contenir au moins 8 chiffres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Save button
                    ElevatedButton(
                      onPressed: _isLoading ? null : _updateStudent,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text('Enregistrer les modifications'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Loading indicator
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}