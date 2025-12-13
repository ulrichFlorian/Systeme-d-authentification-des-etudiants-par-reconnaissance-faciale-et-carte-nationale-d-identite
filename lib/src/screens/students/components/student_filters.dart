// lib/src/screens/students/components/student_filters.dart
import 'package:flutter/material.dart';
import 'package:zauthentik/src/utils/constants.dart';

class StudentFilters extends StatelessWidget {
  final String selectedFaculty;
  final String selectedDepartment;
  final String selectedLevel;
  final String selectedGender;
  final String selectedFiliere;
  final List<String> faculties;
  final List<String> departments;
  final List<String> filieres;
  final List<String> levels;
  final List<String> genders;
  final Function(String) onFacultyChanged;
  final Function(String) onDepartmentChanged;
  final Function(String) onLevelChanged;
  final Function(String) onGenderChanged;
  final Function(String) onFiliereChanged;
  final VoidCallback onReset;

  const StudentFilters({
    Key? key,
    required this.selectedFaculty,
    required this.selectedDepartment,
    required this.selectedLevel,
    required this.selectedGender,
    required this.selectedFiliere,
    required this.faculties,
    required this.departments,
    required this.filieres,
    required this.levels,
    required this.genders,
    required this.onFacultyChanged,
    required this.onDepartmentChanged,
    required this.onLevelChanged,
    required this.onGenderChanged,
    required this.onFiliereChanged,
    required this.onReset,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSizes.paddingMedium),
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filtres de recherche',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              TextButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Réinitialiser'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.success,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),
          Wrap(
            spacing: 15,
            runSpacing: 15,
            children: [
              _buildDropdown(
                value: selectedFaculty,
                items: faculties,
                label: 'Faculté',
                icon: Icons.account_balance,
                onChanged: onFacultyChanged,
              ),
              _buildDropdown(
                value: selectedDepartment,
                items: departments,
                label: 'Département',
                icon: Icons.business,
                onChanged: onDepartmentChanged,
              ),
              _buildDropdown(
                value: selectedLevel,
                items: levels,
                label: 'Niveau',
                icon: Icons.school,
                onChanged: onLevelChanged,
              ),
              _buildDropdown(
                value: selectedGender,
                items: genders,
                label: 'Genre',
                icon: Icons.people,
                onChanged: onGenderChanged,
              ),
              _buildDropdown(
                value: selectedFiliere,
                items: filieres,
                label: 'Filière',
                icon: Icons.book,
                onChanged: onFiliereChanged,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required String label,
    required IconData icon,
    required Function(String) onChanged,
  }) {
    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            labelText: label,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            prefixIcon: Icon(icon, color: AppColors.success),
          ),
          items: items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(
                item,
                style: const TextStyle(fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: (newValue) {
            if (newValue != null) {
              onChanged(newValue);
            }
          },
        ),
      ),
    );
  }
}