import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Profile names are editable suggestions, never proof of legal identity.
/// No birth date, BVN or residential address is inferred from unrelated data.
void prefillIdentityProfile(
  Map<String, TextEditingController> fields,
  Map<String, dynamic> profile,
) {
  void suggest(String key, String value) {
    final field = fields[key];
    if (field != null && field.text.trim().isEmpty && value.isNotEmpty) {
      field.text = value;
    }
  }

  final phone = profile['phone'];
  if (phone is String) suggest('phone', phone.trim());
  final fullName = profile['fullName'];
  if (fullName is String) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      suggest('firstName', parts.first);
      suggest('lastName', parts.skip(1).join(' '));
    }
  }
}

class IdentityDetailsFields extends StatelessWidget {
  const IdentityDetailsFields({
    super.key,
    required this.fields,
    required this.onPickDate,
    this.enabled = true,
    this.keyPrefix = 'kyc',
    this.cardholder = false,
  });
  final Map<String, TextEditingController> fields;
  final VoidCallback onPickDate;
  final bool enabled, cardholder;
  final String keyPrefix;
  static const labels = {
    'firstName': 'Legal first name',
    'lastName': 'Legal last name',
    'dob': 'Date of birth',
    'identityNumber': 'BVN (11 digits)',
    'phone': 'Contact phone (+234...)',
    'line1': 'Residential address',
    'city': 'City',
    'state': 'State',
    'postalCode': 'Postal code',
  };
  static const limits = {
    'firstName': 100,
    'lastName': 100,
    'phone': 16,
    'identityNumber': 11,
    'line1': 200,
    'city': 100,
    'state': 100,
    'postalCode': 20,
  };
  static String? validate(String key, String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return key == 'dob'
          ? 'Choose your date of birth.'
          : 'Please complete this field.';
    }
    if (text.runes.length > (limits[key] ?? 100)) {
      return 'This value is too long.';
    }
    if (key == 'phone' && !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(text)) {
      return 'Use international format, for example +234...';
    }
    if (key == 'identityNumber' && !RegExp(r'^\d{11}$').hasMatch(text)) {
      return 'Your BVN must contain exactly 11 digits. You entered ${text.length}.';
    }
    if (key == 'dob') {
      final date = DateTime.tryParse(text);
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text) ||
          date == null ||
          date.toIso8601String().substring(0, 10) != text ||
          date.year < 1900 ||
          !date.isBefore(DateUtils.dateOnly(DateTime.now()))) {
        return 'Choose a valid date of birth before today.';
      }
    }
    return null;
  }

  static const body = TextStyle(
    fontFamily: 'Geist',
    fontSize: 14,
    height: 20 / 14,
    color: Color(0xFFC8C8C9),
  );
  Widget _field(String name) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(labels[name]!, style: body),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('$keyPrefix-$name'),
          controller: fields[name],
          obscureText: name == 'identityNumber',
          enabled: enabled,
          readOnly: name == 'dob',
          onTap: name == 'dob' ? onPickDate : null,
          style: const TextStyle(
            fontFamily: 'Geist',
            fontSize: 16,
            height: 1.5,
            color: Colors.white,
          ),
          keyboardType: name == 'phone'
              ? TextInputType.phone
              : name == 'identityNumber' || name == 'postalCode'
              ? TextInputType.number
              : TextInputType.text,
          textCapitalization:
              ['firstName', 'lastName', 'line1', 'city', 'state'].contains(name)
              ? TextCapitalization.words
              : TextCapitalization.none,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: limits[name],
          inputFormatters: name == 'identityNumber'
              ? [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                ]
              : null,
          buildCounter:
              (
                _, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) => null,
          decoration: InputDecoration(
            hintText: name == 'dob'
                ? 'Choose your date of birth'
                : labels[name],
            hintStyle: const TextStyle(color: Color(0xFF8E8E93)),
            filled: true,
            fillColor: const Color(0xFF141313),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 15,
            ),
            errorMaxLines: 4,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF343438)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF343438)),
            ),
            suffixIcon: name == 'dob'
                ? IconButton(
                    tooltip: 'Choose date of birth',
                    onPressed: enabled ? onPickDate : null,
                    icon: const Icon(Icons.calendar_month_outlined),
                  )
                : null,
          ),
          validator: (value) => validate(name, value),
        ),
      ],
    ),
  );
  Widget _section(
    String title,
    IconData icon,
    List<String> names, {
    String? note,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF1B1B1D),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF29292D)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFFFF5500), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        if (note != null) ...[
          const SizedBox(height: 8),
          Text(note, style: body),
        ],
        for (final name in names) _field(name),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _section(
        'Legal identity',
        Icons.badge_outlined,
        ['firstName', 'lastName', 'dob', if (cardholder) 'identityNumber'],
        note: cardholder
            ? 'Name suggestions come from your profile. Use the same legal details and BVN as your banking verification.'
            : 'Name suggestions come from your profile. Check they match your BVN before continuing.',
      ),
      _section('Contact details', Icons.phone_outlined, ['phone']),
      _section(
        'Residential address',
        Icons.home_outlined,
        ['line1', 'city', 'state', 'postalCode'],
        note:
            'Enter your own residential address. A delivery address may belong to someone else.',
      ),
    ],
  );
}
