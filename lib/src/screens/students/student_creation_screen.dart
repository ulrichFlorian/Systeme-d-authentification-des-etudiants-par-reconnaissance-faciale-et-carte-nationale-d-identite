// lib/src/screens/students/student_creation_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:zauthentik/src/models/student_model.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/utils/academic_structure.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';
import 'package:zauthentik/src/services/student_service.dart';

class StudentCreationScreen extends StatefulWidget {
  const StudentCreationScreen({Key? key}) : super(key: key);

  @override
  State<StudentCreationScreen> createState() => _StudentCreationScreenState();
}

class _StudentCreationScreenState extends State<StudentCreationScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  // Form controllers
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telephoneController = TextEditingController();
  final TextEditingController _matriculeController = TextEditingController();

  // Dropdown selections
  String? _selectedFaculty;
  String? _selectedDepartment;
  String? _selectedFiliere;
  String? _selectedLevel;
  String _selectedGender = 'Masculin';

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

  // For stepper
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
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

  Future<bool> _isMatriculeUnique(String matricule) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('ETUDIANTS')
        .where('matricule', isEqualTo: matricule.toUpperCase())
        .get();
    return snapshot.docs.isEmpty;
  }

  Future<void> _createStudent() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String matricule = _matriculeController.text.trim().toUpperCase();

      // Check for duplicate matricule
      final bool isUnique = await _isMatriculeUnique(matricule);
      if (!isUnique) {
        _showErrorSnackBar('Ce matricule existe déjà. Veuillez en choisir un autre.');
        setState(() => _isLoading = false);
        return;
      }

      // Créer un nouvel étudiant
      final StudentModel newStudent = StudentModel(
        id: '',
        matricule: matricule,
        nom: _nomController.text.trim().toUpperCase(),
        prenom: _prenomController.text.trim(),
        sexe: _selectedGender,
        faculte: _selectedFaculty ?? '',
        departement: _selectedDepartment ?? '',
        filiere: _selectedFiliere ?? '',
        niveau: _selectedLevel ?? '',
        email: _emailController.text.trim(),
        telephone: _telephoneController.text.trim(),
        creationDate: Timestamp.now(),
      );

      // Enregistrer dans Firestore via StudentService
      final String? studentId = await StudentService().addStudent(newStudent);
      if (studentId != null) {
        _showSuccessSnackBar('Étudiant créé avec succès: ${newStudent.nom} ${newStudent.prenom}');
        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        _showErrorSnackBar('Erreur lors de l\'enregistrement en base de données.');
      }
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la création de l\'étudiant: ${e.toString()}');
    } finally {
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
        title: const Text('Nouvel Étudiant'),
        backgroundColor: AppColors.success,
        foregroundColor: Colors.white,
        elevation: 0,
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
            child: Form(
              key: _formKey,
              child: Stepper(
                currentStep: _currentStep,
                onStepContinue: () {
                  final isLastStep = _currentStep == 2;
                  if (isLastStep) {
                    _createStudent();
                  } else {
                    setState(() {
                      _currentStep += 1;
                    });
                  }
                },
                onStepCancel: () {
                  if (_currentStep > 0) {
                    setState(() {
                      _currentStep -= 1;
                    });
                  }
                },
                onStepTapped: (step) {
                  setState(() {
                    _currentStep = step;
                  });
                },
                physics: const ClampingScrollPhysics(),
                controlsBuilder: (context, details) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: details.onStepContinue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              _currentStep == 2 ? 'Enregistrer' : 'Continuer',
                            ),
                          ),
                        ),
                        if (_currentStep > 0) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: details.onStepCancel,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text('Retour'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
                steps: [
                  Step(
                    title: const Text('Informations personnelles'),
                    content: Column(
                      children: [
                        TextFormField(
                          controller: _matriculeController,
                          decoration: const InputDecoration(
                            labelText: 'Matricule',
                            prefixIcon: Icon(Icons.badge),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez entrer le matricule';
                            }
                            if (value.length < 4) {
                              return 'Le matricule doit contenir au moins 4 caractères';
                            }
                            return null;
                          },
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                          ],
                        ),
                        const SizedBox(height: 16),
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
                            prefixIcon: Icon(Icons.person),
                          ),
                          items: _genders.map((String gender) {
                            return DropdownMenuItem<String>(
                              value: gender,
                              child: Text(gender),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              _selectedGender = newValue!;
                            });
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Veuillez sélectionner le sexe';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                    isActive: _currentStep >= 0,
                  ),
                  Step(
                    title: const Text('Informations académiques'),
                    content: Column(
                      children: [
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
                            if (value == null || value.isEmpty) {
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
                            if (value == null || value.isEmpty) {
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
                            if (value == null || value.isEmpty) {
                              return 'Veuillez sélectionner un niveau';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                    isActive: _currentStep >= 1,
                  ),
                  Step(
                    title: const Text('Coordonnées'),
                    content: Column(
                      children: [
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
                      ],
                    ),
                    isActive: _currentStep >= 2,
                  ),
                ],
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