import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/session_manager.dart';
import '../../core/config/api_config.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/locale_provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../models/user.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _mobileController = TextEditingController();

  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  bool _biometricAvailable = false;

  bool _biometricEnabled = false;

  String _language = 'English';

  @override
  void initState() {
    super.initState();
    _loadSecuritySettings();
  }

  Future<void> _loadSecuritySettings() async {
    final available = await BiometricService().isAvailable();

    final enabled = await StorageService.biometricEnabled();

    final language = await StorageService.getLanguage();

    if (!mounted) return;

    setState(() {
      _biometricAvailable = available;

      _biometricEnabled = enabled;

      _language = language == 'ml' ? 'Malayalam' : 'English';
    });
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final loading = ref.read(loginLoadingProvider.notifier);

    loading.state = true;

    final result = await ref
        .read(authServiceProvider)
        .login(
          mobile: _mobileController.text.trim(),
          password: _passwordController.text,
          keepSignedIn: ref.read(keepSignedInProvider),
        );

    loading.state = false;

    if (!mounted) return;

    if (result.requiresOtp) {
      context.push('/otp', extra: _mobileController.text.trim());
      return;
    }

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Login failed'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (result.user != null) {
      ref.read(currentUserProvider.notifier).state = result.user!;
      SessionManager.instance.setUser(result.user);
    }

    context.go('/dashboard');
  }

  Future<void> _biometricLogin() async {
    final success = await BiometricService().authenticate();

    if (!mounted) return;

    if (!success) return;

    final user = await AuthService().getStoredUser();

    if (!mounted) return;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No saved session found. Please sign in.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    ref.read(currentUserProvider.notifier).state = user;
    SessionManager.instance.setUser(user);
    context.go('/dashboard');
  }

  void _showDemoAccounts() {
    final accounts = AuthService.demoAccounts.entries.toList();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Demo Accounts'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: accounts.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, index) {
              final entry = accounts[index];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(entry.value.user.role.displayName),
                subtitle: Text(
                  '${entry.key} / ${AuthService.demoPassword}',
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _changeLanguage(String value) async {
    final code = value == 'Malayalam' ? 'ml' : 'en';

    await StorageService.setLanguage(code);

    if (!mounted) return;

    ref.read(localeProvider.notifier).state = Locale(code);

    setState(() {
      _language = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loading = ref.watch(loginLoadingProvider);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AppAssets.beach,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) {
              return Container(color: AppColors.primary);
            },
          ),

          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primary.withValues(alpha: 0.40),
                  AppColors.primary.withValues(alpha: 0.80),
                  AppColors.primaryDark.withValues(alpha: 0.94),
                ],
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 40,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),

                        const AppLogo(
                          width: 190,
                          assetPath: AppAssets.loginLogo,
                        ),

                        const SizedBox(height: 8),

                        Text(
                          l10n.tr('app.name'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          AppStrings.poweredBy,
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),

                        const SizedBox(height: 25),

                        _buildLoginCard(loading),

                        const SizedBox(height: 18),

                        _buildFooter(context),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard(bool loading) {
    final l10n = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 25, 22, 22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome Back!',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),

            const SizedBox(height: 5),

            const Text(
              'Please sign in to continue.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 14),
            ),

            const SizedBox(height: 24),

            Text(
              l10n.tr('auth.mobile'),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 8),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text(
                      '+91',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 9),

                Expanded(
                  child: AppTextField(
                    controller: _mobileController,
                    label: l10n.tr('auth.mobile'),
                    hint: 'Enter registered mobile number',
                    prefixIcon: Icons.phone_android_rounded,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter mobile number';
                      }

                      if (!RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
                        return 'Enter a valid 10-digit number';
                      }

                      return null;
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 17),

            Text(
              l10n.tr('auth.password'),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 8),

            AppTextField(
              controller: _passwordController,
              label: l10n.tr('auth.password'),
              hint: 'Enter your password',
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Enter password';
                }

                if (value.length < 6) {
                  return 'Password must contain at least 6 characters';
                }

                return null;
              },
            ),

            const SizedBox(height: 5),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push('/forgot-password'),
                child: Text(l10n.tr('auth.forgotPassword')),
              ),
            ),

            const SizedBox(height: 5),

            AppButton(
              label: l10n.tr('auth.signIn'),
              loading: loading,
              onPressed: _signIn,
            ),

            if (!ApiConfig.isConfigured) ...[
              const SizedBox(height: 4),

              Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  onPressed: _showDemoAccounts,
                  icon: const Icon(Icons.info_outline_rounded, size: 16),
                  label: const Text('View demo accounts'),
                ),
              ),
            ],

            if (_biometricAvailable && _biometricEnabled) ...[
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _biometricLogin,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Sign In with Biometrics'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.push('/activate-account'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  '${l10n.tr('auth.firstTimeLogin')} / '
                  '${l10n.tr('auth.activateAccount')}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                const Icon(
                  Icons.language_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),

                const SizedBox(width: 8),

                const Text(
                  'Choose Language',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),

                const Spacer(),

                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _language,
                    items: const [
                      DropdownMenuItem(
                        value: 'English',
                        child: Text('English'),
                      ),
                      DropdownMenuItem(
                        value: 'Malayalam',
                        child: Text('മലയാളം'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      _changeLanguage(value);
                    },
                  ),
                ),
              ],
            ),

            Consumer(
              builder: (context, ref, child) {
                final keep = ref.watch(keepSignedInProvider);

                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: keep,
                  onChanged: (value) {
                    ref.read(keepSignedInProvider.notifier).state =
                        value ?? false;
                  },
                  title: Text(
                    l10n.tr('auth.rememberMe'),
                    style: const TextStyle(fontSize: 14),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: AppColors.primary,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return const Column(
      children: [
        Text(
          AppStrings.version,
          style: TextStyle(color: Colors.white, fontSize: 12),
        ),
        SizedBox(height: 4),
        Text(
          AppStrings.poweredBy,
          style: TextStyle(color: Colors.white70, fontSize: 11),
        ),
        SizedBox(height: 4),
        Text(
          '${AppStrings.copyright} • ${AppStrings.website}',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
