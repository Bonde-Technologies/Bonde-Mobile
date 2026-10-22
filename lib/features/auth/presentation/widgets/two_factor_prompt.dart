import 'package:flutter/material.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_button.dart';
import '../../../../core/widgets/bonde_text_field.dart';

Future<String?> showTwoFactorPrompt(BuildContext context) => showDialog<String>(
  context: context,
  builder: (_) => const _TwoFactorPrompt(),
);

class _TwoFactorPrompt extends StatefulWidget {
  const _TwoFactorPrompt();
  @override
  State<_TwoFactorPrompt> createState() => _TwoFactorPromptState();
}

class _TwoFactorPromptState extends State<_TwoFactorPrompt> {
  final controller = TextEditingController();
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void submit() {
    final code = controller.text.trim();
    if (code.length < 6 || code.length > 20) {
      setState(() => error = 'Enter your 6-digit code or a recovery code.');
      return;
    }
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Two-factor authentication'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Enter the code from your authenticator app, or use a recovery code.',
          ),
          SizedBox(height: context.dsH(16)),
          BondeTextField(
            controller: controller,
            label: 'Authentication code',
            errorText: error,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => submit(),
            autofillHints: const [AutofillHints.oneTimeCode],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      BondeButton.primary(onPressed: submit, label: 'Verify', expanded: false),
    ],
  );
}
