// lib/src/utils/app_config.dart
/// Configurations dynamiques pour l'application.
class AppConfig {
  static const Map<String, String> facultyCodes = {
    'FALSH': 'FA',
    'FS': 'FS',
    'FMSB': 'FM',
    'FSE': 'FE',
    'Polytechnique': 'PO',
    'ENS': 'EN',
    'ENSET': 'ET',
  };

  static const Map<String, String> levelCodes = {
    'L1': '1',
    'L2': '2',
    'L3': '3',
    'M1': '4',
    'M2': '5',
    'Doctorat': '6',
  };

  static const List<String> faculties = [
    'FALSH',
    'FS',
    'FMSB',
    'FSE',
    'Polytechnique',
    'ENS',
    'ENSET',
  ];

  static const List<String> departments = [
    'Informatique',
    'Mathématiques',
    'Physique',
    'Chimie',
    'Littérature',
    'Droit',
  ];

  static const List<String> levels = ['L1', 'L2', 'L3', 'M1', 'M2', 'Doctorat'];

  static const List<String> genders = ['Masculin', 'Féminin'];
}