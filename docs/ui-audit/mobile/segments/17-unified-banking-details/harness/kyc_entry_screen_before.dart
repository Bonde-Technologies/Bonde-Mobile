import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/state/finance_revision.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'finance_setup_screen_before.dart';
import 'package:bonde/features/finance/kyc_entry_repository.dart';
import 'kyc_submission_sheet_before.dart';

/// Figma's identifier entry, adapted to the supported BVN-only banking contract.
class KycEntryScreen extends StatefulWidget {
  const KycEntryScreen({super.key, this.repository, this.openConsent});
  final KycEntryRepository? repository;
  final Future<bool> Function(Uri)? openConsent;
  @override
  State<KycEntryScreen> createState() => _KycEntryScreenState();
}

class _KycEntryScreenState extends State<KycEntryScreen>
    with WidgetsBindingObserver {
  late final _repo =
      widget.repository ?? KycEntryRepository(getIt<ApiClient>());
  late final SessionCubit _session;
  late final int _revision;
  late final String? _owner;
  StreamSubscription<SessionState>? _subscription;
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _bvn = TextEditingController();
  final _bvnFocus = FocusNode();
  final _fields = {
    for (final name in [
      'phone',
      'firstName',
      'lastName',
      'dob',
      'line1',
      'city',
      'state',
      'postalCode',
    ])
      name: TextEditingController(),
  };
  CancelToken? _cancel;
  Map<String, dynamic>? _overview, _profile;
  String? _error, _consentUrl;
  bool _busy = false, _details = false, _consent = false, _reveal = false;
  bool _uncertain = false, _lost = false, _dateOpen = false, _external = false;
  int _epoch = 0;
  bool _sheetOpen = false, _receiptOnReturn = false;
  String _readStatus(Map<String, dynamic> value) {
    if (!value.containsKey('customer')) return 'UNKNOWN';
    final customer = value['customer'];
    if (customer == null) return 'PENDING';
    if (customer is! Map || customer['bankStatus'] is! String) return 'UNKNOWN';
    return customer['bankStatus'] as String;
  }

  String get _status => _overview == null ? 'UNKNOWN' : _readStatus(_overview!);
  KycReceiptData? get _receipt {
    if (_uncertain || _lost || _overview == null) return null;
    final stage = switch (_status) {
      'PROCESSING' => KycReceiptStage.processing,
      'REVIEW' => KycReceiptStage.review,
      'READY' => KycReceiptStage.ready,
      _ => null,
    };
    if (stage == null) return null;
    return KycReceiptData(
      stage: stage,
      requiresConsent:
          stage == KycReceiptStage.processing && _consentUrl != null,
      warning: _error,
    );
  }

  Future<void> _showReceipt() async {
    final data = _receipt;
    if (!_visible || _busy || _sheetOpen || data == null) return;
    final epoch = _epoch;
    setState(() => _sheetOpen = true);
    KycReceiptAction? action;
    try {
      action = await KycSubmissionSheet.show(
        context,
        data: data,
        isOwnerActive: () => _owned && epoch == _epoch,
        ownerChanges: _session.stream,
      );
    } finally {
      if (mounted) {
        setState(() => _sheetOpen = false);
      } else {
        _sheetOpen = false;
      }
    }
    if (!mounted || !_current(epoch) || action == null) return;
    switch (action) {
      case KycReceiptAction.home:
        context.go(AppRoutes.home);
      case KycReceiptAction.consent:
        _receiptOnReturn = true;
        await _openConsent();
        if (mounted && _current(epoch) && !_external) {
          _receiptOnReturn = false;
          await _showReceipt();
        }
      case KycReceiptAction.refresh:
        final loaded = await _load(
          reconcile: ['PROCESSING', 'REVIEW'].contains(_status),
        );
        if (loaded && mounted && _visible) await _showReceipt();
      case KycReceiptAction.dismissed:
        break;
    }
  }

  bool get _configured {
    final value = _overview?['capabilities'];
    final capabilities = value is Map ? value : null;
    return capabilities?['bankingConfigured'] == true &&
        capabilities?['bankingProvider'] == 'flutterwave';
  }

  bool get _owned {
    final s = _session.state;
    return mounted &&
        !_session.isClosed &&
        !_lost &&
        _revision == _session.enrollmentRevision &&
        s is SessionAuthenticated &&
        s.user?.id == _owner &&
        _owner != null &&
        s.user?.isEmailVerified == true &&
        s.passcodeSet == true &&
        s.passcodeUnlocked;
  }

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool get _visible =>
      _owned && _foreground && (ModalRoute.of(context)?.isCurrent ?? true);
  bool _current(int epoch) => _visible && epoch == _epoch;
  bool get _editable =>
      _overview != null &&
      _profile != null &&
      _configured &&
      _status == 'PENDING' &&
      !_uncertain &&
      !_lost;

  @override
  void initState() {
    super.initState();
    _session = context.read<SessionCubit>();
    _revision = _session.enrollmentRevision;
    final s = _session.state;
    _owner = s is SessionAuthenticated ? s.user?.id : null;
    _subscription = _session.stream.listen((_) {
      if (!_owned) _interrupt(sessionLost: true);
    });
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (_owned) {
          unawaited(_load());
        } else {
          _interrupt(sessionLost: true);
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ModalRoute.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          !_dateOpen &&
          !_sheetOpen &&
          !(ModalRoute.of(context)?.isCurrent ?? true)) {
        _interrupt();
      }
    });
  }

  void _clear() {
    _bvn.clear();
    for (final c in _fields.values) {
      c.clear();
    }
    _consent = false;
    _reveal = false;
    _details = false;
  }

  void _interrupt({bool sessionLost = false}) {
    _epoch++;
    _cancel?.cancel('KYC owner left the active entry');
    if (!mounted) return;
    final hadDraft =
        _bvn.text.isNotEmpty ||
        _details ||
        _fields.values.any((field) => field.text.isNotEmpty);
    setState(() {
      _clear();
      _busy = false;
      _lost = _lost || sessionLost;
      if (sessionLost) {
        _overview = null;
        _profile = null;
        _consentUrl = null;
      }
      _error = sessionLost
          ? 'Your session changed. Reopen verification from your current account.'
          : _uncertain
          ? 'Submission was interrupted. Check status before trying again.'
          : hadDraft
          ? 'Verification paused. Re-enter your details to continue.'
          : null;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _interrupt();
    }
    if (state == AppLifecycleState.resumed && _external) {
      _external = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _visible && !_busy) unawaited(_resumeConsent());
      });
    }
  }

  Future<void> _resumeConsent() async {
    final reopen = _receiptOnReturn;
    _receiptOnReturn = false;
    final loaded = await _load(reconcile: true);
    if (loaded && mounted && _visible && reopen) await _showReceipt();
  }

  @override
  void dispose() {
    _epoch++;
    _cancel?.cancel('KYC entry disposed');
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _bvnFocus.dispose();
    _bvn.dispose();
    for (final c in _fields.values) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<bool> _load({bool reconcile = false}) async {
    if (_busy || !_visible) return false;
    final epoch = ++_epoch;
    final cancel = _cancel = CancelToken();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (reconcile) {
        await _repo.reconcile(cancel);
        if (!_current(epoch)) return false;
      }
      final overview = await _repo.overview(cancel);
      if (!_current(epoch)) return false;
      if (overview['userId'] != _owner) {
        _interrupt(sessionLost: true);
        return false;
      }
      final profile = await _repo.profile(cancel);
      if (!_current(epoch)) return false;
      if (profile['id'] != _owner || profile['emailVerified'] != true) {
        _interrupt(sessionLost: true);
        return false;
      }
      final status = _readStatus(overview);
      String? url, consentWarning;
      if (status == 'PROCESSING') {
        try {
          final consent = await _repo.consent(cancel);
          if (!_current(epoch)) return false;
          final value = consent['consentUrl'];
          if (consent['processing'] is! bool ||
              (value != null &&
                  (value is! String || consent['processing'] != true))) {
            throw const FormatException('Unconfirmed consent response');
          }
          if (value is String) url = flutterwaveConsentUri(value).toString();
        } catch (_) {
          if (!_current(epoch)) return false;
          consentWarning =
              'Could not confirm Flutterwave consent status. Refresh status to check your next step.';
        }
      }
      if (!_current(epoch)) return false;
      setState(() {
        _overview = overview;
        _profile = profile;
        _consentUrl = url;
        _error = consentWarning;
        _uncertain = false;
        if (_status != 'PENDING') _clear();
      });
      financeRevision.value++;
      return true;
    } catch (_) {
      if (_current(epoch)) {
        setState(() {
          _consentUrl = null;
          _error = _overview == null
              ? 'Could not check verification status. Try again.'
              : 'Could not refresh. Showing your last confirmed banking status. Try again.';
        });
      }
      return false;
    } finally {
      if (_current(epoch)) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _back() {
    if (!_visible || _sheetOpen) return;
    if (_details && !_busy) {
      setState(() {
        _details = false;
        _consent = false;
        _error = null;
      });
      _top();
      return;
    }
    if (_busy) return;
    _clear();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.profile);
    }
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() {
    if (_busy || !_visible || !_editable) return;
    if (!RegExp(r'^\d{11}$').hasMatch(_bvn.text)) {
      setState(() {
        _error =
            'Your BVN must contain exactly 11 digits. You entered ${_bvn.text.length}.';
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _details = true;
      _reveal = false;
      _error = null;
      _fields['phone']!.text = _profile?['phone'] as String? ?? '';
    });
    _top();
  }

  Future<void> _pickDate() async {
    if (_busy || !_visible) return;
    final epoch = _epoch;
    _dateOpen = true;
    final now = DateUtils.dateOnly(DateTime.now());
    final current = DateTime.tryParse(_fields['dob']!.text);
    final date = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now.subtract(const Duration(days: 1)),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Select date of birth',
    );
    _dateOpen = false;
    if (date != null && _current(epoch)) {
      _fields['dob']!.text =
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (_busy || !_visible || !_editable || !_details) return;
    if (!_form.currentState!.validate() || !_consent) {
      setState(() {
        _error = _consent
            ? 'Complete the highlighted details.'
            : 'Complete your details and give consent to continue.';
      });
      return;
    }
    final epoch = ++_epoch;
    final cancel = _cancel = CancelToken();
    final values = {
      for (final f in _fields.entries) f.key: f.value.text.trim(),
    };
    final body = <String, dynamic>{...values}..remove('phone');
    body.addAll({
      'identityType': 'BVN',
      'identityNumber': _bvn.text,
      'consent': true,
    });
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _reveal = false;
    });
    try {
      // Recheck authoritative status before any new initiation, including retries.
      final overview = await _repo.overview(cancel);
      if (!_current(epoch)) return;
      if (overview['userId'] != _owner) {
        _interrupt(sessionLost: true);
        return;
      }
      final rawCustomer = overview['customer'];
      final customer = rawCustomer is Map ? rawCustomer : null;
      final status = _readStatus(overview);
      if (status != 'PENDING' ||
          (overview['capabilities'] as Map?)?['bankingConfigured'] != true ||
          (overview['capabilities'] as Map?)?['bankingProvider'] !=
              'flutterwave') {
        setState(() {
          _overview = overview;
          _busy = false;
          _clear();
        });
        await _load();
        return;
      }
      if (values['phone'] != _profile?['phone']) {
        await _repo.updatePhone(values['phone']!, cancel);
        if (!_current(epoch)) return;
      }
      _uncertain = true;
      final result = await _repo.start(body, cancel);
      if (!_current(epoch)) return;
      if (result['processing'] != true) {
        throw StateError('Unconfirmed verification response');
      }
      String? acceptedUrl;
      final consentValue = result['consentUrl'];
      if (consentValue != null) {
        try {
          acceptedUrl = flutterwaveConsentUri(
            consentValue as String,
          ).toString();
        } catch (_) {
          _error =
              'Could not confirm Flutterwave consent status. Refresh status to check your next step.';
        }
      }
      setState(() {
        _clear();
        _consentUrl = acceptedUrl;
        _overview = {
          ...overview,
          'customer': <String, dynamic>{
            ...?customer?.cast<String, dynamic>(),
            'bankStatus': 'PROCESSING',
          },
        };
        _uncertain = false;
        _busy = false;
      });
      financeRevision.value++;
      if (mounted && _current(epoch)) await _showReceipt();
    } catch (error) {
      if (!_current(epoch)) return;
      final rejected =
          error is ApiFailure && [400, 422].contains(error.statusCode);
      setState(() {
        _busy = false;
        if (rejected) _uncertain = false;
        _error = rejected
            ? 'Verification could not be started. Check your details and try again.'
            : 'We could not confirm submission. Check status before trying again.';
      });
    }
  }

  Future<void> _openConsent() async {
    if (_busy || !_visible || _consentUrl == null) return;
    final epoch = _epoch;
    try {
      final uri = flutterwaveConsentUri(_consentUrl!);
      setState(() {
        _busy = true;
        _error = null;
      });
      _external = true;
      final opened =
          await (widget.openConsent?.call(uri) ??
              launchUrl(uri, mode: LaunchMode.externalApplication));
      if (!_current(epoch)) return;
      setState(() {
        _busy = false;
        if (!opened) {
          _external = false;
          _error = 'Could not open Flutterwave consent. Try again.';
        }
      });
    } catch (_) {
      if (_current(epoch)) {
        setState(() {
          _external = false;
          _busy = false;
          _error = 'Could not open Flutterwave consent. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable = _editable;
    return PopScope<Object?>(
      canPop: !_busy && !_details && !_sheetOpen && context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF141313),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: IconButton(
                        key: const ValueKey('kyc-back'),
                        tooltip: _details ? 'Back to identifiers' : 'Back',
                        onPressed: _busy ? null : _back,
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF1B1B1D),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      key: const ValueKey('kyc-scroll'),
                      controller: _scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                _details
                                    ? 'Your legal details'
                                    : 'Your BVN & NIN Details',
                                style: _title,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _details
                                  ? 'Use your legal details to continue to Flutterwave BVN consent.'
                                  : 'Enter your BVN to verify your identity securely. NIN is not required for this banking setup.',
                              style: _body,
                            ),
                            const SizedBox(height: 20),
                            if (_error != null) ...[
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _error!,
                                  style: _body.copyWith(
                                    color: const Color(0xFFFFB49D),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (_busy && _overview == null)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            if (_overview == null && !_busy && !_lost)
                              TextButton(
                                onPressed: () => _load(),
                                child: const Text('Try again'),
                              ),
                            if (editable && !_details) ...[
                              _IdentifierCard(
                                title: 'BVN',
                                description:
                                    'We use your BVN to confirm your personal details through Flutterwave. You will review and approve consent before your deposit account is created.',
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text('BVN number', style: _body),
                                    const SizedBox(height: 10),
                                    Stack(
                                      alignment: Alignment.centerRight,
                                      children: [
                                        Semantics(
                                          key: const ValueKey(
                                            'kyc-bvn-semantics',
                                          ),
                                          label: 'BVN number, private input',
                                          value:
                                              '${_bvn.text.length} digits entered',
                                          textField: true,
                                          obscured: true,
                                          enabled: !_busy,
                                          excludeSemantics: true,
                                          onTap: _busy
                                              ? null
                                              : _bvnFocus.requestFocus,
                                          onSetText: _busy
                                              ? null
                                              : (value) {
                                                  final digits = value
                                                      .replaceAll(
                                                        RegExp(r'[^0-9]'),
                                                        '',
                                                      );
                                                  final limited = digits
                                                      .substring(
                                                        0,
                                                        digits.length.clamp(
                                                          0,
                                                          11,
                                                        ),
                                                      );
                                                  setState(
                                                    () => _bvn.value =
                                                        TextEditingValue(
                                                          text: limited,
                                                          selection:
                                                              TextSelection.collapsed(
                                                                offset: limited
                                                                    .length,
                                                              ),
                                                        ),
                                                  );
                                                },
                                          child: TextFormField(
                                            key: const ValueKey('kyc-bvn'),
                                            controller: _bvn,
                                            focusNode: _bvnFocus,
                                            enabled: !_busy,
                                            obscureText: !_reveal,
                                            keyboardType: TextInputType.number,
                                            textInputAction:
                                                TextInputAction.done,
                                            autocorrect: false,
                                            enableSuggestions: false,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                              LengthLimitingTextInputFormatter(
                                                11,
                                              ),
                                            ],
                                            style: _input,
                                            decoration:
                                                _decoration(
                                                  'Enter BVN number',
                                                ).copyWith(
                                                  suffixIcon: const SizedBox(
                                                    width: 48,
                                                  ),
                                                ),
                                            onChanged: (_) => setState(() {}),
                                            onFieldSubmitted: (_) => _next(),
                                          ),
                                        ),
                                        IconButton(
                                          key: const ValueKey('kyc-bvn-reveal'),
                                          tooltip: _reveal
                                              ? 'Hide BVN'
                                              : 'Show BVN',
                                          onPressed: _busy
                                              ? null
                                              : () => setState(
                                                  () => _reveal = !_reveal,
                                                ),
                                          icon: Icon(
                                            _reveal
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Enter all 11 digits of your BVN.',
                                      style: _small,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              const _IdentifierCard(
                                title: 'NIN',
                                description:
                                    'NIN verification is not part of this banking setup. You do not need to enter or share your NIN here.',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 18,
                                      color: Color(0xFFC8C8C9),
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text('Not required', style: _body),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (editable && _details) ...[
                              const Text(
                                'Required for your deposit account',
                                style: _title,
                              ),
                              const SizedBox(height: 16),
                              for (final f in _fields.entries)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(_labels[f.key]!, style: _body),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        key: ValueKey('kyc-${f.key}'),
                                        controller: f.value,
                                        enabled: !_busy,
                                        readOnly: f.key == 'dob',
                                        onTap: f.key == 'dob'
                                            ? _pickDate
                                            : null,
                                        style: _input,
                                        autocorrect: false,
                                        enableSuggestions: false,
                                        textInputAction: TextInputAction.next,
                                        keyboardType: f.key == 'phone'
                                            ? TextInputType.phone
                                            : TextInputType.text,
                                        maxLength: _limits[f.key],
                                        buildCounter:
                                            (
                                              _, {
                                              required currentLength,
                                              required isFocused,
                                              required maxLength,
                                            }) => null,
                                        decoration:
                                            _decoration(
                                              f.key == 'dob'
                                                  ? 'Choose your date of birth'
                                                  : _labels[f.key]!,
                                            ).copyWith(
                                              suffixIcon: f.key == 'dob'
                                                  ? IconButton(
                                                      tooltip:
                                                          'Choose date of birth',
                                                      onPressed: _busy
                                                          ? null
                                                          : _pickDate,
                                                      icon: const Icon(
                                                        Icons
                                                            .calendar_month_outlined,
                                                      ),
                                                    )
                                                  : null,
                                            ),
                                        validator: (v) => _validate(f.key, v),
                                      ),
                                    ],
                                  ),
                                ),
                              CheckboxListTile(
                                key: const ValueKey('kyc-consent'),
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                value: _consent,
                                onChanged: _busy
                                    ? null
                                    : (v) =>
                                          setState(() => _consent = v ?? false),
                                title: const Text(
                                  'I consent to Flutterwave validating my identity and creating a dedicated deposit account.',
                                  style: _body,
                                ),
                              ),
                              const Text(
                                'Continue opens the next step. You must complete Flutterwave consent before verification can finish.',
                                style: _small,
                              ),
                            ],
                            if (_overview != null && !editable) ...[
                              Text(
                                _lost
                                    ? 'Session changed'
                                    : _uncertain
                                    ? (_busy
                                          ? 'Submitting verification…'
                                          : 'Check your submission')
                                    : (_status == 'PENDING' && !_configured)
                                    ? 'Verification unavailable'
                                    : _status == 'READY'
                                    ? 'Banking verification complete'
                                    : _status == 'REVIEW'
                                    ? 'Verification needs review'
                                    : _status == 'PROCESSING'
                                    ? 'Verification processing'
                                    : 'Verification status unavailable',
                                style: _title,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _uncertain
                                    ? (_busy
                                          ? 'Wait while we send your details securely.'
                                          : 'Check the existing request before submitting again.')
                                    : (_status == 'PENDING' && !_configured)
                                    ? 'Banking verification is currently unavailable. You can check again later.'
                                    : _status == 'READY'
                                    ? 'Your bank account is verified. Card setup is a separate step in Banking & activity.'
                                    : _status == 'REVIEW'
                                    ? 'Your setup needs support review. Check for an update before trying again.'
                                    : _status == 'PROCESSING'
                                    ? (_consentUrl != null
                                          ? 'Complete Flutterwave consent, then return here to check your verification status.'
                                          : 'Waiting for a provider update. Refresh status to check your next step.')
                                    : 'We could not confirm your verification status. Refresh or contact support.',
                                style: _body,
                              ),
                              if (_receipt != null) ...[
                                const SizedBox(height: 16),
                                _button(
                                  'View submission receipt',
                                  _busy ? null : _showReceipt,
                                  key: const ValueKey('kyc-view-receipt'),
                                ),
                              ],
                              if (_consentUrl != null &&
                                  _status == 'PROCESSING') ...[
                                const SizedBox(height: 20),
                                _button(
                                  'Continue Flutterwave consent',
                                  _busy ? null : _openConsent,
                                  key: const ValueKey('kyc-open-consent'),
                                ),
                              ],
                              const SizedBox(height: 16),
                              TextButton(
                                onPressed: _busy || _lost
                                    ? null
                                    : () => _load(
                                        reconcile:
                                            _uncertain ||
                                            [
                                              'PROCESSING',
                                              'REVIEW',
                                            ].contains(_status),
                                      ),
                                child: const Text('Refresh status'),
                              ),
                              TextButton(
                                onPressed: _busy || _lost
                                    ? null
                                    : () => context.push(
                                        AppRoutes.bankingActivity,
                                      ),
                                child: const Text('Banking & activity'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (editable)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: _button(
                        _busy ? 'Please wait…' : 'Continue',
                        _busy
                            ? null
                            : _details
                            ? _submit
                            : _next,
                        key: const ValueKey('kyc-continue'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _title = TextStyle(
    fontFamily: 'Geist',
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const _body = TextStyle(
    fontFamily: 'Geist',
    fontSize: 14,
    height: 20 / 14,
    color: Color(0xFFC8C8C9),
  );
  static const _small = TextStyle(
    fontFamily: 'Geist',
    fontSize: 12,
    height: 18 / 12,
    color: Color(0xFFC8C8C9),
  );
  static const _input = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 24 / 16,
    color: Colors.white,
  );
  static const _labels = {
    'phone': 'Contact phone (+234...)',
    'firstName': 'Legal first name',
    'lastName': 'Legal last name',
    'dob': 'Date of birth',
    'line1': 'Residential address',
    'city': 'City',
    'state': 'State',
    'postalCode': 'Postal code',
  };
  static const _limits = {
    'phone': 16,
    'firstName': 100,
    'lastName': 100,
    'line1': 200,
    'city': 100,
    'state': 100,
    'postalCode': 20,
  };
  String? _validate(String key, String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return key == 'dob'
          ? 'Choose your date of birth.'
          : 'Please complete this field.';
    }
    if (key == 'phone' && !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(v)) {
      return 'Use international format, for example +234...';
    }
    if (key == 'dob' && !validBirthDate(v)) {
      return 'Choose a valid date of birth before today.';
    }
    return null;
  }

  static InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: _input.copyWith(color: const Color(0xFF8E8E93)),
    filled: true,
    fillColor: const Color(0xFF1B1B1D),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
    errorMaxLines: 4,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF3B393E)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF3B393E)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Brand.primary),
    ),
  );
  static Widget _button(String label, VoidCallback? onPressed, {Key? key}) =>
      FilledButton(
        key: key,
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Brand.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Geist',
            fontSize: 16,
            height: 24 / 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      );
}

class _IdentifierCard extends StatelessWidget {
  const _IdentifierCard({
    required this.title,
    required this.description,
    required this.child,
  });
  final String title, description;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF1B1B1D),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF2F2D32)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF232225),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Image.asset(
                  'assets/icons/kyc/identity.png',
                  width: 24,
                  height: 24,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 16,
                        height: 24 / 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 14,
                      height: 18 / 14,
                      color: Color(0xFFC8C8C9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        child,
      ],
    ),
  );
}
