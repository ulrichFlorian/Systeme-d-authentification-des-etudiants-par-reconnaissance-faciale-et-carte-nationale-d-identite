// lib/src/screens/sessions/components/session_filters.dart
import 'package:flutter/material.dart';
import 'package:zauthentik/src/utils/constants.dart';

class SessionFilters extends StatelessWidget {
  final String selectedFaculty;
  final String selectedDepartment;
  final String selectedFiliere;
  final String selectedLevel;
  final String selectedStatus;
  
  final List<String> faculties;
  final List<String> departments;
  final List<String> filieres;
  final List<String> levels;
  final List<String> statuses;
  
  final Function(String) onFacultyChanged;
  final Function(String) onDepartmentChanged;
  final Function(String) onFiliereChanged;
  final Function(String) onLevelChanged;
  final Function(String) onStatusChanged;
  final VoidCallback onReset;

  const SessionFilters({
    Key? key,
    required this.selectedFaculty,
    required this.selectedDepartment,
    required this.selectedFiliere,
    required this.selectedLevel,
    required this.selectedStatus,
    required this.faculties,
    required this.departments,
    required this.filieres,
    required this.levels,
    required this.statuses,
    required this.onFacultyChanged,
    required this.onDepartmentChanged,
    required this.onFiliereChanged,
    required this.onLevelChanged,
    required this.onStatusChanged,
    required this.onReset,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.filter_list,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Filtres',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Réinitialiser'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Filtres faculté/département
          Row(
            children: [
              Expanded(
                child: _buildFilterDropdown(
                  label: 'Faculté',
                  value: selectedFaculty,
                  items: faculties,
                  onChanged: (String? value) {
                    if (value != null) {
                      onFacultyChanged(value);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFilterDropdown(
                  label: 'Département',
                  value: selectedDepartment,
                  items: departments,
                  onChanged: (String? value) {
                    if (value != null) {
                      onDepartmentChanged(value);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Filtres filière/niveau
          Row(
            children: [
              Expanded(
                child: _buildFilterDropdown(
                  label: 'Filière',
                  value: selectedFiliere,
                  items: filieres,
                  onChanged: (String? value) {
                    if (value != null) {
                      onFiliereChanged(value);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFilterDropdown(
                  label: 'Niveau',
                  value: selectedLevel,
                  items: levels,
                  onChanged: (String? value) {
                    if (value != null) {
                      onLevelChanged(value);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Filtre statut
          _buildFilterDropdown(
            label: 'Statut',
            value: selectedStatus,
            items: statuses,
            onChanged: (String? value) {
              if (value != null) {
                onStatusChanged(value);
              }
            },
          ),
          
          // Statut des filtres actifs
          if (selectedFaculty != 'Tous' || selectedDepartment != 'Tous' || 
              selectedFiliere != 'Tous' || selectedLevel != 'Tous' || selectedStatus != 'Tous') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AppColors.primary.withOpacity(0.7),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Filtres actifs: ${_buildActiveFiltersText()}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary.withOpacity(0.7),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
  
  String _buildActiveFiltersText() {
    List<String> activeFilters = [];
    
    if (selectedFaculty != 'Tous') activeFilters.add('Faculté: $selectedFaculty');
    if (selectedDepartment != 'Tous') activeFilters.add('Département: $selectedDepartment');
    if (selectedFiliere != 'Tous') activeFilters.add('Filière: $selectedFiliere');
    if (selectedLevel != 'Tous') activeFilters.add('Niveau: $selectedLevel');
    if (selectedStatus != 'Tous') activeFilters.add('Statut: $selectedStatus');
    
    return activeFilters.join(', ');
  }
  
  Widget _buildFilterDropdown({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    // Ensure value is in items, default to 'Tous' if not
    final String effectiveValue = items.contains(value) ? value : 'Tous';
    final bool isDisabled = items.length == 1 && items[0] == 'Tous';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDisabled ? Colors.grey[200] : Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: effectiveValue != 'Tous' && !isDisabled
                  ? AppColors.primary.withOpacity(0.3)
                  : Colors.grey.shade300,
              width: effectiveValue != 'Tous' && !isDisabled ? 1.5 : 1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: effectiveValue,
              items: items.map((item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: isDisabled ? null : onChanged,
              isExpanded: true,
              icon: Icon(
                Icons.arrow_drop_down,
                color: isDisabled ? Colors.grey : AppColors.primary,
              ),
              style: TextStyle(
                color: Color(0xFF1F2937),
                fontSize: 14,
                fontWeight: effectiveValue != 'Tous' && !isDisabled ? FontWeight.w500 : FontWeight.normal,
              ),
              dropdownColor: Colors.white,
              disabledHint: const Text('Aucune option disponible'),
            ),
          ),
        ),
      ],
    );
  }
}