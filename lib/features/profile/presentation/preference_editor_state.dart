import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/theme_cubit.dart';
import '../data/profile_repository.dart';
import '../data/profile_request_scope.dart';
import 'profile_preferences.dart';
import 'profile_widgets.dart';

/// Shared state for one explicit preference mutation and read-only recovery.
mixin PreferenceEditorState<T extends StatefulWidget> on State<T> {
  final feedbackKey = GlobalKey();
  void revealFeedback() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = feedbackKey.currentContext;
      if (mounted && target != null) {
        unawaited(
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 200),
          ),
        );
      }
    });
  }

  Map<String, dynamic>? latest;
  Map<String, dynamic>? pending;
  bool busy = false, needsRead = false, acknowledged = false;
  String? error, notice;
  bool get editable => !busy && !needsRead;
  Map<String, dynamic> values(Map<String, dynamic> source) => latest ?? source;
  Future<void> apply(Map<String, dynamic> settings) async {
    ProfileRequestScope.current?.check();
    await profilePreferencesUpdate(
      Map<String, dynamic>.from(settings)..remove('email'),
    );
    ProfileRequestScope.current?.check();
    if (!mounted) return;
    try {
      context.read<ThemeCubit>().setMode('${settings['theme'] ?? 'dark'}');
    } on ProviderNotFoundException {
      // The full application provides ThemeCubit; isolated previews may not.
    }
  }

  Future<Map<String, dynamic>> loadPreferences(ProfileRepository repo) async {
    final revision = ProfilePreferences.instance.revision;
    final source = await repo.get('/profile/preferences');
    if (revision != ProfilePreferences.instance.revision) {
      return latest ?? source;
    }
    latest = source;
    try {
      await apply(source);
    } on ProfileRequestRetired {
      rethrow;
    } catch (_) {
      error = 'Your settings loaded, but could not be cached on this device.';
    }
    return source;
  }

  Future<void> savePreferences(
    ProfileRepository repo,
    Map<String, dynamic> source,
    Map<String, dynamic> patch, {
    VoidCallback? onConfirmed,
  }) async {
    if (!editable || patch.isEmpty) return;
    setState(() {
      busy = true;
      error = notice = null;
      acknowledged = false;
      pending = Map.from(patch);
    });
    try {
      final result = await repo.updatePreferences(patch);
      ProfileRequestScope.current?.check();
      if (!mounted) return;
      acknowledged = true;
      latest = {...values(source), ...patch, ...result};
      onConfirmed?.call();
      await apply(latest!);
      if (mounted) {
        setState(() {
          pending = null;
          notice = 'Preferences saved.';
        });
      }
    } on ProfileRequestRetired {
      if (mounted) {
        setState(() {
          needsRead = true;
          error =
              'This update was interrupted. Check current settings before making another change.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          needsRead = true;
          error = acknowledged
              ? 'Preferences saved on your account. Refresh them to update this device.'
              : 'Could not confirm this update. Check current settings before trying again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        revealFeedback();
      }
    }
  }

  Future<void> checkPreferences(
    ProfileRepository repo, {
    VoidCallback? onConfirmed,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = notice = null;
    });
    try {
      final current = await repo.get('/profile/preferences');
      final matched =
          pending?.entries.every((e) => current[e.key] == e.value) ?? true;
      await apply(current);
      ProfileRequestScope.current?.check();
      if (!mounted) return;
      setState(() {
        latest = current;
        needsRead = false;
        pending = null;
        acknowledged = matched;
        notice = matched
            ? 'Current preferences confirmed.'
            : 'Current settings checked. Review your choices before saving again.';
        if (matched) onConfirmed?.call();
      });
    } on ProfileRequestRetired {
      // Retired reads cannot change local preferences.
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Unable to check current settings. Try the check again; no update was resent.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
        revealFeedback();
      }
    }
  }

  Widget feedback(ProfileRepository repo, {VoidCallback? onConfirmed}) =>
      Column(
        key: feedbackKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null || notice != null)
            Semantics(liveRegion: true, child: ProfileNotice(error ?? notice!)),
          if (busy)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: LinearProgressIndicator(
                semanticsLabel: 'Updating preferences',
              ),
            ),
          if (needsRead)
            ProfileButton.primary(
              showProcessing: false,
              onPressed: busy
                  ? null
                  : () => checkPreferences(repo, onConfirmed: onConfirmed),
              label: acknowledged
                  ? 'Refresh saved settings'
                  : 'Check current settings',
            ),
          if (needsRead) const SizedBox(height: 16),
        ],
      );
}
