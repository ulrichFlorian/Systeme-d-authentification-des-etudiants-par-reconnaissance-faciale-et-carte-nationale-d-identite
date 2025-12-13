// Structure académique complète de l'université
final Map<String, Map<String, dynamic>> academicStructure = {
  'FALSH': {
    'departments': {
      'Anglais': ['Littérature anglaise', 'Linguistique anglaise', 'Civilisation anglophone'],
      'Géographie': ['Géographie physique', 'Géographie humaine', 'Aménagement'],
      'Histoire': ['Histoire africaine', 'Histoire mondiale', 'Histoire économique'],
      'Lettres Modernes Français': ['Littérature française', 'Littérature francophone'],
      'Tourisme et Hôtellerie': ['Gestion du tourisme', 'Hôtellerie', 'Écotourisme']
    },
    'levels': ['L1', 'L2', 'L3', 'M1', 'M2', 'M3', 'Doctorat']
  },
  'FS': {
    'departments': {
      'Mathématiques': ['Mathématiques pures', 'Mathématiques appliquées', 'Statistiques'],
      'Physique': ['Physique théorique', 'Physique appliquée', 'Électronique'],
      'Informatique': ['Génie logiciel', 'Réseaux', 'Intelligence artificielle','ICT4D'],
      'Biochimie': ['Biochimie', 'Biotechnologie', 'Bioinformatique'],
    },
    'levels': ['L1', 'L2', 'L3', 'M1', 'M2', 'M3', 'Doctorat']
  },
  'FMSB': {
    'departments': {
      'Médecine Générale': ['Médecine générale'],
      'Chirurgie': ['Chirurgie générale', 'Chirurgie orthopédique', 'Neurochirurgie'],
      'Pharmacie': ['Pharmacie'],
      'Odontologie': ['Chirurgie dentaire'],
      'Sciences Biomédicales': ['Biologie médicale', 'Hématologie', 'Parasitologie']
    },
    'levels': ['L1', 'L2', 'L3', 'M1', 'M2', 'M3', 'Doctorat']
  },
  'FSE': {
    'departments': {
      'Pédagogie': ['Pédagogie', 'Didactique', 'Formation des enseignants'],
      'Gestion de l\'Éducation': ['Administration scolaire', 'Planification éducative'],
      'Sciences de l\'Éducation': ['Psychopédagogie', 'Évaluation éducative']
    },
    'levels': ['L1', 'L2', 'L3', 'M1', 'M2', 'M3', 'Doctorat']
  },
  'Polytechnique': {
    'departments': {
      'Génie Mécanique': ['Mécanique générale', 'Maintenance industrielle'],
      'Génie Civil': ['Bâtiment', 'Travaux publics'],
      'Génie Électrique': ['Électrotechnique', 'Automatisation'],
      'Génie Informatique': ['Développement logiciel', 'Réseaux informatiques'],
      'Génie des Télécommunications': ['Télécommunications', 'Systèmes embarqués']
    },
    'levels': ['L1', 'L2', 'M1', 'M2', 'M3', 'Doctorat']
  },
  'ENS': {
    'departments': {
      'Mathématiques': ['Mathématiques pures', 'Mathématiques appliquées'],
      'Physique': ['Physique générale', 'Électronique'],
      'Informatique': ['Informatique générale', 'Programmation'],
      'Langues': ['Enseignement de l\'anglais', 'Enseignement du français'],
      'Sciences de l\'Éducation': ['Pédagogie', 'Psychopédagogie']
    },
    'levels': ['DIPES I', 'DIPES II', 'DIPCO', 'DIPEN', 'L1', 'L2', 'L3', 'M1', 'M2', 'M3', 'Doctorat']
  },
  'ENSET': {
    'departments': {
      'Génie Mécanique': ['Fabrication mécanique', 'Maintenance'],
      'Génie Électrique': ['Électrotechnique', 'Automatisation'],
      'Génie Civil': ['Bâtiment', 'Travaux publics'],
      'Sciences Économiques et Gestion': ['Comptabilité', 'Gestion']
    },
    'levels': ['DIPET I', 'DIPET II', 'L1', 'L2', 'L3', 'M1', 'M2', 'M3', 'Doctorat']
  }
}; 