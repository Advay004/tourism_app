import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/widgets/app_button.dart';

class SecuritySetupScreen extends StatefulWidget {
  const SecuritySetupScreen({super.key});

  @override
  State<SecuritySetupScreen> createState() => _SecuritySetupScreenState();
}

class _SecuritySetupScreenState extends State<SecuritySetupScreen> {
  bool _biometricAvailable = false;

  bool _biometricEnabled = false;

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final available = await BiometricService().isAvailable();

    if (!mounted) return;

    setState(() {
      _biometricAvailable = available;
    });
  }

  Future<void> _enableBiometric() async {
    setState(() {
      _loading = true;
    });

    final success = await BiometricService().authenticate();

    if (!mounted) return;

    setState(() {
      _loading = false;
      _biometricEnabled = success;
    });

    await StorageService.setBiometricEnabled(success);

    if (!success) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Biometric authentication was not enabled.'),
        ),
      );
    }
  }

  Future<void> _finish() async {
    await StorageService.setDeviceRegistered(true);

    if (!mounted) return;

    context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security Setup')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 30),

              const Icon(
                Icons.security_rounded,
                size: 75,
                color: AppColors.primary,
              ),

              const SizedBox(height: 20),

              const Text(
                'Secure Your Account',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),

              const SizedBox(height: 10),

              const Text(
                'Your device has been verified. '
                'Choose how you want to secure '
                'future sign-ins.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryText, height: 1.5),
              ),

              const SizedBox(height: 35),

              if (_biometricAvailable)
                Card(
                  child: SwitchListTile(
                    value: _biometricEnabled,
                    onChanged: _loading ? null : (_) => _enableBiometric(),
                    activeThumbColor: AppColors.primary,
                    secondary: const Icon(
                      Icons.fingerprint_rounded,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      'Enable Biometric Login',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      Theme.of(context).platform == TargetPlatform.iOS
                          ? 'Use Face ID / Touch ID when supported.'
                          : 'Use fingerprint or supported device biometrics.',
                    ),
                  ),
                )
              else
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'Biometric authentication '
                      'is not available on this device.',
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Icon(Icons.verified_user, color: AppColors.success),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'This device has been '
                          'verified with OTP.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              AppButton(
                label: 'Continue to Cherai Tourism',
                onPressed: _finish,
              ),

              const SizedBox(height: 12),

              TextButton(onPressed: _finish, child: const Text('Skip for now')),
            ],
          ),
        ),
      ),
    );
  }
}
