import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/di/di.dart';
import '../../../../core/errors/api_failure.dart';
import '../../../../core/services/ui_feedback_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_snackbar.dart';
import '../../../../core/widgets/bonde_virtual_card.dart';
import '../../data/card_credentials.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';
import 'card_png_icon.dart';

/// The same card face and variant colors in the list and detail screen.
/// Owner-only credentials live in this widget's memory, separate from list data.
class AgentCardWidget extends StatefulWidget {
  const AgentCardWidget({
    super.key,
    required this.card,
    required this.variant,
    this.onTap,
    this.credentialsLoader,
  });

  final CardDto card;
  final CardVariant variant;
  final VoidCallback? onTap;
  final Future<CardCredentials> Function(String id)? credentialsLoader;

  @override
  State<AgentCardWidget> createState() => _AgentCardWidgetState();
}

class _AgentCardWidgetState extends State<AgentCardWidget> {
  CardCredentials? _credentials;
  bool _loading = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _loadCredentials();
  }

  @override
  void didUpdateWidget(AgentCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.id != widget.card.id) {
      _credentials = null;
      _loading = false;
      _loadCredentials();
    }
  }

  Future<void> _loadCredentials() async {
    final loader = widget.credentialsLoader;
    if (loader == null || _loading) return;
    _loading = true;
    final generation = ++_generation;
    try {
      final credentials = await loader(widget.card.id);
      if (!mounted || generation != _generation) return;
      setState(() => _credentials = credentials);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      getIt<UiFeedbackService>().showSnackBar(
        error is ApiFailure
            ? error.message
            : 'Could not load card details. Please try again.',
        type: FeedbackType.error,
      );
    } finally {
      if (generation == _generation) _loading = false;
    }
  }

  Future<void> _copy(String value, String message) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (!mounted) return;
      getIt<UiFeedbackService>().showSnackBar(
        message,
        type: FeedbackType.success,
      );
    } catch (_) {
      if (!mounted) return;
      getIt<UiFeedbackService>().showSnackBar(
        'Could not copy card details.',
        type: FeedbackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = switch (widget.variant) {
      CardVariant.selfDestruct => Brand.agentCardSelfDestruct,
      CardVariant.merchantLocked => Brand.agentCardMerchant,
      CardVariant.timeLocked => Brand.agentCardTime,
      CardVariant.categoryLocked => Brand.agentCardCategory,
      CardVariant.budgetLocked => Brand.agentCardBudget,
      CardVariant.standard => Brand.agentCardStandard,
    };
    final credentials = _credentials;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(context.dsR(20)),
        child: BondeVirtualCard(
          key: ValueKey(widget.card.id),
          cardColor: color,
          cardNumber: credentials?.formattedNumber ?? widget.card.maskedNumber,
          cardName: widget.card.cardName,
          expiryDate: widget.card.expiryLabel,
          cvv: credentials?.cvv ?? '—',
          lockType: widget.variant.label,
          lockIcon: CardPngIcon(
            CardAssets.variantIcon(widget.variant),
            color: Colors.white,
            size: 12,
          ),
          detailsLayout: true,
          height: 200,
          onVisibilityToggled: (blurred) {
            if (!blurred && _credentials == null) _loadCredentials();
          },
          onCopyCardNumber: credentials?.canCopyNumber == true
              ? () => _copy(credentials!.cardNumber, 'Card number copied.')
              : null,
          onCopyCvv: credentials?.cvv != null
              ? () => _copy(credentials!.cvv!, 'CVV copied.')
              : null,
        ),
      ),
    );
  }
}
