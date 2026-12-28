import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/bonde_back_button.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../home/presentation/home_cubit.dart';
import '../data/avatar_image.dart';
import '../data/profile_repository.dart';
import '../data/profile_request_scope.dart';
import 'profile_media_lease.dart';
import 'profile_widgets.dart';

typedef AvatarPicker = Future<XFile?> Function();

class AvatarEditor extends StatefulWidget {
  const AvatarEditor({
    super.key,
    required this.lease,
    this.picker,
    this.repository,
  });
  final ProfileMediaLease lease;
  final AvatarPicker? picker;
  final ProfileRepository? repository;
  @override
  State<AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<AvatarEditor>
    with WidgetsBindingObserver {
  AvatarImage? _photo;
  AvatarDraft? _draft;
  late final _repo = widget.repository ?? ProfileRepository(getIt<ApiClient>());
  late final _scope = ProfileRequestScope(
    () => _active,
    account: widget.lease.account,
  );
  StreamSubscription<dynamic>? _changes;
  final _routes = <ModalRoute<dynamic>>[];
  final _animations = <Animation<double>>[];
  GoRouter? _router;
  String? _location;
  CancelToken? _cancel;
  Completer<void>? _resume;
  double _zoom = 1, _x = 0, _y = 0;
  bool _retired = false,
      _picking = false,
      _busy = false,
      _saved = false,
      _attempted = false,
      _leaving = false,
      _refreshNeeded = false;
  String? _error;
  String _stage = '';
  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool get _active =>
      mounted &&
      !_retired &&
      !_leaving &&
      widget.lease.active &&
      _foreground &&
      _routes.every((r) => r.isCurrent) &&
      (_router == null || _router!.state.uri.toString() == _location);
  bool get _editable =>
      _active &&
      !_busy &&
      !_picking &&
      !_saved &&
      _draft?.linkUncertain != true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _retired = !widget.lease.active;
    _changes = widget.lease.changes?.listen((_) {
      if (!widget.lease.active) _retire();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routes.isNotEmpty) return;
    void include(ModalRoute<dynamic>? route) {
      if (route != null && !_routes.contains(route)) _routes.add(route);
    }

    include(ModalRoute.of(context));
    NavigatorState? navigator = Navigator.maybeOf(context);
    while (navigator != null) {
      include(ModalRoute.of(navigator.context));
      navigator = navigator.context.findAncestorStateOfType<NavigatorState>();
    }
    _animations.addAll(
      _routes.map((r) => r.secondaryAnimation).whereType<Animation<double>>(),
    );
    for (final animation in _animations) {
      animation.addListener(_observe);
    }
    _router = GoRouter.maybeOf(context);
    _location = _router?.state.uri.toString();
    _router?.routerDelegate.addListener(_observe);
  }

  void _observe() {
    if (_routes.any((r) => !r.isCurrent) ||
        _animations.any((a) => a.value > 0) ||
        (_router != null && _router!.state.uri.toString() != _location)) {
      _retire();
    }
  }

  void _retire() {
    if (!mounted || _retired || _leaving) return;
    _cancel?.cancel('Photo intent retired');
    _resume?.complete();
    _resume = null;
    final old = _photo;
    setState(() {
      _retired = true;
      _photo = null;
      _draft = null;
      _error = null;
    });
    old?.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resume?.complete();
      _resume = null;
    } else if (state == AppLifecycleState.detached ||
        (!_picking &&
            const [
              AppLifecycleState.paused,
              AppLifecycleState.hidden,
            ].contains(state))) {
      _retire();
    }
  }

  Future<bool> _nativeReturn() async {
    if (!mounted || _retired || !widget.lease.active) return false;
    if (!_foreground) {
      final gate = _resume = Completer<void>();
      try {
        await gate.future.timeout(const Duration(seconds: 15));
      } on TimeoutException {
        _retire();
        return false;
      }
    }
    return _active;
  }

  Future<void> _pick() async {
    if (!_editable) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file =
          await (widget.picker?.call() ??
              ImagePicker().pickImage(
                source: ImageSource.gallery,
                maxWidth: 1600,
                maxHeight: 1600,
                imageQuality: 90,
              ));
      if (!mounted || _retired) return;
      if (!widget.lease.active) {
        _retire();
        return;
      }
      if (!await _nativeReturn() || file == null) return;
      final next = await AvatarImage.read(file);
      if (!_active) {
        next.dispose();
        return;
      }
      final old = _photo;
      setState(() {
        _photo = next;
        _draft = null;
        _zoom = 1;
        _x = 0;
        _y = 0;
      });
      old?.dispose();
    } catch (e) {
      if (await _nativeReturn()) {
        final message = e is PlatformException
            ? switch (e.code) {
                'photo_access_denied' =>
                  'Allow photo access in device settings, then choose a photo again.',
                'photo_access_restricted' =>
                  'Photo access is restricted on this device.',
                'already_active' =>
                  'Photo selection is already open. Finish or cancel it, then try again.',
                _ => 'Could not open the photo library. Please try again.',
              }
            : profileError(e);
        setState(() => _error = message);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _changeCrop(void Function() update) {
    if (!_editable) return;
    setState(() {
      update();
      _draft = null;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (!_editable || _photo == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _stage = 'Preparing photo';
    });
    _cancel = CancelToken();
    try {
      await _scope.run(() async {
        if (_draft == null) {
          final file = await _photo!.export(zoom: _zoom, x: _x, y: _y);
          _scope.check();
          final draft = await _repo.prepareAvatar(widget.lease.account!, file);
          _scope.check();
          _draft = draft;
        }
        _scope.check();
        _attempted = true;
        await _repo.saveAvatar(
          _draft!,
          cancelToken: _cancel,
          onStage: (value) {
            if (_active) setState(() => _stage = value);
          },
        );
        _scope.check();
        setState(() => _saved = true);
        await _sync();
      });
    } on ProfileRequestRetired {
      _retire();
    } on AvatarLinkUnconfirmed {
      if (_active) {
        setState(
          () => _error =
              'Could not confirm the photo update. Check Profile before trying again.',
        );
      }
    } catch (e) {
      if (_active) setState(() => _error = profileError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sync() async {
    if (!_active) return;
    try {
      final current = await _scope.run(() => _repo.get('/profile'));
      if (!_active) return;
      final matches = _draft!.matches(current['avatarUrl']);
      if (matches && getIt.isRegistered<HomeCubit>()) {
        await getIt<HomeCubit>().refreshForAccount(widget.lease.account!);
        if (!_active) return;
      }
      setState(() {
        _refreshNeeded = !matches;
        _error = matches
            ? null
            : 'Photo saved. The app still needs to refresh your profile.';
      });
    } catch (_) {
      if (_active) {
        setState(() {
          _refreshNeeded = true;
          _error = 'Photo saved. The app still needs to refresh your profile.';
        });
      }
    }
  }

  Future<void> _check() async {
    if (!_active || _busy || _draft == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _stage = 'Checking photo update';
    });
    try {
      await _scope.run(() async {
        final saved = await _repo.checkAvatar(_draft!);
        _scope.check();
        setState(() => _saved = saved);
        if (saved) {
          await _sync();
        } else {
          setState(
            () => _error =
                'The selected photo is not your current profile photo. You can retry saving it or choose another.',
          );
        }
      });
    } catch (e) {
      if (_active) setState(() => _error = profileError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    _cancel?.cancel('Photo editor closed');
    final route = ModalRoute.of(context);
    if (route?.isCurrent == true && !route!.isFirst) {
      Navigator.of(context).pop(_attempted || _saved);
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.profile);
    }
  }

  @override
  void dispose() {
    _cancel?.cancel('Photo editor disposed');
    _resume?.complete();
    _resume = null;
    _changes?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    for (final animation in _animations) {
      animation.removeListener(_observe);
    }
    _router?.routerDelegate.removeListener(_observe);
    _photo?.dispose();
    super.dispose();
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label),
      Slider(
        key: ValueKey('avatar-$label'),
        value: value,
        min: min,
        max: max,
        semanticFormatterCallback: (v) => label == 'Zoom'
            ? '${v.toStringAsFixed(1)} times'
            : '${((v + 1) * 50).round()} percent',
        onChanged: _editable ? change : null,
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => PopScope<dynamic>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: BondeScaffold(
      title: 'Profile photo',
      leading: Center(child: BondeBackButton(onPressed: _leave)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_retired || !widget.lease.active) ...[
            const ProfileNotice(
              'Your session changed or this photo editor was interrupted. Reopen Profile to choose a photo.',
            ),
            BondeButton.primary(
              showProcessing: false,
              labelFontSize: 16,
              onPressed: _leave,
              label: 'Back to Profile',
            ),
          ] else ...[
            Text(
              _saved
                  ? 'Photo saved'
                  : _photo == null
                  ? 'Choose your profile photo'
                  : 'Preview your profile photo',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Text(
              _saved
                  ? 'Your photo update was confirmed. Return to Profile to see the latest photo.'
                  : 'Choose a PNG, JPEG or WebP photo up to 5 MB. Review the square crop before saving.',
            ),
            const SizedBox(height: 20),
            if (_photo != null)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CustomPaint(
                        key: const ValueKey('avatar-preview'),
                        painter: AvatarCropPainter(
                          _photo!,
                          zoom: _zoom,
                          x: _x,
                          y: _y,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Semantics(liveRegion: true, child: ProfileNotice(_error!)),
            ],
            if (_busy || _picking) ...[
              const SizedBox(height: 16),
              Text(_picking ? 'Choosing photo…' : _stage),
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 20),
            if (!_saved && _draft?.linkUncertain != true) ...[
              BondeButton.primary(
                showProcessing: false,
                labelFontSize: 16,
                onPressed: _editable ? _pick : null,
                label: _photo == null
                    ? 'Choose from photos'
                    : 'Choose another photo',
              ),
              if (_photo != null) ...[
                const SizedBox(height: 20),
                _slider(
                  'Zoom',
                  _zoom,
                  1,
                  3,
                  (v) => _changeCrop(() => _zoom = v),
                ),
                _slider(
                  'Horizontal position',
                  _x,
                  -1,
                  1,
                  (v) => _changeCrop(() => _x = v),
                ),
                _slider(
                  'Vertical position',
                  _y,
                  -1,
                  1,
                  (v) => _changeCrop(() => _y = v),
                ),
                BondeButton.text(
                  showProcessing: false,
                  labelFontSize: 16,
                  onPressed: _editable
                      ? () => _changeCrop(() {
                          _zoom = 1;
                          _x = 0;
                          _y = 0;
                        })
                      : null,
                  label: 'Reset crop',
                ),
                const SizedBox(height: 12),
                BondeButton.primary(
                  showProcessing: false,
                  labelFontSize: 16,
                  onPressed: _editable ? _save : null,
                  label: 'Save photo',
                ),
              ],
            ],
            if (_draft?.linkUncertain == true)
              BondeButton.primary(
                showProcessing: false,
                labelFontSize: 16,
                onPressed: _busy ? null : _check,
                label: 'Check photo update',
              ),
            if (_saved && _refreshNeeded)
              BondeButton.primary(
                showProcessing: false,
                labelFontSize: 16,
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        await _sync();
                        if (mounted) setState(() => _busy = false);
                      },
                label: 'Refresh profile',
              ),
            const SizedBox(height: 12),
            BondeButton.text(
              showProcessing: false,
              labelFontSize: 16,
              onPressed: _leave,
              label: _saved
                  ? 'Back to Profile'
                  : _busy
                  ? 'Cancel and return'
                  : 'Cancel',
            ),
            if (_busy)
              const ProfileCopy(
                'If you leave during saving, check Profile for the latest photo.',
              ),
          ],
        ],
      ),
    ),
  );
}
