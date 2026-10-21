import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/card_access.dart';
import '../data/cards_repository.dart';

/// Plan information only: no payment or successful upgrade is simulated.
class CardPlanScreen extends StatefulWidget {
  const CardPlanScreen({super.key, this.repository});
  final CardsRepository? repository;
  @override
  State<CardPlanScreen> createState() => _CardPlanScreenState();
}

class _CardPlanScreenState extends State<CardPlanScreen> {
  CardCreationAccess? _access;
  Object? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final access = await (widget.repository ?? getIt<CardsRepository>())
          .creationAccess();
      if (mounted) setState(() => _access = access);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Card plan',
    body: BondeRefreshable(
      onRefresh: _load,
      padding: EdgeInsets.all(context.dsW(20)),
      child: _loading
          ? const Column(
              children: [
                SkeletonListRow(),
                SkeletonListRow(),
                SkeletonListRow(),
              ],
            )
          : _error != null
          ? ErrorView(message: 'Could not load your card plan.', onRetry: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'BONDE Premium',
                  style: TextStyle(
                    fontSize: context.dsSp(24),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: context.dsH(16)),
                Text(
                  _access!.subscriptionExpired
                      ? 'Your Premium subscription has expired.'
                      : 'Your current plan: ${_access!.plan == 'PREMIUM' ? 'Premium' : 'Free'}',
                  style: TextStyle(fontSize: context.dsSp(16)),
                ),
                SizedBox(height: context.dsH(16)),
                Text(
                  'Your existing cards remain available. You can manage cards, view their history and fund your wallet.',
                  style: TextStyle(
                    fontSize: context.dsSp(14),
                    color: Brand.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: context.dsH(24)),
                Text(
                  'In-app subscription purchase and renewal are not available yet.',
                  style: TextStyle(fontSize: context.dsSp(14), height: 1.5),
                ),
                SizedBox(height: context.dsH(24)),
                BondeButton.primary(
                  label: 'View existing cards',
                  onPressed: () => context.go(AppRoutes.cards),
                ),
              ],
            ),
    ),
  );
}
