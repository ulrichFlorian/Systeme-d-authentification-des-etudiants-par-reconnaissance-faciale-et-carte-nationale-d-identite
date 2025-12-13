import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:zauthentik/src/models/session_model.dart';
import 'package:zauthentik/src/services/session_service.dart';
import 'package:zauthentik/src/utils/academic_structure.dart';
import 'package:zauthentik/src/utils/constants.dart';

class SessionEditScreen extends StatefulWidget {
  final SessionModel? session;

  const SessionEditScreen({Key? key, this.session}) : super(key: key);

  @override
  _SessionEditScreenState createState() => _SessionEditScreenState();
}

class _SessionEditScreenState extends State<SessionEditScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _animationController;

  // Form controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _startimeController = TextEditingController();
  final TextEditingController _endtimeController = TextEditingController();

  // Dropdown values
  String? _selectedFaculty;
  String? _selectedDepartment;
  String? _selectedFiliere;
  String? _selectedLevel;
  String? _selectedStatus;
  List<String> _selectedSupervisors = [];

  // Available options for dropdowns
  final List<String> _statusOptions = ['programme', 'en_cours', 'termine', 'annule'];
  final List<String> _faculties = academicStructure.keys.toList();
  List<Map<String, dynamic>> _supervisors = [];
  bool _isLoading = false;
  bool _isFetchingSupervisors = true;

  DateTime? _selectedDate;
  TimeOfDay? _selectedstarTime;
  TimeOfDay? _selectedendTime;

  // Session service
  final SessionService _sessionService = SessionService();

  bool _isEditing = false;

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
    _isEditing = widget.session != null;
    if (_isEditing && widget.session != null) {
      _titleController.text = widget.session!.name;
      _subjectController.text = widget.session!.subject;
      _descriptionController.text = widget.session!.description;
      _roomController.text = widget.session!.room;
      _selectedFaculty = widget.session!.faculty;
      _selectedDepartment = widget.session!.department;
      _selectedFiliere = widget.session!.filiere;
      _selectedLevel = widget.session!.level;
      _selectedStatus = widget.session!.status;
      _selectedSupervisors = List<String>.from(widget.session!.surveillantIds);

      // Parse date
      try {
        final dateParts = widget.session!.date.split('-');
        _selectedDate = DateTime(
          int.parse(dateParts[2]),
          int.parse(dateParts[1]),
          int.parse(dateParts[0]),
        );
        _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
      } catch (e) {
        _selectedDate = DateTime.now();
        _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
      }

      // Parse startime
      try {
        final startimeParts = widget.session!.startime.split(':');
        _selectedstarTime = TimeOfDay(
          hour: int.parse(startimeParts[0]),
          minute: int.parse(startimeParts[1]),
        );
        _startimeController.text = '${_selectedstarTime!.hour}:${_selectedstarTime!.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        _selectedstarTime = TimeOfDay.now();
        _startimeController.text = '${_selectedstarTime!.hour}:${_selectedstarTime!.minute.toString().padLeft(2, '0')}';
      }

      // Parse endtime
      try {
        final endtimeParts = widget.session!.endtime.split(':');
        _selectedendTime = TimeOfDay(
          hour: int.parse(endtimeParts[0]),
          minute: int.parse(endtimeParts[1]),
        );
        _endtimeController.text = '${_selectedendTime!.hour}:${_selectedendTime!.minute.toString().padLeft(2, '0')}';
      } catch (e) {
        _selectedendTime = TimeOfDay.now();
        _endtimeController.text = '${_selectedendTime!.hour}:${_selectedendTime!.minute.toString().padLeft(2, '0')}';
      }
    } else {
      _selectedStatus = 'programme';
      _selectedDate = DateTime.now();
      _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
      _selectedstarTime = TimeOfDay.now();
      _selectedendTime = TimeOfDay.now();
      _startimeController.text = '${_selectedstarTime!.hour}:${_selectedstarTime!.minute.toString().padLeft(2, '0')}';
    }
  }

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
        title: Text(_isEditing ? 'Modifier la session' : 'Nouvelle session'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _saveSession,
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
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

                  _buildSectionTitle('Date et horaire'),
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

                  // star Time
                  _buildAnimatedTextField(
                    controller: _startimeController,
                    labelText: 'Heure de début',
                    prefixIcon: Icons.access_time,
                    readOnly: true,
                    onTap: () => _selectstarTime(context),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Sélectionnez une heure de debut';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSizes.paddingMedium),

                  // end Time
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

                  _buildSectionTitle('Statut'),
                  const SizedBox(height: AppSizes.paddingMedium),

                  // Status
                  _buildDropdown(
                    value: _selectedStatus,
                    items: _statusOptions,
                    labelText: 'Statut',
                    prefixIcon: Icons.info,
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedStatus = newValue;
                      });
                    },
                    validator: (value) => value == null ? 'Veuillez sélectionner un statut' : null,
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

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveSession,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(_isEditing ? 'Mettre à jour la session' : 'Créer la session'),
                    ),
                  ),
                ],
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

  Future<void> _saveSession() async {
    if (!_formKey.currentState!.validate() || _selectedSupervisors.isEmpty) {
      _showErrorSnackBar('Veuillez remplir tous les champs requis et sélectionner au moins un surveillant');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final dateStr = DateFormat('dd-MM-yyyy').format(_selectedDate!);
      final startimeStr = '${_selectedstarTime!.hour}:${_selectedstarTime!.minute.toString().padLeft(2, '0')}';
      final endtimeStr = '${_selectedendTime!.hour}:${_selectedendTime!.minute.toString().padLeft(2, '0')}';

      final session = SessionModel(
        id: _isEditing ? widget.session!.id : '',
        sessionId: _isEditing
            ? widget.session!.sessionId
            : SessionModel.generateSessionId(
                _titleController.text,
                _subjectController.text,
                _roomController.text,
              ),
        name: _titleController.text,
        subject: _subjectController.text,
        description: _descriptionController.text,
        date: dateStr,
        startime: startimeStr,
        endtime: endtimeStr,
        room: _roomController.text,
        faculty: _selectedFaculty!,
        department: _selectedDepartment!,
        filiere: _selectedFiliere!,
        level: _selectedLevel!,
        surveillantIds: _selectedSupervisors,
        status: _selectedStatus!,
        creationDate: _isEditing ? widget.session!.creationDate : Timestamp.now(),
        modificationDate: Timestamp.now(),
        notifications: _isEditing ? widget.session!.notifications : false,
      );

      if (_isEditing) {
        await _sessionService.updateSession(session.id, session);
        _showSuccessSnackBar('Session mise à jour avec succès');
      } else {
        await _sessionService.addSession(session);
        _showSuccessSnackBar('Session créée avec succès');
      }

      if (mounted) {
        Navigator.pop(context, session.toMap());
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Erreur: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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
    _roomController.dispose();
    _dateController.dispose();
    _startimeController.dispose();
    _endtimeController.dispose();
    super.dispose();
  }
}