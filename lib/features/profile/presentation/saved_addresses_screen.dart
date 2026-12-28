import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_palette.dart';
import '../data/delivery_address.dart';
import '../data/profile_repository.dart';
import 'address_form_sheet.dart';
import 'profile_widgets.dart';

/// The saved-address hub: lists every delivery address the user has stored,
/// opens the add/edit sheet and removes addresses via the card menu.
class SavedAddressesScreen extends StatelessWidget {
  const SavedAddressesScreen({super.key});

  Future<void> _afterForm(
    BuildContext context,
    AddressFormResult? result,
    Future<void> Function() refresh,
    bool wasEdit,
  ) async {
    if (result == null) return;
    await refresh();
    if (context.mounted) {
      profileMessage(context, wasEdit ? 'Address updated.' : 'Address saved.');
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DeliveryAddress address,
    ProfileRepository repository,
    Future<void> Function() refresh,
  ) async {
    final confirmed = await profileSheet<bool>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProfileCopy(
            'Remove ${address.preview} from your saved addresses?',
            heading: true,
          ),
          const ProfileCopy(
            'This address will no longer be offered for deliveries.',
          ),
          SizedBox(height: context.dsH(16)),
          ProfileButton.primary(
            label: 'Delete address',
            backgroundColor: Theme.of(context).colorScheme.error,
            borderRadius: 24,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await repository.deleteAddress(address.id!);
      await refresh();
      if (context.mounted) profileMessage(context, 'Address deleted.');
    } catch (error) {
      if (context.mounted) profileMessage(context, profileError(error));
    }
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Saved Address',
    load: (repository) async => {'items': await repository.addresses()},
    builder: (context, data, repository, refresh) {
      final items = data['items'] as List<DeliveryAddress>;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hero(),
          SizedBox(height: context.dsH(28)),
          for (final address in items)
            Padding(
              padding: EdgeInsets.only(bottom: context.dsH(16)),
              child: _AddressCard(
                address: address,
                onEdit: () async {
                  final result = await showAddressFormSheet(
                    context,
                    existing: address,
                  );
                  if (!context.mounted) return;
                  await _afterForm(context, result, refresh, true);
                },
                onDelete: () =>
                    _confirmDelete(context, address, repository, refresh),
              ),
            ),
          _AddCard(
            onTap: () async {
              final result = await showAddressFormSheet(context);
              if (!context.mounted) return;
              await _afterForm(context, result, refresh, false);
            },
          ),
        ],
      );
    },
  );
}

class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: context.dsW(112),
        height: context.dsW(112),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Brand.primary.withValues(alpha: .1),
        ),
        child: Center(
          child: Container(
            width: context.dsW(64),
            height: context.dsW(64),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Brand.primary,
            ),
            child: Icon(
              Icons.credit_card_rounded,
              size: context.dsW(30),
              color: Colors.white,
            ),
          ),
        ),
      ),
      SizedBox(height: context.dsH(20)),
      Text(
        'Saved address',
        style: TextStyle(
          fontSize: context.dsSp(26),
          fontWeight: FontWeight.w700,
        ),
      ),
      SizedBox(height: context.dsH(10)),
      Text(
        'BONDE can use these when completing purchase on your behalf.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: context.dsSp(14),
          height: 1.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
  });
  final DeliveryAddress address;
  final FutureOr<void> Function() onEdit, onDelete;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('address:${address.id}'),
    padding: EdgeInsets.all(context.dsW(14)),
    decoration: BoxDecoration(
      color: const Color(0xFF1B1B1D),
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: context.dsW(44),
          height: context.dsW(44),
          decoration: BoxDecoration(
            color: Brand.fieldFill,
            borderRadius: BorderRadius.circular(context.dsR(12)),
          ),
          child: Icon(
            Icons.place_outlined,
            size: context.dsW(22),
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        SizedBox(width: context.dsW(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                address.preview,
                style: TextStyle(
                  fontSize: context.dsSp(14),
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (address.recipientName.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: context.dsH(6)),
                  child: Text(
                    address.recipientName,
                    style: TextStyle(
                      fontSize: context.dsSp(12),
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (address.recipientPhone.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(top: context.dsH(2)),
                  child: Text(
                    address.recipientPhone,
                    style: TextStyle(
                      fontSize: context.dsSp(12),
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          key: ValueKey('menu:${address.id}'),
          tooltip: 'Manage address',
          color: const Color(0xFF1B1B1D),
          icon: Icon(
            Icons.more_horiz,
            size: context.dsW(20),
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.dsR(12)),
          ),
          onSelected: (value) =>
              runProfileAction(context, value == 'edit' ? onEdit : onDelete),
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 18),
                  SizedBox(width: 12),
                  Text('Edit'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 18),
                  SizedBox(width: 12),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AddCard extends StatelessWidget {
  const _AddCard({required this.onTap});
  final FutureOr<void> Function() onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: () => runProfileAction(context, onTap),
      borderRadius: BorderRadius.circular(context.dsR(16)),
      child: Container(
        padding: EdgeInsets.all(context.dsW(14)),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B1D),
          borderRadius: BorderRadius.circular(context.dsR(16)),
          border: Border.all(color: Brand.primary),
        ),
        child: Row(
          children: [
            Container(
              width: context.dsW(44),
              height: context.dsW(44),
              decoration: BoxDecoration(
                color: Brand.fieldFill,
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
              child: Icon(
                Icons.add,
                size: context.dsW(22),
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add new address',
                    style: TextStyle(
                      fontSize: context.dsSp(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: context.dsH(4)),
                  Text(
                    'Enter a different delivery address',
                    style: TextStyle(
                      fontSize: context.dsSp(12),
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: context.dsR(18),
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    ),
  );
}
