import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/services/session_service.dart';
import 'package:zauthentik/src/utils/constants.dart';
import 'package:zauthentik/src/utils/academic_structure.dart';

class SessionCreationScreen extends StatefulWidget {
  const SessionCreationScreen({Key? key}) : super(key: key);

  @override
  State<SessionCreationScreen> createState() => _SessionCreationScreenState();
}

class _SessionCreationScreenState extends State<SessionCreationScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _animationController;

  // Form controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _startimeController = TextEditingController();
  final TextEditingController _endtimeController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();

  // Dropdown values
  String? _selectedFaculty;
  String? _selectedDepartment;
  String? _selectedFiliere;
  String? _selectedLevel;
  List<String> _selectedSupervisors = [];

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
    if (_selectedDepartment == null || _selectedFaculty == null) return [];
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null) return [];
    final departments = facultyData['departments'] as Map<String, dynamic>;
    final filieres = departments[_selectedDepartment] as List<dynamic>;
    return filieres.cast<String>();
  }

  List<String> get _levels {
    if (_selectedFaculty == null) return [];
    final facultyData = academicStructure[_selectedFaculty];
    if (facultyData == null) return [];
    return (facultyData['levels'] as List<dynamic>).cast<String>();
  }

  List<Map<String, dynamic>> _supervisors = [];
  bool _isLoading = false;
  bool _isFetchingSupervisors = true;

  DateTime? _selectedDate;
  TimeOfDay? _selectedstarTime;
  TimeOfDay? _selectedendTime;

  final SessionService _sessionService = SessionService();

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _fetchSupervisors();
    _initializeForm();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );



    _animationController.forward();
  }

  Future<void> _fetchSupervisors() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('SURVEILLANTS').get();
      final supervisors = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          'nom': doc['NOM'] as String,
          'email': doc['MAIL'] as String,
          'tel': doc['TEL'] as String,
        };
      }).toList();

      setState(() {
        _supervisors = supervisors;
        _isFetchingSupervisors = false;
      });
    } catch (e) {
      setState(() {
        _isFetchingSupervisors = false;
      });
      _showErrorSnackBar('Erreur lors du chargement des surveillants: ${e.toString()}');
    }
  }

  void _initializeForm() {
    _selectedDate = DateTime.now();
    _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
    _selectedstarTime = TimeOfDay.now();
    _selectedendTime = TimeOfDay.now();
    _startimeController.text = '${_selectedstarTime!.hour}:${_selectedstarTime!.minute.toString().padLeft(2, '0')}';
    _endtimeController.text =  '${_selectedendTime!.hour}:${_selectedendTime!.minute.toString().padLeft(2,'0')}';
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
      });
    }
  }

  Future<void> _selectstarTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedstarTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedstarTime) {
      setState(() {
        _selectedstarTime = picked;
        _startimeController.text = '${picked.hour}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _selectendTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedendTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedendTime) {
      setState(() {
        _selectedendTime = picked;
        _endtimeController.text = '${picked.hour}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData prefixIcon,
    String? Function(String?)? validator,
    bool readOnly = false,
    VoidCallback? onTap,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutQuint,
      builder: (context, animValue, child) {
        return Transform.scale(
          scale: 0.8 + (0.2 * animValue),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: labelText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.white,
            prefixIcon: Icon(prefixIcon, color: AppColors.primary),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            floatingLabelBehavior: FloatingLabelBehavior.auto,
          ),
          validator: validator,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required List<String> items,
    required String labelText,
    required IconData prefixIcon,
    required void Function(String?) onChanged,
    required String? Function(String?)? validator,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutQuint,
      builder: (context, animValue, child) {
        return Transform.scale(
          scale: 0.8 + (0.2 * animValue),
          child: Opacity(
            opacity: animValue,
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: DropdownButtonFormField<String>(
            value: value,
            decoration: InputDecoration(
              labelText: labelText,
              prefixIcon: Icon(prefixIcon, color: AppColors.primary),
              border: InputBorder.none,
            ),
            items: items.map((String item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(item),
              );
            }).toList(),
            onChanged: onChanged,
            validator: validator,
            icon: Icon(Icons.arrow_drop_down, color: AppColors.primary),
            dropdownColor: Colors.white,
            isExpanded: true,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouvelle session'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.paddingLarge),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Informations académiques'),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Faculty
                    _buildDropdown(
                      value: _selectedFaculty,
                      items: _faculties,
                      labelText: 'Faculté',
                      prefixIcon: Icons.account_balance,
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedFaculty = newValue;
                          _selectedDepartment = null;
                          _selectedFiliere = null;
                          _selectedLevel = null;
                        });
                      },
                      validator: (value) => value == null ? 'Veuillez sélectionner une faculté' : null,
                    ),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Department
                    if (_selectedFaculty != null)
                      _buildDropdown(
                        value: _selectedDepartment,
                        items: _departments,
                        labelText: 'Département',
                        prefixIcon: Icons.business,
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedDepartment = newValue;
                            _selectedFiliere = null;
                            _selectedLevel = null;
                          });
                        },
                        validator: (value) => value == null ? 'Veuillez sélectionner un département' : null,
                      ),
                    if (_selectedFaculty != null) const SizedBox(height: AppSizes.paddingMedium),

                    // Filiere
                    if (_selectedDepartment != null)
                      _buildDropdown(
                        value: _selectedFiliere,
                        items: _filieres,
                        labelText: 'Filière',
                        prefixIcon: Icons.category,
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedFiliere = newValue;
                          });
                        },
                        validator: (value) => value == null ? 'Veuillez sélectionner une filière' : null,
                      ),
                    if (_selectedDepartment != null) const SizedBox(height: AppSizes.paddingMedium),

                    // Level
                    if (_selectedDepartment != null)
                      _buildDropdown(
                        value: _selectedLevel,
                        items: _levels,
                        labelText: 'Niveau',
                        prefixIcon: Icons.school,
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedLevel = newValue;
                          });
                        },
                        validator: (value) => value == null ? 'Veuillez sélectionner un niveau' : null,
                      ),
                    const SizedBox(height: AppSizes.paddingLarge),

                    _buildSectionTitle('Date et horaires'),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Date
                    _buildAnimatedTextField(
                      controller: _dateController,
                      labelText: 'Date de la session',
                      prefixIcon: Icons.calendar_today,
                      readOnly: true,
                      onTap: () => _selectDate(context),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Sélectionnez une date';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // starTime
                    _buildAnimatedTextField(
                      controller: _startimeController,
                      labelText: 'Heure de début',
                      prefixIcon: Icons.access_time,
                      readOnly: true,
                      onTap: () => _selectstarTime(context),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Sélectionnez une heure debut';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // endTime
                    _buildAnimatedTextField(
                      controller: _endtimeController,
                      labelText: 'Heure de fin',
                      prefixIcon: Icons.access_time,
                      readOnly: true,
                      onTap: () => _selectendTime(context),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Sélectionnez une heure de fin';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.paddingLarge),

                    _buildSectionTitle('Informations de la session'),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Title
                    _buildAnimatedTextField(
                      controller: _titleController,
                      labelText: 'Titre de la session',
                      prefixIcon: Icons.title,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer un titre';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Subject
                    _buildAnimatedTextField(
                      controller: _subjectController,
                      labelText: 'Matière',
                      prefixIcon: Icons.book,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer une matière';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Description
                    _buildAnimatedTextField(
                      controller: _descriptionController,
                      labelText: 'Description',
                      prefixIcon: Icons.description,
                      maxLines: 3,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer une description';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Room
                    _buildAnimatedTextField(
                      controller: _roomController,
                      labelText: 'Salle',
                      prefixIcon: Icons.room,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer une salle';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSizes.paddingLarge),

                    _buildSectionTitle('Surveillants'),
                    const SizedBox(height: AppSizes.paddingMedium),

                    // Supervisor selection
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8.0),
                      child: Text(
                        'Sélectionnez entre 1 et 3 surveillants',
                        style: TextStyle(
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                    _isFetchingSupervisors
                        ? const Center(child: CircularProgressIndicator())
                        : Wrap(
                            spacing: 8.0,
                            runSpacing: 8.0,
                            children: _supervisors.map((supervisor) {
                              final isSelected = _selectedSupervisors.contains(supervisor['id']);
                              final canBeSelected = _selectedSupervisors.length < 3 || isSelected;

                              return Tooltip(
                                message:
                                    '${supervisor['nom']}\n${supervisor['email']}\nTél: ${supervisor['tel']}',
                                child: FilterChip(
                                  selected: isSelected,
                                  label: Text(supervisor['nom']),
                                  onSelected: canBeSelected
                                      ? (selected) {
                                          setState(() {
                                            if (selected && _selectedSupervisors.length < 3) {
                                              _selectedSupervisors.add(supervisor['id']);
                                            } else if (!selected) {
                                              _selectedSupervisors.remove(supervisor['id']);
                                            }
                                          });
                                        }
                                      : null,
                                  selectedColor: AppColors.primary.withOpacity(0.2),
                                  checkmarkColor: AppColors.primary,
                                  backgroundColor: canBeSelected ? null : Colors.grey.shade300,
                                ),
                              );
                            }).toList(),
                          ),

                    // Error message if no supervisors selected
                    if (_selectedSupervisors.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          'Veuillez sélectionner au moins un surveillant',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    // Message if max supervisors reached
                    if (_selectedSupervisors.length >= 3)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          'Nombre maximum de surveillants atteint (3)',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSizes.paddingXLarge),

                    // Create button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _createSession,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Créer la session'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Future<void> _createSession() async {
    if (!_formKey.currentState!.validate() ||
        _selectedDate == null ||
        _selectedstarTime == null ||
        _selectedSupervisors.isEmpty ||
        _selectedFiliere == null) {
      _showErrorSnackBar('Veuillez remplir tous les champs requis');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String formattedDate = DateFormat('dd-MM-yyyy').format(_selectedDate!);
      final String formattedstarTime = '${_selectedstarTime!.hour}:${_selectedstarTime!.minute.toString().padLeft(2, '0')}';
      final String formattedendTime = '${_selectedendTime!.hour}:${_selectedendTime!.minute.toString().padLeft(2, '0')}';
      final session = SessionModel(
        id: '',
        sessionId: SessionModel.generateSessionId(
          _titleController.text,
          _subjectController.text,
          _roomController.text,
        ),
        name: _titleController.text.trim(),
        subject: _subjectController.text.trim(),
        description: _descriptionController.text.trim(),
        date: formattedDate,
        startime: formattedstarTime,
        endtime: formattedendTime,
        room: _roomController.text.trim(),
        faculty: _selectedFaculty!,
        department: _selectedDepartment!,
        filiere: _selectedFiliere!,
        level: _selectedLevel!,
        surveillantIds: _selectedSupervisors,
        status: 'programme',
        creationDate: Timestamp.now(),
        modificationDate: Timestamp.now(),
        notifications: false,
      );

      await _sessionService.addSession(session);
      _showSuccessSnackBar('Session créée avec succès');
      Navigator.pop(context);
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la création de la session: ${e.toString()}');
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
  void dispose() {
    _animationController.dispose();
    _titleController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _startimeController.dispose();
    _endtimeController.dispose();
    _roomController.dispose();
    super.dispose();
  }
}