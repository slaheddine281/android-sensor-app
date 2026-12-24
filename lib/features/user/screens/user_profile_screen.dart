import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../services/login_location_service.dart';
import '../../../services/tunisia_place_locator.dart';
import '../../../state/app_state_provider.dart';
import '../../../widgets/app_bottom_navigation.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/role_badge.dart';
import '../../../widgets/status_badge.dart';
import '../../../widgets/user_avatar.dart';
import '../../admin/screens/admin_dashboard_screen.dart';
import 'account_settings_screen.dart';
import 'biometric_setup_screen.dart';
import 'edit_profile_screen.dart';
import 'face_enrollment_screen.dart';
import 'login_screen.dart';
import 'user_home_screen.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final int _navIndex = 1;
  final LoginLocationService _loginLocationService = LoginLocationService();
  List<LoginLocation> _recentLogins = const [];
  List<String?> _recentPlaceNames = const [];
  bool _isLoadingLogins = true;
  bool _isReportingLogin = false;
  String? _loginHistoryError;
  String? _placeLookupError;

  @override
  void initState() {
    super.initState();
    _loadRecentLogins();
  }

  Future<void> _loadRecentLogins() async {
    try {
      final logins = await _loginLocationService.getRecentLogins();
      final placeNames = List<String?>.filled(logins.length, null);
      String? placeLookupError;
      if (logins.isNotEmpty) {
        try {
          final locator = await TunisiaPlaceLocator.load();
          for (var index = 0; index < logins.length; index++) {
            final login = logins[index];
            placeNames[index] = locator.findNearestPlaceName(
              login.latitude,
              login.longitude,
            );
          }
        } catch (error, stackTrace) {
          debugPrint(
            'Impossible de charger les noms de lieux hors ligne : '
            '$error\n$stackTrace',
          );
          placeLookupError = 'Les noms de lieux hors ligne sont indisponibles.';
        }
      }
      if (!mounted) return;
      setState(() {
        _recentLogins = logins;
        _recentPlaceNames = placeNames;
        _isLoadingLogins = false;
        _loginHistoryError = null;
        _placeLookupError = placeLookupError;
      });
    } catch (error, stackTrace) {
      debugPrint(
        'Impossible de charger l’activité de connexion : '
        '$error\n$stackTrace',
      );
      if (!mounted) return;
      setState(() {
        _isLoadingLogins = false;
        _loginHistoryError = 'Impossible de charger l’activité de connexion.';
      });
    }
  }

  Future<void> _reportUnrecognizedLogin(
    LoginLocation login,
    String email,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Signaler cette connexion ?'),
        content: Text(
          'Vous allez être déconnecté et un e-mail de réinitialisation sera '
          'envoyé à $email.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Signaler'),
          ),
        ],
      ),
    );
    if (confirmed != true || _isReportingLogin) return;
    if (!mounted) return;

    final authState = context.auth;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _isReportingLogin = true);
    final resetSent = await authState.requestPasswordReset(email);
    final resetError = authState.errorMessage;
    await authState.signOut();

    if (!mounted) return;
    setState(() => _isReportingLogin = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          resetSent
              ? 'Vous avez été déconnecté. Vérifiez votre e-mail pour réinitialiser votre mot de passe.'
              : 'Vous avez été déconnecté, mais l’e-mail de réinitialisation n’a pas pu être envoyé${resetError == null ? '.' : ' : $resetError'}',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    debugPrint(
      'Connexion signalée comme non reconnue le ${login.createdAt.toIso8601String()}.',
    );
  }

  void _onBottomNavTapped(int index) {
    if (index == _navIndex) return;
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const UserHomeScreen()),
      );
    } else if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AccountSettingsScreen()),
      );
    }
  }

  Future<void> _handleSignOut() async {
    await context.auth.signOut();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Session terminée. À bientôt sur StepQuest !'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user =
        context.auth.currentUser ??
        (context.users.allUsers.isNotEmpty
            ? context.users.allUsers.first
            : null);

    if (user == null) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.navyDark : AppColors.background,
        body: const Center(
          child: Text('Veuillez vous connecter pour voir votre profil.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.navyDark : AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Hero Banner with Avatar
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Curved Navy Background
                Container(
                  height: 190,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0F2A47), Color(0xFF1E3A8A)],
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => const UserHomeScreen(),
                                ),
                              );
                            },
                          ),
                          const Text(
                            'Profil',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const EditProfileScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Floating Avatar
                Positioned(
                  bottom: -46,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: UserAvatar(
                      user: user,
                      radius: 46,
                      borderColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 54),

            // User Name & Email
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Text(
                    user.fullName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RoleBadge(role: user.role),
                      const SizedBox(width: 8),
                      StatusBadge(status: user.status),
                    ],
                  ),
                  if (user.isAdmin) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const AdminDashboardScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 18,
                      ),
                      label: const Text(
                        'Tableau de bord Administrateur',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Stats Row matching mockup Screen 07
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          label: 'Niveau',
                          value: 'Niveau ${user.level}',
                          subtext: 'Progression',
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          label: 'Taille',
                          value: '${user.heightCm ?? 170} cm',
                          subtext: 'Taille',
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricTile(
                          label: 'Poids',
                          value:
                              '${user.weightKg?.toStringAsFixed(0) ?? 65} kg',
                          subtext: 'Poids',
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Personal Information Section
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Informations personnelles',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        _buildInfoRow(
                          icon: Icons.person_outline,
                          label: 'Nom complet',
                          value: user.fullName,
                          isDark: isDark,
                        ),
                        const Divider(),
                        _buildInfoRow(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: user.email,
                          isDark: isDark,
                        ),
                        const Divider(),
                        _buildInfoRow(
                          icon: Icons.cake_outlined,
                          label: 'Date de naissance',
                          value: AppDateFormatter.formatShort(user.birthDate),
                          isDark: isDark,
                        ),
                        const Divider(),
                        _buildInfoRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Membre depuis',
                          value: AppDateFormatter.formatShort(user.createdAt),
                          isDark: isDark,
                        ),
                        const Divider(),
                        _buildInfoRow(
                          icon: Icons.shield_outlined,
                          label: 'Sécurité Biométrique',
                          value:
                              (user.biometricFaceEnabled &&
                                  user.hasFaceRegistered)
                              ? 'Face ID activé'
                              : (user.hasFaceRegistered
                                    ? 'Configuré (désactivé)'
                                    : 'Non configuré'),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  _buildLoginActivitySection(isDark, user.email),
                  const SizedBox(height: 20),

                  // Gestion biométrique Face ID
                  AppButton.secondary(
                    label: user.hasFaceRegistered
                        ? 'Gérer mon Face ID'
                        : 'Configurer Face ID',
                    icon: Icons.face_rounded,
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const BiometricSetupScreen(),
                        ),
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _navIndex,
        onTap: _onBottomNavTapped,
        items: AppBottomNavigation.userNavItems,
      ),
    );
  }

  Widget _buildLoginActivitySection(bool isDark, String email) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Activité récente',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (_isLoadingLogins)
          const Center(child: CircularProgressIndicator())
        else if (_loginHistoryError != null)
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _loginHistoryError!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                IconButton(
                  onPressed: _loadRecentLogins,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Réessayer',
                ),
              ],
            ),
          )
        else if (_recentLogins.isEmpty)
          AppCard(
            child: Text(
              'Aucune connexion avec localisation enregistrée.',
              style: TextStyle(
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : AppColors.textSecondary,
              ),
            ),
          )
        else
          for (final (index, login) in _recentLogins.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppDateFormatter.formatWithTime(
                              login.createdAt.toLocal(),
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      index < _recentPlaceNames.length &&
                              _recentPlaceNames[index] != null
                          ? 'Lieu le plus proche : '
                                '${_recentPlaceNames[index]}'
                          : 'Position approximative : '
                                '${login.latitude.toStringAsFixed(3)}, '
                                '${login.longitude.toStringAsFixed(3)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.textSecondary,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _isReportingLogin
                            ? null
                            : () => _reportUnrecognizedLogin(login, email),
                        icon: const Icon(Icons.flag_outlined, size: 18),
                        label: const Text('Ce n’était pas moi'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        if (_recentLogins.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              _placeLookupError ??
                  'Noms de lieux hors ligne : GeoNames (geonames.org), '
                      'licence CC BY 4.0.',
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required String subtext,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.navyCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : AppColors.divider,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            subtext,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? const Color(0xFF64748B) : AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
