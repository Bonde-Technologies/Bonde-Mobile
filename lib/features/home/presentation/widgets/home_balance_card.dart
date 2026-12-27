import 'package:flutter/material.dart';

import '../../../../core/services/profile_preferences.dart';
import '../../../../core/widgets/bonde_amount.dart';
import '../../../../core/widgets/grain_painter.dart';

/// Home's balance presentation. Status is supplied from the wallet response;
/// unavailable deltas and activity status are never inferred from the amount.
class HomeBalanceCard extends StatefulWidget {
  const HomeBalanceCard({
    super.key,
    required this.balance,
    this.active = false,
  });
  final String balance;
  final bool active;
  @override
  State<HomeBalanceCard> createState() => _HomeBalanceCardState();
}

class _HomeBalanceCardState extends State<HomeBalanceCard> {
  late bool _hidden;
  late bool _preference;
  @override
  void initState() {
    super.initState();
    _hidden = _preference =
        ProfilePreferences.instance.value['hideBalances'] == true;
    ProfilePreferences.instance.addListener(_changed);
  }

  void _changed() {
    final next = ProfilePreferences.instance.value['hideBalances'] == true;
    if (next != _preference && mounted) {
      setState(() {
        _preference = next;
        _hidden = next;
      });
    }
  }

  @override
  void dispose() {
    ProfilePreferences.instance.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final separateToggle =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        key: const ValueKey('home-balance-surface'),
        constraints: BoxConstraints(minHeight: widget.active ? 144 : 116),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFFFF5500), Color(0xFFC53B00)],
          ),
        ),
        child: CustomPaint(
          isComplex: true,
          painter: const GrainPainter(opacity: .07, density: .85, pixelSize: 1),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (separateToggle)
                  Row(
                    children: [
                      Expanded(child: _label),
                      _toggle(),
                    ],
                  )
                else
                  _label,
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        label: _hidden ? 'Balance hidden' : null,
                        excludeSemantics: _hidden,
                        // Use an opaque mask rather than retaining the amount behind
                        // a cosmetic blur. Neither text extraction nor semantics leak it.
                        child: BondeAmount(
                          _hidden ? '••••••' : widget.balance,
                          key: const ValueKey('home-balance-amount'),
                          style: const TextStyle(
                            fontFamily: 'Geist',
                            fontFamilyFallback: ['Inter'],
                            fontSize: 34,
                            height: 40 / 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    if (!separateToggle) const SizedBox(width: 8),
                    if (!separateToggle) _toggle(),
                  ],
                ),
                if (widget.active) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    label: 'Wallet status: active',
                    excludeSemantics: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'ACTIVE',
                        style: TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 10,
                          height: 12 / 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget get _label => const Text(
    'Total Balance',
    style: TextStyle(
      fontFamily: 'Geist',
      fontSize: 14,
      height: 20 / 14,
      color: Colors.white,
    ),
  );

  Widget _toggle() => IconButton(
    key: const ValueKey('home-balance-toggle'),
    tooltip: _hidden ? 'Show balance' : 'Hide balance',
    onPressed: () => setState(() => _hidden = !_hidden),
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    style: IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    padding: EdgeInsets.zero,
    icon: const Icon(
      Icons.visibility_off_outlined,
      color: Colors.white,
      size: 24,
    ),
  );
}
