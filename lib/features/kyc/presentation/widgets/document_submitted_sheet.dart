import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';

/// Confirmation sheet shown after the BVN/NIN details are submitted.
///
/// Presents the prototype's three-step review timeline. `show` resolves to
/// `true` when the user chooses "Back to home" and to `false`/`null` when the
/// sheet is dismissed, so the caller can decide whether to pop the route.
class DocumentSubmittedBottomSheet extends StatelessWidget {
  const DocumentSubmittedBottomSheet({super.key, this.verified = false});
  final bool verified;

  static Future<bool?> show(BuildContext context, {bool verified = false}) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black,
        builder: (_) => SingleChildScrollView(
          child: DocumentSubmittedBottomSheet(verified: verified),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.dsR(24)),
      ),
    ),
    padding: EdgeInsets.all(context.dsW(20)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(false),
            child: Container(
              width: context.dsW(32),
              height: context.dsW(32),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Brand.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(context.dsR(10)),
              ),
              child: Icon(
                Icons.close,
                color: Brand.onSurface,
                size: context.dsW(18),
              ),
            ),
          ),
        ),
        SizedBox(height: context.dsH(16)),
        Container(
          width: BondeMetrics.sheetIconSize(context),
          height: BondeMetrics.sheetIconSize(context),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Brand.primary,
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Brand.primary.withValues(alpha: 0.3),
                blurRadius: 20,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Icon(
            Icons.check,
            color: Colors.white,
            size: BondeMetrics.sheetIconSize(context) * 0.5,
          ),
        ),
        SizedBox(height: context.dsH(20)),
        Text(
          verified ? 'Identity verified' : 'Document submitted',
          style: TextStyle(
            color: Brand.onSurface,
            fontSize: context.dsSp(22),
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(8)),
        Text(
          verified
              ? 'Your BVN has been verified. Your NIN details have been received.'
              : "We're checking your BVN and ID details. This usually takes a few minutes, but may take up to 24 hours",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Brand.onSurfaceVariant,
            fontSize: context.dsSp(14),
            height: 1.35,
          ),
        ),
        SizedBox(height: context.dsH(24)),
        Container(
          padding: EdgeInsets.all(context.dsW(16)),
          decoration: BoxDecoration(
            color: Brand.background,
            borderRadius: BorderRadius.circular(context.dsR(16)),
          ),
          child: Column(
            children: <Widget>[
              const _TimelineStep(
                title: 'ID details received',
                isCompleted: true,
              ),
              _TimelineStep(
                title: verified ? 'BVN verified' : 'BVN details received',
                isCompleted: true,
              ),
              _TimelineStep(
                title: verified
                    ? 'Verification complete'
                    : 'Reviewing your information',
                isCompleted: verified,
                isInProgress: !verified,
                isLast: true,
              ),
            ],
          ),
        ),
        SizedBox(height: context.dsH(24)),
        SizedBox(
          width: double.infinity,
          height: context.dsH(52),
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Brand.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(context.dsR(26)),
              ),
            ),
            child: Text(
              'Back to home',
              style: TextStyle(
                color: Colors.white,
                fontSize: context.dsSp(16),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        SizedBox(height: context.dsH(12)),
      ],
    ),
  );
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    this.isCompleted = false,
    this.isInProgress = false,
    this.isLast = false,
  });

  final String title;
  final bool isCompleted;
  final bool isInProgress;
  final bool isLast;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          width: context.dsW(20),
          child: Column(
            children: <Widget>[
              Container(
                width: context.dsW(14),
                height: context.dsW(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted ? Brand.success : Brand.background,
                  border: Border.all(
                    color: isCompleted ? Brand.success : Brand.primary,
                    width: 2,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted
                        ? Brand.success
                        : Brand.surfaceContainerHigh,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: context.dsH(20)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Flexible(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: Brand.onSurface,
                      fontSize: context.dsSp(13),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (isInProgress)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.dsW(8),
                      vertical: context.dsH(4),
                    ),
                    decoration: BoxDecoration(
                      color: Brand.primaryContainer,
                      borderRadius: BorderRadius.circular(context.dsR(12)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: context.dsW(6),
                          height: context.dsW(6),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Brand.primary,
                          ),
                        ),
                        SizedBox(width: context.dsW(6)),
                        Text(
                          'In progress',
                          style: TextStyle(
                            color: Brand.primary,
                            fontSize: context.dsSp(11),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
