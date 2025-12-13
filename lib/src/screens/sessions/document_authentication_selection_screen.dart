import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zauthentik/src/screens/sessions/cni_authentication_screen.dart';
import 'package:zauthentik/src/utils/common_widgets.dart';

/// Types de documents d'identité supportés pour l'authentification
enum AuthenticationDocumentType {
  cniCamerounaise,
  cniAutresNationalites,
  permisConduire,
  passeport,
}

/// Page de sélection du type de document pour l'authentification
class DocumentAuthenticationSelectionScreen extends StatefulWidget {
  final Function(String)? onAuthenticationComplete;

  const DocumentAuthenticationSelectionScreen({
    Key? key,
    this.onAuthenticationComplete,
  }) : super(key: key);

  @override
  State<DocumentAuthenticationSelectionScreen> createState() => _DocumentAuthenticationSelectionScreenState();
}

class _DocumentAuthenticationSelectionScreenState extends State<DocumentAuthenticationSelectionScreen>
    with TickerProviderStateMixin {
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  
  AuthenticationDocumentType? _selectedDocumentType;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Navigue vers l'authentification CNI camerounaise
  void _navigateToCNIAuthentication() async {
    if (_selectedDocumentType == null) {
      AppWidgets.showErrorSnackBar(context, 'Veuillez sélectionner un type de document');
      return;
    }

    // Vérifier si le type de document est disponible
    if (_selectedDocumentType != AuthenticationDocumentType.cniCamerounaise) {
      _showDevelopmentDialog();
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Pour l'instant, on utilise l'authentification CNI camerounaise
      // TODO: Adapter selon le type de document sélectionné
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CNIAuthenticationScreen(
            onAuthenticationComplete: widget.onAuthenticationComplete,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        AppWidgets.showErrorSnackBar(context, 'Erreur lors de la navigation: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Affiche un dialogue informant que la fonctionnalité est en cours de développement
  void _showDevelopmentDialog() {
    final documentInfo = _getDocumentInfo(_selectedDocumentType!);
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1D1E33),
                Color(0xFF0A0E21),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: documentInfo['color'].withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icône de développement
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: documentInfo['color'].withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.engineering_rounded,
                  color: documentInfo['color'],
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              
              // Titre
              Text(
                'En Cours de Développement',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              
              // Description
              Text(
                'L\'authentification par ${documentInfo['title']} est actuellement en cours de développement.',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.8),
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              
              // Informations sur le document
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: documentInfo['color'].withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: documentInfo['color'].withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          documentInfo['icon'],
                          color: documentInfo['color'],
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          documentInfo['title'],
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      documentInfo['description'],
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.7),
                      ),
                      textAlign: TextAlign.left,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // Bouton de fermeture
              Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: documentInfo['gradient']),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(12),
                    child: Center(
                      child: Text(
                        'Compris',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Obtient les informations du document sélectionné
  Map<String, dynamic> _getDocumentInfo(AuthenticationDocumentType type) {
    switch (type) {
      case AuthenticationDocumentType.cniCamerounaise:
        return {
          'title': 'CNI Camerounaise',
          'subtitle': 'Carte Nationale d\'Identité',
          'description': 'Authentification rapide via la carte d\'identité camerounaise',
          'icon': Icons.credit_card_rounded,
          'color': const Color(0xFF00D4AA),
          'gradient': [const Color(0xFF00D4AA), const Color(0xFF00A8CC)],
          'features': [
            'Scan ultra-rapide',
            'Reconnaissance automatique',
            'Validation instantanée',
            'Format optimisé',
          ],
          'status': 'Disponible',
          'statusColor': const Color(0xFF00D4AA),
        };
      
      case AuthenticationDocumentType.cniAutresNationalites:
        return {
          'title': 'CNI Autres Nationalités',
          'subtitle': 'Carte d\'Identité Étrangère',
          'description': 'Authentification via documents d\'identité internationaux',
          'icon': Icons.public_rounded,
          'color': const Color(0xFF6C5CE7),
          'gradient': [const Color(0xFF6C5CE7), const Color(0xFF74B9FF)],
          'features': [
            'Support multilingue',
            'Formats internationaux',
            'Validation adaptée',
            'Compatibilité étendue',
          ],
          'status': 'En développement',
          'statusColor': const Color(0xFFFFD700),
        };
      
      case AuthenticationDocumentType.permisConduire:
        return {
          'title': 'Permis de Conduire',
          'subtitle': 'Licence de Conduite',
          'description': 'Authentification via permis de conduire national/international',
          'icon': Icons.drive_eta_rounded,
          'color': const Color(0xFFFF6B6B),
          'gradient': [const Color(0xFFFF6B6B), const Color(0xFFFF5722)],
          'features': [
            'Reconnaissance de licence',
            'Validation de catégories',
            'Vérification de validité',
            'Support international',
          ],
          'status': 'En développement',
          'statusColor': const Color(0xFFFFD700),
        };
      
      case AuthenticationDocumentType.passeport:
        return {
          'title': 'Passeport',
          'subtitle': 'Document de Voyage',
          'description': 'Authentification via passeport national ou diplomatique',
          'icon': Icons.flight_rounded,
          'color': const Color(0xFFFFD700),
          'gradient': [const Color(0xFFFFD700), const Color(0xFFFFA500)],
          'features': [
            'Scan de passeport',
            'Validation de visa',
            'Vérification de validité',
            'Support diplomatique',
          ],
          'status': 'En développement',
          'statusColor': const Color(0xFFFFD700),
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A0E21),
              Color(0xFF1D1E33),
              Color(0xFF0A0E21),
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              children: [
                _buildModernAppBar(),
                Expanded(
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: _buildMainContent(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Authentification Document',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'Sélectionnez le type de document à scanner',
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF00D4AA).withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF00D4AA).withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Text(
              'Scan Rapide',
              style: GoogleFonts.inter(
                color: const Color(0xFF00D4AA),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderSection(),
          const SizedBox(height: 24),
          Expanded(
            child: _buildDocumentOptions(),
          ),
          const SizedBox(height: 24),
          _buildActionButton(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00D4AA), Color(0xFF00A8CC)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D4AA).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scanner de Document',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Authentification rapide et sécurisée via documents d\'identité',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentOptions() {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: AuthenticationDocumentType.values.length,
      itemBuilder: (context, index) {
        final documentType = AuthenticationDocumentType.values[index];
        final documentInfo = _getDocumentInfo(documentType);
        final isSelected = _selectedDocumentType == documentType;
        final isAvailable = documentInfo['status'] == 'Disponible';

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          child: _buildDocumentCard(documentType, documentInfo, isSelected, isAvailable),
        );
      },
    );
  }

  Widget _buildDocumentCard(AuthenticationDocumentType type, Map<String, dynamic> info, bool isSelected, bool isAvailable) {
    return GestureDetector(
      onTap: isAvailable ? () {
        setState(() {
          _selectedDocumentType = type;
        });
      } : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: isSelected && isAvailable
              ? LinearGradient(colors: info['gradient'])
              : null,
          color: isSelected && isAvailable ? null : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected && isAvailable
                ? Colors.white.withOpacity(0.3)
                : Colors.white.withOpacity(0.1),
            width: isSelected && isAvailable ? 2 : 1,
          ),
          boxShadow: isSelected && isAvailable ? [
            BoxShadow(
              color: info['color'].withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ] : [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected && isAvailable
                        ? Colors.white.withOpacity(0.2)
                        : info['color'].withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    info['icon'],
                    color: isSelected && isAvailable ? Colors.white : info['color'],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  info['title'],
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected && isAvailable ? Colors.white : Colors.white,
                                  ),
                                ),
                                Text(
                                  info['subtitle'],
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: isSelected && isAvailable
                                        ? Colors.white.withOpacity(0.8)
                                        : Colors.white.withOpacity(0.7),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: info['statusColor'].withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: info['statusColor'].withOpacity(0.3),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              info['status'],
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: info['statusColor'],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isSelected && isAvailable)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              info['description'],
              style: GoogleFonts.inter(
                fontSize: 14,
                color: isSelected && isAvailable
                    ? Colors.white.withOpacity(0.9)
                    : Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: (info['features'] as List<String>).map((feature) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isSelected && isAvailable
                        ? Colors.white.withOpacity(0.2)
                        : info['color'].withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected && isAvailable
                          ? Colors.white.withOpacity(0.3)
                          : info['color'].withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    feature,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: isSelected && isAvailable ? Colors.white : info['color'],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
            if (!isAvailable) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFFFD700).withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: const Color(0xFFFFD700),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Fonctionnalité en cours de développement',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: const Color(0xFFFFD700),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton() {
    final isEnabled = _selectedDocumentType != null && !_isLoading;
    final selectedInfo = _selectedDocumentType != null 
        ? _getDocumentInfo(_selectedDocumentType!)
        : null;
    final isAvailable = selectedInfo != null && selectedInfo['status'] == 'Disponible';
    
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: isEnabled && isAvailable
            ? const LinearGradient(
                colors: [Color(0xFF00D4AA), Color(0xFF00A8CC)],
              )
            : null,
        color: isEnabled && isAvailable ? null : Colors.grey[600],
        borderRadius: BorderRadius.circular(16),
        boxShadow: isEnabled && isAvailable ? [
          BoxShadow(
            color: const Color(0xFF00D4AA).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ] : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled && isAvailable ? _navigateToCNIAuthentication : null,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isLoading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                else
                  const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Text(
                  _isLoading ? 'Chargement...' : 'Scanner le Document',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 