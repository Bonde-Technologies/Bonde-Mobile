import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/delivery_address.dart';
import 'profile_widgets.dart';

class DeliveryAddressScreen extends StatefulWidget {
  const DeliveryAddressScreen({super.key});
  @override
  State<DeliveryAddressScreen> createState() => _DeliveryAddressScreenState();
}

class _DeliveryAddressScreenState extends State<DeliveryAddressScreen> {
  static const labels = {
    'street': 'Street address',
    'addressLine2': 'Apartment, landmark or additional details (optional)',
    'city': 'City',
    'region': 'State / region',
    'country': 'Country',
    'postalCode': 'Postal code (optional)',
  };
  final fields = {for (final key in labels.keys) key: TextEditingController()};
  Map<String, String> errors = {};
  bool initialized = false, busy = false, hasSaved = false;

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProfilePage(
    title: 'Delivery address',
    load: (repository) async {
      final saved = await repository.deliveryAddress();
      if (!mounted) return {'loaded': true};
      if (!initialized) {
        final values = saved?.toJson() ?? {'country': 'Nigeria'};
        for (final entry in fields.entries) {
          entry.value.text = values[entry.key] as String? ?? '';
        }
        initialized = true;
        hasSaved = saved != null;
      }
      return {'loaded': true};
    },
    builder: (context, data, repository, refresh) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ProfileCopy(
          'Save your default address for physical purchases. We’ll use the name and phone number on your profile for deliveries.',
        ),
        const ProfileNotice(
          'Updating this address changes the default for future purchases. Completed purchases are unchanged.',
        ),
        for (final field in fields.entries) ...[
          BondeTextField(
            key: ValueKey(field.key),
            controller: field.value,
            label: labels[field.key],
            errorText: errors[field.key],
            enabled: !busy,
            keyboardType: TextInputType.streetAddress,
            textInputAction: field.key == 'postalCode'
                ? TextInputAction.done
                : TextInputAction.next,
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                DeliveryAddress.limits[field.key]!,
              ),
            ],
          ),
          SizedBox(height: context.dsH(16)),
        ],
        BondeButton.primary(
          label: hasSaved ? 'Update address' : 'Save address',
          isLoading: busy,
          onPressed: busy
              ? null
              : () async {
                  final values = {
                    for (final entry in fields.entries)
                      entry.key: entry.value.text.trim(),
                  };
                  final nextErrors = <String, String>{};
                  for (final key in ['street', 'city', 'region', 'country']) {
                    if (values[key]!.isEmpty) {
                      nextErrors[key] =
                          'Enter your ${labels[key]!.toLowerCase()}.';
                    }
                  }
                  for (final key in values.keys) {
                    if (values[key]!.length > DeliveryAddress.limits[key]!) {
                      nextErrors[key] = 'This value is too long.';
                    }
                  }
                  setState(() => errors = nextErrors);
                  if (errors.isNotEmpty) return;
                  setState(() => busy = true);
                  try {
                    await repository.saveDeliveryAddress(
                      DeliveryAddress.fromJson(values),
                    );
                    if (!context.mounted) return;
                    setState(() => hasSaved = true);
                    profileMessage(context, 'Delivery address saved.');
                    if (Navigator.canPop(context)) Navigator.pop(context, true);
                  } catch (error) {
                    if (context.mounted) {
                      profileMessage(context, profileError(error));
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
        ),
      ],
    ),
  );
}
