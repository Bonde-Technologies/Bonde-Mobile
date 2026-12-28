import 'package:flutter/material.dart';

/// One reminder uses its natural height. Multiple reminders preserve phone-first
/// ordering and swipe navigation without constraining enlarged text to a fixed box.
class VerificationBannerCarousel extends StatefulWidget {
  const VerificationBannerCarousel({super.key, required this.banners});
  final List<Widget> banners;
  @override
  State<VerificationBannerCarousel> createState() =>
      _VerificationBannerCarouselState();
}

class _VerificationBannerCarouselState
    extends State<VerificationBannerCarousel> {
  int _page = 0;
  void _select(int page) =>
      setState(() => _page = page.clamp(0, widget.banners.length - 1));
  @override
  void didUpdateWidget(covariant VerificationBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page >= widget.banners.length) _page = 0;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onHorizontalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) < -100) _select(_page + 1);
            if ((details.primaryVelocity ?? 0) > 100) _select(_page - 1);
          },
          child: widget.banners[_page],
        ),
        if (widget.banners.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous verification reminder',
                onPressed: _page > 0 ? () => _select(_page - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Flexible(
                child: Text(
                  'Reminder ${_page + 1} of ${widget.banners.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Geist', fontSize: 12),
                ),
              ),
              IconButton(
                tooltip: 'Next verification reminder',
                onPressed: _page < widget.banners.length - 1
                    ? () => _select(_page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}
