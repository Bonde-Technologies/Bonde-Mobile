import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';

/// Swipeable home reminders for the remaining verification steps.
class VerificationBannerCarousel extends StatefulWidget {
  const VerificationBannerCarousel({super.key, required this.banners});

  final List<Widget> banners;

  @override
  State<VerificationBannerCarousel> createState() =>
      _VerificationBannerCarouselState();
}

class _VerificationBannerCarouselState
    extends State<VerificationBannerCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          // Allow three lines of reminder copy plus a full-sized action.
          // Short viewports compact the padding, never the text container.
          height:
              math.max(
                math.max(
                  kMinInteractiveDimension,
                  context.fitTextHeight(18, verticalPadding: 16),
                ),
                (MediaQuery.textScalerOf(context).scale(context.dsSp(12)) * 1.3)
                            .ceilToDouble() *
                        3 +
                    context.dsH(2),
              ) +
              context.dsH(24),
          child: PageView(
            controller: _pageController,
            onPageChanged: (int page) => setState(() => _currentPage = page),
            children: widget.banners,
          ),
        ),
        if (widget.banners.length > 1) ...<Widget>[
          SizedBox(height: context.dsH(10)),
          Semantics(
            label: 'Reminder ${_currentPage + 1} of ${widget.banners.length}',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(widget.banners.length, (
                int index,
              ) {
                final bool selected = index == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: EdgeInsets.symmetric(horizontal: context.dsW(3)),
                  width: context.dsW(selected ? 18 : 6),
                  height: context.dsH(6),
                  decoration: BoxDecoration(
                    color: selected ? Brand.primary : Colors.white24,
                    borderRadius: BorderRadius.circular(context.dsR(99)),
                  ),
                );
              }),
            ),
          ),
        ],
      ],
    );
  }
}
