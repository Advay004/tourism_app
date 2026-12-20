import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_manager.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/navigation_utils.dart';
import '../../models/user.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notifications = true;
  bool _biometric = false;
  bool _biometricAvailable = false;
  bool _keepSignedIn = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final notifications = await StorageService.notificationsEnabled();
    final biometric = await StorageService.biometricEnabled();
    final available = await BiometricService().isAvailable();
    final keepSignedIn = await StorageService.keepSignedIn();

    if (!mounted) return;

    setState(() {
      _notifications = notifications;
      _biometric = biometric;
      _biometricAvailable = available;
      _keepSignedIn = keepSignedIn;
      _loading = false;
    });
  }

  Future<void> _setLanguage(String code) async {
    await StorageService.setLanguage(code);
    if (!mounted) return;

    ref.read(localeProvider.notifier).state = Locale(code);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(AppLocalizations.of(context).tr('settings.saved'))),
    );
  }

  Future<void> _setBiometric(bool value) async {
    if (value) {
      final authenticated = await BiometricService().authenticate();

      if (!authenticated) return;

      await StorageService.setBiometricEnabled(true);
    } else {
      await StorageService.setBiometricEnabled(false);
    }

    if (!mounted) return;
    setState(() => _biometric = value);
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.tr('auth.logout')),
        content: Text(
          l10n.isMalayalam
              ? 'നിങ്ങൾക്ക് ലോഗ് ഔട്ട് ചെയ്യണമെന്നുറപ്പാണോ?'
              : 'Are you sure you want to log out?',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.tr('common.cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.tr('auth.logout')),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await AuthService().logout();
    SessionManager.instance.clear();

    if (!mounted) return;

    ref.read(currentUserProvider.notifier).state = UserModel.demoUser;
    AppNavigation.go(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: Text(l10n.tr('settings.title')),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                _sectionCard(
                  title: l10n.tr('settings.language'),
                  icon: Icons.translate_rounded,
                  children: [
                    ListTile(
                      onTap: () => _setLanguage('en'),
                      leading: Icon(
                        locale.languageCode == 'en'
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: AppColors.primary,
                      ),
                      title: Text(l10n.tr('settings.english')),
                    ),
                    ListTile(
                      onTap: () => _setLanguage('ml'),
                      leading: Icon(
                        locale.languageCode == 'ml'
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: AppColors.primary,
                      ),
                      title: Text(l10n.tr('settings.malayalam')),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: l10n.tr('settings.title'),
                  icon: Icons.tune_rounded,
                  children: [
                    SwitchListTile(
                      value: _notifications,
                      activeThumbColor: AppColors.primary,
                      title: Text(l10n.tr('settings.notifications')),
                      subtitle: Text(
                        l10n.tr('settings.notificationsSubtitle'),
                      ),
                      onChanged: (value) async {
                        await StorageService.setNotificationsEnabled(value);
                        if (!mounted) return;
                        setState(() => _notifications = value);
                      },
                    ),
                    SwitchListTile(
                      value: _biometric,
                      activeThumbColor: AppColors.primary,
                      title: Text(l10n.tr('settings.biometric')),
                      subtitle: Text(l10n.tr('settings.biometricSubtitle')),
                      onChanged: _biometricAvailable ? _setBiometric : null,
                    ),
                    SwitchListTile(
                      value: _keepSignedIn,
                      activeThumbColor: AppColors.primary,
                      title: Text(l10n.tr('settings.keepSignedIn')),
                      subtitle: Text(l10n.tr('settings.keepSignedInSubtitle')),
                      onChanged: (value) async {
                        await StorageService.setKeepSignedIn(value);
                        if (!mounted) return;
                        setState(() => _keepSignedIn = value);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: l10n.tr('settings.about'),
                  icon: Icons.info_outline_rounded,
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.verified_outlined,
                        color: AppColors.primary,
                      ),
                      title: Text(l10n.tr('app.name')),
                      subtitle: Text(l10n.tr('settings.aboutSubtitle')),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(l10n.tr('auth.logout')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          ...children,
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
