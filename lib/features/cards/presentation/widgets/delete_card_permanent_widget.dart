import 'package:flutter/material.dart';

import '../../../../core/utils/responsive.dart';

class DeleteCardPermanentWidget extends StatelessWidget {
  const DeleteCardPermanentWidget({
    super.key,
    this.onDeletePressed,
    this.isLoading = false,
  });

  final VoidCallback? onDeletePressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: const Color(0xFF2B1C1A),
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: const Color(0xFF4A2A24), width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Deleting this card is permanent. This cannot be undone and any future payments will automatically fail.',
          style: TextStyle(
            color: Colors.redAccent,
            fontSize: context.dsSp(13),
            height: 1.35,
            fontWeight: FontWeight.w400,
          ),
        ),
        SizedBox(height: context.dsH(16)),
        FilledButton(
          onPressed: isLoading ? null : onDeletePressed,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC62828),
            foregroundColor: Colors.white,
            minimumSize: Size(double.infinity, context.dsH(48)),
            shape: const StadiumBorder(),
          ),
          child: isLoading
              ? SizedBox.square(
                  dimension: context.dsW(18),
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  'Delete Card Permanently',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: context.dsSp(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ],
    ),
  );
}
