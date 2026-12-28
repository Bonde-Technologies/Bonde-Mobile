import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_dropdown_field.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/ai_action_owner.dart';
import '../data/delivery_address.dart';
import '../data/nigeria_geo.dart';
import '../data/profile_repository.dart';
import 'profile_widgets.dart';

/// Where the sheet was opened from an approved purchase, so an unsaved
/// one-time address can be attached to that item instead of the address book.
typedef AddressCheckoutContext = ({
  String chatId,
  String messageId,
  String itemId,
});

class AddressFormResult {
  const AddressFormResult({this.saved, this.oneTimeApplied = false});

  /// The persisted address, when one was saved to the address book.
  final DeliveryAddress? saved;

  /// True when the address was applied to the purchase only (not saved).
  final bool oneTimeApplied;
}

/// Opens the add/edit address bottom sheet over [context].
Future<AddressFormResult?> showAddressFormSheet(
  BuildContext context, {
  DeliveryAddress? existing,
  AddressCheckoutContext? checkout,
}) => profileSheet<AddressFormResult>(
  context,
  checkout == null
      ? AddressFormSheet(existing: existing)
      : Theme(
          data: Theme.of(context).copyWith(
            inputDecorationTheme: Theme.of(context).inputDecorationTheme
                .copyWith(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Brand.fieldBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Brand.fieldBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Brand.primary),
                  ),
                ),
          ),
          child: AddressFormSheet(existing: existing, checkout: checkout),
        ),
);

class AddressFormSheet extends StatefulWidget {
  const AddressFormSheet({super.key, this.existing, this.checkout});
  final DeliveryAddress? existing;
  final AddressCheckoutContext? checkout;

  @override
  State<AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<AddressFormSheet> {
  late final _name = TextEditingController(
    text: widget.existing?.recipientName ?? '',
  );
  late final _phone = TextEditingController(
    text: widget.existing?.recipientPhone ?? '',
  );
  late final _street = TextEditingController(
    text: widget.existing?.street ?? '',
  );
  late String _country = widget.existing?.country.isNotEmpty == true
      ? widget.existing!.country
      : 'Nigeria';
  late String? _state = _seed(widget.existing?.region);
  late String? _lga = _seed(widget.existing?.lga);
  bool _saveForLater = true;
  Map<String, String> _errors = {};
  bool _busy = false;
  DeliveryAddress? _savedDuringCheckout;
  late final Future<NigeriaGeo> _geo = NigeriaGeo.load();

  static String? _seed(String? value) =>
      (value == null || value.isEmpty) ? null : value;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    super.dispose();
  }

  bool get _isNigeria => _country == 'Nigeria';

  Future<void> _submit() async {
    if (_busy) return;
    final errors = <String, String>{};
    if (_name.text.trim().isEmpty) {
      errors['recipientName'] = 'Enter the recipient’s full name.';
    }
    final phone = _phone.text.trim();
    if (phone.replaceAll(RegExp(r'[\s\-()]'), '').length < 7) {
      errors['recipientPhone'] = 'Enter a valid phone number.';
    }
    if (_street.text.trim().isEmpty) {
      errors['street'] = 'Enter the street address.';
    }
    final state = _state;
    if (state == null) errors['region'] = 'Select the state.';
    final lga = _lga;
    if (_isNigeria && lga == null) errors['lga'] = 'Select the LGA.';
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    setState(() {
      _errors = {};
      _busy = true;
    });
    final address = DeliveryAddress(
      id: widget.existing?.id,
      recipientName: _name.text.trim(),
      recipientPhone: phone,
      street: _street.text.trim(),
      addressLine2: widget.existing?.addressLine2 ?? '',
      // Nigerian city follows the LGA (e.g. Ikorodu); legacy rows keep their city.
      city: lga ?? state!,
      region: state!,
      lga: lga ?? widget.existing?.lga ?? '',
      country: _country,
      postalCode: widget.existing?.postalCode ?? '',
      isDefault: widget.existing?.isDefault ?? false,
    );
    final owner = widget.checkout == null ? null : AiActionOwner(context);
    try {
      if (owner != null && !owner.active) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final checkout = widget.checkout;
      if (checkout != null && !_saveForLater) {
        await ChatsRepository(getIt<ApiClient>()).setItemDeliveryAddress(
          checkout.chatId,
          checkout.messageId,
          checkout.itemId,
          address.toJson(),
        );
        if (mounted && (owner?.active ?? true)) {
          Navigator.pop(context, const AddressFormResult(oneTimeApplied: true));
        }
        return;
      }
      final repository = ProfileRepository(getIt<ApiClient>());
      final prior = _savedDuringCheckout;
      final current = prior == null
          ? address
          : DeliveryAddress.fromJson({...address.toJson(), 'id': prior.id});
      final saved = current.id == null
          ? await repository.createAddress(current)
          : await repository.updateAddress(current);
      if (checkout != null) {
        _savedDuringCheckout = saved;
        if (owner?.active != true) return;
        await ChatsRepository(getIt<ApiClient>()).setItemDeliveryAddress(
          checkout.chatId,
          checkout.messageId,
          checkout.itemId,
          saved.toJson(),
        );
      }
      if (mounted && (owner?.active ?? true)) {
        Navigator.pop(context, AddressFormResult(saved: saved));
      }
    } catch (error) {
      if (mounted && (owner?.active ?? true)) {
        setState(() => _busy = false);
        profileMessage(context, profileError(error));
      }
    } finally {
      owner?.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<NigeriaGeo>(
    future: _geo,
    builder: (context, snapshot) {
      final geo = snapshot.data;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: context.dsH(8),
              bottom: context.dsH(4),
            ),
            child: Text(
              widget.existing?.id == null ? 'Add new address' : 'Edit address',
              style: TextStyle(
                fontSize: context.dsSp(widget.checkout == null ? 26 : 20),
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
          const ProfileCopy(
            'A delivery address is required to complete your purchase',
          ),
          BondeTextField(
            key: const ValueKey('recipientName'),
            controller: _name,
            label: 'Recipient’s Full name',
            hint: 'Abiodun Oseni',
            errorText: _errors['recipientName'],
            enabled: !_busy,
            keyboardType: TextInputType.name,
            prefixIconAsset: 'assets/icons/input/user.png',
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                DeliveryAddress.limits['recipientName']!,
              ),
            ],
          ),
          SizedBox(height: context.dsH(16)),
          BondeTextField(
            key: const ValueKey('recipientPhone'),
            controller: _phone,
            label: 'Recipient’s Phone number',
            hint: '09034688362',
            errorText: _errors['recipientPhone'],
            enabled: !_busy,
            keyboardType: TextInputType.phone,
            prefixIcon: Icons.phone_outlined,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-()]')),
              LengthLimitingTextInputFormatter(
                DeliveryAddress.limits['recipientPhone']!,
              ),
            ],
          ),
          SizedBox(height: context.dsH(16)),
          if (geo == null && snapshot.error == null)
            SizedBox(height: context.dsH(248)),
          if (snapshot.error != null)
            const ProfileCopy(
              'Could not load location options. Close and reopen to retry.',
            ),
          if (geo != null) ...[
            BondeDropdownField<String>(
              key: const ValueKey('country'),
              enabled: !_busy,
              label: 'Country',
              hint: 'Select country',
              value: _country,
              errorText: _errors['country'],
              items: [
                for (final country in {...geo.countries, _country})
                  DropdownMenuItem(value: country, child: Text(country)),
              ],
              onChanged: (value) => setState(() {
                _country = value;
                _state = null;
                _lga = null;
              }),
            ),
            SizedBox(height: context.dsH(16)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: BondeDropdownField<String>(
                    key: ValueKey('region:$_country'),
                    enabled: !_busy,
                    label: 'State',
                    hint: 'Select state',
                    value: _state,
                    errorText: _errors['region'],
                    items: [
                      for (final state in {
                        ...geo.states(_country),
                        ...[_state],
                      })
                        if (state != null)
                          DropdownMenuItem(value: state, child: Text(state)),
                    ],
                    onChanged: (value) => setState(() {
                      _state = value;
                      _lga = null;
                    }),
                  ),
                ),
                SizedBox(width: context.dsW(12)),
                Expanded(
                  child: BondeDropdownField<String>(
                    key: ValueKey('lga:$_country:$_state'),
                    label: 'LGA',
                    hint: _state == null ? 'Select state first' : 'Select LGA',
                    value: _lga,
                    errorText: _errors['lga'],
                    items: [
                      for (final lga in {
                        ...geo.lgas(_country, _state ?? ''),
                        ...[_lga],
                      })
                        if (lga != null)
                          DropdownMenuItem(value: lga, child: Text(lga)),
                    ],
                    onChanged: (value) => setState(() => _lga = value),
                    enabled: _state != null && !_busy,
                  ),
                ),
              ],
            ),
            SizedBox(height: context.dsH(16)),
          ],
          BondeTextField(
            key: const ValueKey('street'),
            controller: _street,
            label: 'Street address',
            hint: '14, Efonalaye Street, Lajo',
            errorText: _errors['street'],
            enabled: !_busy,
            keyboardType: TextInputType.streetAddress,
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                DeliveryAddress.limits['street']!,
              ),
            ],
          ),
          if (widget.checkout != null)
            Padding(
              padding: EdgeInsets.only(top: context.dsH(4)),
              child: InkWell(
                onTap: _busy
                    ? null
                    : () => setState(() => _saveForLater = !_saveForLater),
                borderRadius: BorderRadius.circular(context.dsR(8)),
                child: Row(
                  children: [
                    Checkbox(
                      value: _saveForLater,
                      onChanged: _busy
                          ? null
                          : (value) =>
                                setState(() => _saveForLater = value ?? true),
                    ),
                    Expanded(
                      child: Text(
                        'Save this address for further deliveries',
                        style: TextStyle(fontSize: context.dsSp(14)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SizedBox(height: context.dsH(20)),
          BondeButton.primary(
            label: widget.existing?.id == null
                ? 'Save Address'
                : 'Update Address',
            isLoading: _busy,
            showProcessing: false,
            borderRadius: 24,
            onPressed: _busy ? null : _submit,
          ),
          SizedBox(height: context.dsH(8)),
        ],
      );
    },
  );
}
