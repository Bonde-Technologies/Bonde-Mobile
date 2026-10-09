import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/kyc_repository.dart';
import '../kyc_cubit.dart';
import 'widgets/document_submitted_sheet.dart';
import 'widgets/kyc_input_card.dart';

/// Identity verification screen.
///
/// Collects the 11-digit BVN and NIN. The BVN is checked against the provider
/// in one synchronous call and the NIN is stored (hashed) for records, but the
/// screen presents the prototype's "details submitted" review flow. A missing
/// or already-verified status renders the confirmed state instead of the form.
class KycVerificationScreen extends StatefulWidget {
  const KycVerificationScreen({super.key, this.cubit});

  /// Optional injection point for tests; when omitted a cubit is built from
  /// the DI graph and owned (and closed) by this screen.
  final KycCubit? cubit;

  @override
  State<KycVerificationScreen> createState() => _KycVerificationScreenState();
}

class _KycVerificationScreenState extends State<KycVerificationScreen> {
  late final KycCubit _cubit;
  final TextEditingController _bvnController = TextEditingController();
  final TextEditingController _ninController = TextEditingController();
  final FocusNode _bvnFocusNode = FocusNode();
  final FocusNode _ninFocusNode = FocusNode();
  String? _bvnError;
  String? _ninError;

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        KycCubit(getIt<KycRepository>(), getIt<LoggingService>());
    unawaited(_cubit.load());
  }

  @override
  void dispose() {
    _bvnController.dispose();
    _ninController.dispose();
    _bvnFocusNode.dispose();
    _ninFocusNode.dispose();
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final String bvn = _bvnController.text.trim();
    final String nin = _ninController.text.trim();
    setState(() {
      _bvnError = _validate(bvn, 'BVN');
      _ninError = _validate(nin, 'NIN');
    });
    if (_bvnError != null || _ninError != null) return;

    await _cubit.submit(bvn: bvn, nin: nin);
    if (!mounted) return;

    final KycState state = _cubit.state;
    // A rejected request leaves an inline error on the form; only a completed
    // submission advances to the review sheet.
    if (state is! KycLoaded || state.submitting || state.error != null) return;

    final bool? backToHome = await DocumentSubmittedBottomSheet.show(context);
    if (backToHome == true && mounted) {
      unawaited(Navigator.of(context).maybePop());
    }
  }

  @override
  Widget build(BuildContext context) => BlocProvider<KycCubit>.value(
    value: _cubit,
    child: BondeScaffold(
      showBack: false,
      leading: _BackTile(onTap: () => Navigator.of(context).maybePop()),
      body: BlocBuilder<KycCubit, KycState>(
        builder: (context, state) => switch (state) {
          KycInitial() ||
          KycLoading() => const _KycSkeleton(),
          KycFailure(:final failure) => ErrorView(
            message: failure.message,
            onRetry: () => _cubit.load(),
          ),
          KycLoaded(:final status, :final submitting, :final error) =>
            status.identityVerified
                ? _VerifiedView(onDone: () => Navigator.of(context).maybePop())
                : _KycForm(
                    bvnController: _bvnController,
                    ninController: _ninController,
                    bvnFocusNode: _bvnFocusNode,
                    ninFocusNode: _ninFocusNode,
                    bvnError: _bvnError,
                    ninError: _ninError,
                    error: error,
                    submitting: submitting,
                    onSubmit: _submit,
                  ),
        },
      ),
    ),
  );
}

/// Keeps the destination page visible while the identity status is fetched.
class _KycSkeleton extends StatelessWidget {
  const _KycSkeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(context.dsW(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SkeletonBox(width: context.dsW(220), height: context.dsH(26)),
                SizedBox(height: context.dsH(12)),
                SkeletonBox(width: double.infinity, height: context.dsH(14)),
                SizedBox(height: context.dsH(6)),
                SkeletonBox(width: context.dsW(250), height: context.dsH(14)),
                SizedBox(height: context.dsH(20)),
                const _KycInputSkeleton(),
                SizedBox(height: context.dsH(16)),
                const _KycInputSkeleton(),
              ],
            ),
          ),
        ),
        SizedBox(height: context.dsH(16)),
        SkeletonBox(height: context.dsH(52), radius: context.dsR(16)),
      ],
    ),
  );
}

class _KycInputSkeleton extends StatelessWidget {
  const _KycInputSkeleton();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SkeletonBox(width: context.dsW(70), height: context.dsH(16)),
        SizedBox(height: context.dsH(10)),
        SkeletonBox(width: double.infinity, height: context.dsH(12)),
        SizedBox(height: context.dsH(5)),
        SkeletonBox(width: context.dsW(210), height: context.dsH(12)),
        SizedBox(height: context.dsH(16)),
        SkeletonBox(height: context.dsH(48), radius: context.dsR(12)),
      ],
    ),
  );
}

String? _validate(String value, String label) {
  if (value.isEmpty) return 'Enter your $label';
  if (!RegExp(r'^\d{11}$').hasMatch(value)) return '$label must be 11 digits';
  return null;
}

/// Rounded back button tile matching the prototype's app bar.
class _BackTile extends StatelessWidget {
  const _BackTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: context.dsW(40),
      height: context.dsW(40),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Brand.surfaceContainer,
        borderRadius: BorderRadius.circular(context.dsR(12)),
      ),
      child: Icon(
        Icons.arrow_back_ios_new,
        size: context.dsW(16),
        color: Brand.onSurface,
      ),
    ),
  );
}

/// Confirmed state shown when the BVN is already verified.
class _VerifiedView extends StatelessWidget {
  const _VerifiedView({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(20),
      vertical: context.dsH(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'You are verified',
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(22),
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(8)),
        Text(
          'Your BVN has been verified and your NIN is stored securely on '
          'file. Nothing else is required.',
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(14),
            height: 1.35,
          ),
        ),
        SizedBox(height: context.dsH(24)),
        const _StatusRow(
          label: 'BVN',
          detail: 'Verified',
          color: Brand.success,
        ),
        SizedBox(height: context.dsH(12)),
        const _StatusRow(label: 'NIN', detail: 'On file', color: Brand.info),
        SizedBox(height: context.dsH(32)),
        BondeButton.primary(
          label: 'Back to home',
          expanded: true,
          onPressed: onDone,
        ),
      ],
    ),
  );
}

/// Collection form for users whose identity is not yet verified.
class _KycForm extends StatelessWidget {
  const _KycForm({
    required this.bvnController,
    required this.ninController,
    required this.bvnFocusNode,
    required this.ninFocusNode,
    required this.bvnError,
    required this.ninError,
    required this.error,
    required this.submitting,
    required this.onSubmit,
  });

  final TextEditingController bvnController;
  final TextEditingController ninController;
  final FocusNode bvnFocusNode;
  final FocusNode ninFocusNode;
  final String? bvnError;
  final String? ninError;
  final String? error;
  final bool submitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(context.dsW(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Your BVN & NIN Details',
                  style: TextStyle(
                    color: Brand.onSurface,
                    fontSize: context.dsSp(22),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: context.dsH(8)),
                Text(
                  'Enter your BVN and NIN number below. This helps us verify '
                  'your identity securely',
                  style: TextStyle(
                    color: Brand.onSurfaceVariant,
                    fontSize: context.dsSp(14),
                    height: 1.35,
                  ),
                ),
                SizedBox(height: context.dsH(20)),
                KycInputCard(
                  icon: Icons.badge_outlined,
                  title: 'BVN',
                  description:
                      'We use your BVN to confirm your personal details. We do '
                      'not have access to your bank account, transaction '
                      'history or any other sensitive data',
                  label: 'BVN number',
                  hintText: 'Enter BVN number',
                  controller: bvnController,
                  focusNode: bvnFocusNode,
                  errorText: bvnError,
                  enabled: !submitting,
                ),
                SizedBox(height: context.dsH(16)),
                KycInputCard(
                  icon: Icons.badge_outlined,
                  title: 'NIN',
                  description:
                      'Your NIN is used only to verify your identity. We\u2019ll '
                      'only receive the database and the mobile number linked '
                      'to your NIN',
                  label: 'NIN number',
                  hintText: 'Enter NIN number',
                  controller: ninController,
                  focusNode: ninFocusNode,
                  errorText: ninError,
                  enabled: !submitting,
                ),
                if (error != null) ...<Widget>[
                  SizedBox(height: context.dsH(16)),
                  _InlineError(message: error!),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: context.dsH(16)),
        BondeButton.primary(
          label: 'Continue',
          expanded: true,
          isLoading: submitting,
          onPressed: submitting ? null : onSubmit,
        ),
      ],
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(16),
      vertical: context.dsH(12),
    ),
    decoration: BoxDecoration(
      color: Brand.error.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(context.dsR(12)),
      border: Border.all(color: Brand.error.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: <Widget>[
        Icon(Icons.error_outline, color: Brand.error, size: context.dsW(18)),
        SizedBox(width: context.dsW(10)),
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: Brand.error, fontSize: context.dsSp(13)),
          ),
        ),
      ],
    ),
  );
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.detail,
    required this.color,
  });

  final String label;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(16),
      vertical: context.dsH(16),
    ),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Row(
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(15),
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Row(
          children: <Widget>[
            Icon(Icons.check_circle, color: color, size: context.dsW(18)),
            SizedBox(width: context.dsW(6)),
            Text(
              detail,
              style: TextStyle(
                color: color,
                fontSize: context.dsSp(14),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
