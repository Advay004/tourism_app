import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_manager.dart';
import '../../core/config/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/utils/navigation_utils.dart';
import '../../core/utils/password_validator.dart';
import '../../core/widgets/app_button.dart';

class ActivateAccountScreen extends ConsumerStatefulWidget {
  const ActivateAccountScreen({super.key});

  @override
  ConsumerState<ActivateAccountScreen> createState() =>
      _ActivateAccountScreenState();
}

class _ActivateAccountScreenState extends ConsumerState<ActivateAccountScreen> {
  final _mobileController = TextEditingController();
  final _membershipController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _loading = false;
  bool _otpSent = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _mobileController.dispose();
    _membershipController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _requestOtp() async {
    final mobile = _mobileController.text.trim();
    final membership = _membershipController.text.trim();

    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile) || membership.isEmpty) {
      _showError(
        'Enter your registered mobile number and membership number.',
      );
      return;
    }

    setState(() => _loading = true);

    final error = await ref.read(authServiceProvider).requestActivationOtp(
          mobile: mobile,
          membershipNo: membership,
        );

    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      _showError(error);
      return;
    }

    setState(() => _otpSent = true);

    final demoHint = ApiConfig.isConfigured
        ? ''
        : ' Demo OTP: ${AuthService.demoOtp}.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Activation OTP sent to +91 $mobile.$demoHint'),
      ),
    );
  }

  Future<void> _activate() async {
    final otp = _otpController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (otp.length != 6) {
      _showError('Enter the 6-digit OTP.');
      return;
    }

    final passwordError = PasswordValidator.validate(password);
    if (passwordError != null) {
      _showError(passwordError);
      return;
    }

    if (password != confirm) {
      _showError('Passwords do not match.');
      return;
    }

    setState(() => _loading = true);

    final result = await ref.read(authServiceProvider).activateAccount(
          mobile: _mobileController.text.trim(),
          membershipNo: _membershipController.text.trim(),
          otp: otp,
          password: password,
        );

    if (!mounted) return;
    setState(() => _loading = false);

    if (!result.success) {
      _showError(result.errorMessage ?? 'Account activation failed.');
      return;
    }

    if (result.user != null) {
      ref.read(currentUserProvider.notifier).state = result.user!;
      SessionManager.instance.setUser(result.user);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Account activated successfully.')),
    );

    AppNavigation.go(context, '/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activate Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 25),
              const Icon(
                Icons.person_add_alt_1_rounded,
                size: 75,
                color: AppColors.primary,
              ),
              const SizedBox(height: 20),
              Text(
                _otpSent ? 'Verify & Set Password' : 'First Time Login',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _otpSent
                    ? 'Enter the OTP sent to +91 ${_mobileController.text.trim()} '
                        'and create your account password.'
                    : 'Activate your Cherai Tourism account using your '
                        'registered membership details.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 30),
              TextField(
                controller: _mobileController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                enabled: !_otpSent,
                decoration: const InputDecoration(
                  labelText: 'Registered Mobile Number',
                  prefixText: '+91 ',
                  prefixIcon: Icon(Icons.phone_android),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _membershipController,
                enabled: !_otpSent,
                decoration: const InputDecoration(
                  labelText: 'Membership Number',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              if (_otpSent) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    labelText: 'OTP',
                    prefixIcon: Icon(Icons.password_rounded),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Create Password',
                    helperText: PasswordValidator.requirementsSummary,
                    helperMaxLines: 2,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _confirmController,
                  obscureText: _obscurePassword,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
              ],
              const SizedBox(height: 25),
              AppButton(
                label: _otpSent ? 'Activate Account' : 'Send Activation OTP',
                loading: _loading,
                onPressed: _otpSent ? _activate : _requestOtp,
              ),
              if (_otpSent) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loading ? null : _requestOtp,
                  child: const Text('Resend OTP'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
