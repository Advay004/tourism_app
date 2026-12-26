import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/providers/content_service_provider.dart';
import '../../core/utils/navigation_utils.dart';
import '../../core/widgets/app_button.dart';

class HelpDeskScreen extends ConsumerStatefulWidget {
  const HelpDeskScreen({super.key});

  @override
  ConsumerState<HelpDeskScreen> createState() => _HelpDeskScreenState();
}

class _HelpDeskScreenState extends ConsumerState<HelpDeskScreen> {
  static const _categories = [
    'Account & Login',
    'Membership',
    'Events',
    'Technical Issue',
    'Other',
  ];

  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  String _category = _categories.first;
  bool _sending = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final subject = _subjectController.text.trim();
    final message = _messageController.text.trim();

    if (subject.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a subject and description.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _sending = true);

    final ok = await ref.read(contentServiceProvider).submitSupportTicket(
          category: _category,
          subject: subject,
          message: message,
        );

    if (!mounted) return;
    setState(() => _sending = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit your ticket. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    _subjectController.clear();
    _messageController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.tr('help.sent'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: Text(l10n.tr('help.title')),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'My Support Tickets',
            onPressed: () => AppNavigation.push(context, '/help-desk-requests'),
            icon: const Icon(Icons.receipt_long_rounded, color: Colors.white),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0758C9), Color(0xFF042E6E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.support_agent_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.isMalayalam
                        ? 'ഞങ്ങൾ സഹായത്തിനായി തയ്യാറാണ്'
                        : 'We are here to help',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.isMalayalam
                        ? 'പ്രവൃത്തി ദിവസങ്ങളിൽ രാവിലെ 9 മണി മുതൽ വൈകുന്നേരം 6 മണി വരെ'
                        : 'Monday – Saturday, 9:00 AM to 6:00 PM',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _contactRow(
              Icons.call_rounded,
              l10n.isMalayalam ? 'ഫോൺ' : 'Phone',
              '+91 484 249 1234',
            ),
            const SizedBox(height: 10),
            _contactRow(
              Icons.mail_outline_rounded,
              l10n.isMalayalam ? 'ഇമെയിൽ' : 'Email',
              'support@cheraitourism.com',
            ),
            const SizedBox(height: 22),
            Text(
              l10n.isMalayalam ? 'പുതിയ ടിക്കറ്റ്' : 'Raise a Support Ticket',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: InputDecoration(
                labelText: l10n.tr('help.category'),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: [
                for (final category in _categories)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _category = value);
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _subjectController,
              decoration: InputDecoration(
                labelText: l10n.tr('help.subject'),
                prefixIcon: const Icon(Icons.subject_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _messageController,
              minLines: 4,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: l10n.tr('help.message'),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 18),
            AppButton(
              label: _sending ? l10n.tr('common.sending') : l10n.tr('help.submit'),
              loading: _sending,
              onPressed: _submit,
            ),
            const SizedBox(height: 28),
            Text(
              l10n.isMalayalam ? 'പതിവായി ചോദിക്കുന്ന ചോദ്യങ്ങൾ' : 'Frequently Asked Questions',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _faqTile(
              l10n.isMalayalam
                  ? 'എന്റെ പാസ്‌വേഡ് എങ്ങനെ പുനഃസ്ഥാപിക്കാം?'
                  : 'How do I reset my password?',
              l10n.isMalayalam
                  ? 'ലോഗിൻ സ്ക്രീനിൽ "പാസ്‌വേഡ് മറന്നോ?" എന്നതിൽ ടാപ്പ് ചെയ്ത് മൊബൈൽ നമ്പർ ഉപയോഗിച്ച് OTP വഴി പുനഃസ്ഥാപിക്കാം.'
                  : 'Tap "Forgot Password?" on the login screen and use the OTP sent to your registered mobile number.',
            ),
            _faqTile(
              l10n.isMalayalam
                  ? 'അക്കൗണ്ട് സജീവമാക്കാൻ എന്താണ് വേണ്ടത്?'
                  : 'What do I need to activate my account?',
              l10n.isMalayalam
                  ? 'രജിസ്റ്റർ ചെയ്ത മൊബൈൽ നമ്പറും അസോസിയേഷൻ അംഗത്വ നമ്പറും ആവശ്യമാണ്.'
                  : 'Your registered mobile number and your association membership number.',
            ),
            _faqTile(
              l10n.isMalayalam
                  ? 'ബിലോംഗ് കാർഡ് എങ്ങനെ ഉപയോഗിക്കാം?'
                  : 'How is the BELONG card used?',
              l10n.isMalayalam
                  ? 'നിങ്ങളുടെ അംഗത്വ നമ്പറും പ്രോപ്പർട്ടി വിവരങ്ങളും അടങ്ങിയ ഡിജിറ്റൽ കാർഡ് കാണിക്കുക.'
                  : 'Show your digital membership card with your member ID and property details.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _contactRow(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.secondaryText,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _faqTile(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: ExpansionTile(
        shape: const Border(),
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        children: [
          Text(
            answer,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
