import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/session_manager.dart';
import '../../core/config/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/widgets/app_button.dart';

class OtpScreen extends ConsumerStatefulWidget {
  final String mobile;

  const OtpScreen({super.key, required this.mobile});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controller = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _loading = true;
    });

    final user = await AuthService().verifyOtp(
      widget.mobile,
      _controller.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _loading = false;
    });

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid OTP. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );

      return;
    }

    ref.read(currentUserProvider.notifier).state = user;
    SessionManager.instance.setUser(user);

    context.go('/security-setup');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify Device')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 30),

                const Icon(
                  Icons.verified_user_outlined,
                  size: 75,
                  color: AppColors.primary,
                ),

                const SizedBox(height: 22),

                const Text(
                  'Verify Your Device',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
                ),

                const SizedBox(height: 10),

                Text(
                  'We sent a verification '
                  'code to +91 ${widget.mobile}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.secondaryText),
                ),

                const SizedBox(height: 35),

                TextFormField(
                  controller: _controller,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 8,
                  ),
                  decoration: const InputDecoration(
                    hintText: '••••••',
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null ||
                        !RegExp(r'^[0-9]{6}$').hasMatch(value)) {
                      return 'Enter the 6-digit OTP';
                    }

                    return null;
                  },
                ),

                if (!ApiConfig.isConfigured) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Demo mode — use OTP 123456',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],

                const SizedBox(height: 25),

                AppButton(
                  label: 'Verify OTP',
                  loading: _loading,
                  onPressed: _verify,
                ),

                const SizedBox(height: 18),

                TextButton(
                  onPressed: () async {
                    final sent = await AuthService().resendOtp(widget.mobile);

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          sent
                              ? 'A new OTP has been requested.'
                              : 'Could not resend the OTP. Please try again.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Resend OTP'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
