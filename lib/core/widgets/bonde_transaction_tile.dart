import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';
import 'bonde_status_chip.dart';

/// Presentation state of a transaction row, used to label and tint the
/// optional status badge.
///
/// Callers map their domain status onto this enum — the backend exposes both
/// `TransactionStatus` (PENDING / SUCCESS / FAIL) and `ApprovalStatus`
/// (PENDING / APPROVED / DECLINED); an approved transaction presents as
/// [BondeTransactionStatus.successful].
enum BondeTransactionStatus { pending, successful, failed, declined }

/// Single transaction row for the transactions list, the wallet activity feed
/// and the home activity feed.
///
/// - leading: a merchant [leadingAsset] image (wins when set) or a
///   [leadingIcon], inside a rounded [Brand.surfaceContainerHigh] badge
/// - title and [subtitle] (timestamp / description), both single-line with
///   ellipsis
/// - trailing: the preformatted [amount], coloured [Brand.success] when
///   [isPositive] and [Brand.onSurface] otherwise, above an optional status
///   badge; [showChevron] adds a right arrow and [showDivider] a hairline
///   indented to the text column
///
/// [amount] is expected to be formatted by the caller (e.g.
/// `MoneyFormatter.format('2500.00')`) so this stays presentation-only.
class BondeTransactionTile extends StatelessWidget {
  const BondeTransactionTile({
    super.key,
    required this.title,
    required this.amount,
    this.subtitle,
    this.leadingIcon,
    this.leadingAsset,
    this.leadingAssetSize,
    this.isPositive = false,
    this.status,
    this.showChevron = false,
    this.showDivider = false,
    this.onTap,
    this.radius = 16,
    this.leadingSize = 48,
    this.verticalPadding = 14,
    this.borderColor,
    this.backgroundColor,
    this.statusBorder = false,
    this.statusColor,
    this.titleFontSize = 10,
    this.subtitleFontSize = 8,
    this.amountFontSize = 10,
    this.statusFontSize = 8,
  });

  /// Primary line, usually the merchant or counterparty name.
  final String title;

  /// Preformatted money string, e.g. `₦2,500.00`.
  final String amount;

  /// Secondary line, usually a timestamp or short description.
  final String? subtitle;

  final IconData? leadingIcon;

  /// Asset path of a leading image (merchant logo). Takes precedence over
  /// [leadingIcon] and must be declared in `pubspec.yaml` assets.
  final String? leadingAsset;

  /// Optional artwork size within the leading badge, in design pixels.
  final double? leadingAssetSize;

  /// Tints [amount] with [Brand.success] when true.
  final bool isPositive;

  /// When set, renders a status badge above the amount.
  final BondeTransactionStatus? status;

  final bool showChevron;
  final bool showDivider;
  final VoidCallback? onTap;

  /// Corner radius of the row.
  final double radius;

  final double leadingSize, verticalPadding;
  final Color? borderColor, backgroundColor, statusColor;
  final bool statusBorder;

  /// Authored font sizes, with responsive and system text scaling preserved.
  final double titleFontSize, subtitleFontSize, amountFontSize, statusFontSize;

  static const double _horizontalPadding = 16;
  static const double _leadingRadius = 12;
  static const double _leadingGap = 14;
  static const double _trailingGap = 12;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(context.dsR(radius));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: context.dsW(_horizontalPadding),
                vertical: context.dsH(verticalPadding),
              ),
              decoration: BoxDecoration(
                color: backgroundColor ?? Brand.surfaceContainer,
                borderRadius: borderRadius,
                border: borderColor == null
                    ? null
                    : Border.all(color: borderColor!),
              ),
              child: Row(
                children: <Widget>[
                  if (_hasLeading) ...<Widget>[
                    _Leading(
                      size: context.dsR(leadingSize),
                      radius: context.dsR(_leadingRadius),
                      icon: leadingIcon,
                      asset: leadingAsset,
                      assetSize: leadingAssetSize == null
                          ? null
                          : context.dsR(leadingAssetSize!),
                    ),
                    SizedBox(width: context.dsW(_leadingGap)),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: context.dsSp(titleFontSize),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (subtitle != null) ...<Widget>[
                          SizedBox(height: context.dsH(4)),
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: context.dsSp(subtitleFontSize),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: context.dsW(_trailingGap)),
                  _Trailing(
                    amount: amount,
                    amountFontSize: amountFontSize,
                    statusFontSize: statusFontSize,
                    statusBorder: statusBorder,
                    statusColor: statusColor,
                    isPositive: isPositive,
                    status: status,
                    showChevron: showChevron,
                  ),
                ],
              ),
            ),
            if (showDivider)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: context.dsW(
                    _horizontalPadding +
                        (_hasLeading ? leadingSize + _leadingGap : 0),
                  ),
                ),
                child: const Divider(height: 1, thickness: 0.5),
              ),
          ],
        ),
      ),
    );
  }

  bool get _hasLeading => leadingAsset != null || leadingIcon != null;
}

/// Rounded leading badge holding either an asset image or an icon.
class _Leading extends StatelessWidget {
  const _Leading({
    required this.size,
    required this.radius,
    this.icon,
    this.asset,
    this.assetSize,
  });

  final double size;
  final double radius;
  final IconData? icon;
  final String? asset;
  final double? assetSize;

  @override
  Widget build(BuildContext context) {
    final child = asset != null
        ? Center(
            child: Image.asset(
              asset!,
              width: assetSize ?? size,
              height: assetSize ?? size,
              fit: assetSize == null ? BoxFit.cover : BoxFit.contain,
            ),
          )
        : Icon(
            icon,
            color: Theme.of(context).colorScheme.onSurface,
            size: size * 0.5,
          );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Amount plus optional status badge and chevron.
class _Trailing extends StatelessWidget {
  const _Trailing({
    required this.amount,
    required this.isPositive,
    required this.showChevron,
    required this.amountFontSize,
    required this.statusFontSize,
    required this.statusBorder,
    required this.statusColor,
    this.status,
  });

  final String amount;
  final double amountFontSize, statusFontSize;
  final bool statusBorder;
  final Color? statusColor;
  final bool isPositive;
  final BondeTransactionStatus? status;
  final bool showChevron;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: context.dsW(160)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                amount,
                maxLines: 1,
                style: TextStyle(
                  color: isPositive ? Brand.success : Brand.onSurface,
                  fontSize: context.dsSp(amountFontSize),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          if (status != null) ...<Widget>[
            SizedBox(height: context.dsH(6)),
            _StatusBadge(
              status: status!,
              fontSize: statusFontSize,
              bordered: statusBorder,
              colorOverride: statusColor,
            ),
          ],
        ],
      ),
      if (showChevron) ...<Widget>[
        SizedBox(width: context.dsW(6)),
        Icon(
          Icons.chevron_right_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: context.dsW(18),
        ),
      ],
    ],
  );
}

/// Small tinted pill describing the transaction state.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.status,
    required this.fontSize,
    required this.bordered,
    required this.colorOverride,
  });

  final BondeTransactionStatus status;
  final double fontSize;
  final bool bordered;
  final Color? colorOverride;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      BondeTransactionStatus.pending => ('Pending', Brand.warning),
      BondeTransactionStatus.successful => ('Successful', Brand.success),
      BondeTransactionStatus.failed => ('Failed', Brand.error),
      BondeTransactionStatus.declined => ('Declined', Brand.error),
    };

    return BondeStatusChip(
      label: label,
      color: colorOverride ?? color,
      compact: true,
      fontSize: fontSize,
      showBorder: bordered,
      fontWeight: FontWeight.w600,
    );
  }
}
