import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';

/// Full-screen loading state used while session/profile hydration is in progress.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) => const BondeScaffold(
      showBack: false,
      background: BondeBlurBackground(),
      body: Center(
        child: CircularProgressIndicator(
          color: Brand.primary,
        ),
      ),
    );
}
