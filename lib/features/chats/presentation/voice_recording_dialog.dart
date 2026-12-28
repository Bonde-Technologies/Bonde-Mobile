import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'ai_action_owner.dart';
import 'widgets/ai_checkout_widgets.dart';

/// Recording starts only after an explicit tap and stops when the app leaves foreground.
class VoiceRecordingDialog extends StatefulWidget {
  const VoiceRecordingDialog({super.key, this.recorder});
  final AudioRecorder? recorder;
  @override
  State<VoiceRecordingDialog> createState() => _VoiceRecordingDialogState();
}

class _VoiceRecordingDialogState extends State<VoiceRecordingDialog>
    with WidgetsBindingObserver {
  AudioRecorder? _device;
  AudioRecorder get _recorder => _device ??= widget.recorder ?? AudioRecorder();
  AiActionOwner? _owner;
  bool _cancelled = false, _delivered = false;
  Timer? _timer;
  String? _path, _error;
  bool _recording = false, _busy = false;
  int _seconds = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(_cancel());
    }
  }

  Future<void> _start() async {
    if (_busy || _recording || _cancelled) return;
    _owner?.dispose();
    final owner = _owner = AiActionOwner(context);
    if (!owner.active) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final permitted = await _recorder.hasPermission();
      if (!owner.active || _cancelled) return;
      if (!permitted) {
        throw const FormatException(
          'Microphone permission is required to record.',
        );
      }
      final temp = await getTemporaryDirectory();
      if (!owner.active || _cancelled) return;
      _path =
          '${temp.path}/bonde-voice-${DateTime.now().microsecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: _path!,
      );
      if (!owner.active || _cancelled) {
        await _recorder.cancel();
        return;
      }
      setState(() {
        _recording = true;
        _busy = false;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _seconds++);
        if (_seconds >= 60) unawaited(_finish());
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is FormatException
              ? e.message
              : 'Recording could not start. Please try again.';
        });
      }
    } finally {
      if (mounted && !_recording) setState(() => _busy = false);
    }
  }

  Future<void> _finish() async {
    if (_busy || !_recording) return;
    setState(() => _busy = true);
    _timer?.cancel();
    try {
      final path = await _recorder.stop();
      if (mounted &&
          _owner?.active == true &&
          !_cancelled &&
          ModalRoute.of(context)?.isCurrent == true) {
        _delivered = path != null;
        Navigator.pop(context, path);
      } else if (path != null) {
        try {
          await File(path).delete();
        } catch (_) {}
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Recording could not be saved.';
        });
      }
    }
  }

  Future<void> _cancel() async {
    _cancelled = true;
    _timer?.cancel();
    _owner?.retire();
    await _device?.cancel().catchError((_) {});
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _cancelled = true;
    _owner?.dispose();
    unawaited(_device?.dispose().catchError((_) {}));
    if (!_delivered && _path != null) {
      unawaited(File(_path!).delete().then((_) {}).catchError((_) {}));
    }
    // A completed recording is deleted by the uploader after transcription.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_recording && !_busy,
    child: AlertDialog(
      title: const Text('Voice request'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _recording
                  ? 'Recording · ${_seconds}s / 60s'
                  : 'Record up to one minute. You can edit the transcript before sending.',
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : _cancel,
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: aiPrimaryStyle(),
          onPressed: _busy
              ? null
              : _recording
              ? _finish
              : _start,
          child: Text(_recording ? 'Use recording' : 'Start recording'),
        ),
      ],
    ),
  );
}
