import 'package:flutter/material.dart';

import '../services/app_processing.dart';

/// Bridges a local loading flag to the app-wide overlay for its lifetime.
class BondeProcessingScope extends StatefulWidget {
  const BondeProcessingScope({
    super.key,
    required this.isProcessing,
    required this.child,
  });

  final bool isProcessing;
  final Widget child;

  @override
  State<BondeProcessingScope> createState() => _BondeProcessingScopeState();
}

class _BondeProcessingScopeState extends State<BondeProcessingScope> {
  VoidCallback? _finish;
  bool _isCurrent = true;
  late bool _initialLoading;

  void _sync() {
    if (widget.isProcessing && _isCurrent && !_initialLoading) {
      _finish ??= AppProcessing.instance.begin();
    } else {
      _finish?.call();
      _finish = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _initialLoading = widget.isProcessing;
    _sync();
  }

  @override
  void didUpdateWidget(BondeProcessingScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isProcessing) _initialLoading = false;
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    _sync();
  }

  @override
  void dispose() {
    _finish?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
