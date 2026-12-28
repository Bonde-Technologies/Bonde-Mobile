import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'profile_widgets.dart';
import 'security_screens.dart';

class EmailScreen extends StatefulWidget {
  const EmailScreen({super.key});
  @override
  State<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends State<EmailScreen> {
  final email = TextEditingController();
  bool requested = false, busy = false;
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Email address',
    load: (r) => r.get('/profile'),
    builder: (context, p, r, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCopy('Current email: ${p['email']}'),
        const ProfileNotice(
          'A new email must be confirmed before it becomes your sign-in and billing email.',
        ),
        BondeTextField(
          controller: email,
          label: 'New email',
          keyboardType: TextInputType.emailAddress,
        ),
        SizedBox(height: context.dsH(24)),
        if (requested)
          const ProfileNotice(
            'Check your current and new inboxes and follow the confirmation instructions. Then refresh your email below.',
          ),
        BondeButton.primary(
          borderRadius: 28,
          onPressed: busy
              ? null
              : () async {
                  if (!RegExp(
                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                  ).hasMatch(email.text.trim())) {
                    profileMessage(context, 'Enter a valid email address.');
                    return;
                  }
                  await profileSheet<void>(
                    context,
                    ProfilePasscode(
                      onSubmit: (pin) async {
                        await r.post('/profile/email-change', {
                          'email': email.text.trim(),
                          'passcode': pin,
                        });
                        if (context.mounted) {
                          Navigator.pop(context);
                          setState(() => requested = true);
                        }
                      },
                    ),
                  );
                },
          label: 'Request email change',
        ),
        if (requested)
          BondeButton.text(
            isLoading: busy,
            onPressed: () async {
              setState(() => busy = true);
              try {
                await r.post('/profile/email-change/sync');
                await refresh();
                if (context.mounted) {
                  await context.read<SessionCubit>().refreshProfileNow();
                }
                if (context.mounted) {
                  profileMessage(context, 'Verified email refreshed.');
                }
              } catch (e) {
                if (context.mounted) profileMessage(context, profileError(e));
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
            label: 'I’ve confirmed my email — refresh',
          ),
      ],
    ),
  );
}
