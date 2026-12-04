import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/models/countries.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'role_selection_screen.dart';

/// Shown right after Google sign-in (first time) and from Profile > Edit.
/// Name, phone, city and full address are required for BOTH customers and
/// vendors. Email comes from Google and can never be changed.
class ProfileSetupScreen extends StatefulWidget {
  /// true = editing an existing profile (pops back when saved)
  final bool editMode;
  const ProfileSetupScreen({super.key, this.editMode = false});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  String? _city;
  late Country _country;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppState>().profile;
    _name = TextEditingController(text: p?.fullName ?? '');
    _country = countryOf(p?.countryCode);
    _phone = TextEditingController(text: _localPhone(p?.phone));
    _address = TextEditingController(text: p?.address ?? '');
    _city = _country.cities.contains(p?.city) ? p?.city : null;
  }

  String _localPhone(String? e164) =>
      (e164 != null && _country.code == 'PK' && e164.startsWith('+92')) ? '0${e164.substring(3)}' : (e164 ?? '');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().length >= 3 &&
      _phone.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 10 &&
      _city != null &&
      _address.text.trim().length >= 8;

  Future<void> _save() async {
    final state = context.read<AppState>();
    final ok = await runBusy(
      context,
      () => state.saveProfile(
        fullName: _name.text,
        phone: _phone.text,
        city: _city!,
        address: _address.text,
        countryCode: _country.code,
      ),
    );
    if (!ok || !mounted) return;
    if (widget.editMode) {
      Navigator.of(context).pop();
      showInfo(context, 'Profile updated');
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const RoleSelectionScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    // Vendors under review / verified cannot change phone or address (trust rule).
    final locked = state.vendorStore?.contactLocked ?? false;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(widget.editMode ? 'Edit Profile' : 'Complete your profile'),
        automaticallyImplyLeading: widget.editMode,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          if (!widget.editMode)
            Padding(
              padding: EdgeInsets.only(bottom: 20),
              child: Text(
                'We need these details before you can post requests or bids. '
                'Your phone and address are only shared after a bid is accepted.',
                style: TextStyle(fontSize: 13.5, color: AppColors.text3, height: 1.4),
              ),
            ),
          LockedValue(label: 'Google account', value: p?.email ?? '', hint: 'Signed in with Google — cannot be changed'),
          FieldLabel('Country', required: true),
          AppDropdown<Country>(
            value: _country,
            items: kCountries,
            hint: 'Select country',
            labelOf: (c) => '${c.label}  (${c.currency})',
            onChanged: locked
                ? null
                : (c) => setState(() {
                      if (c == null) return;
                      _country = c;
                      if (!c.cities.contains(_city)) _city = null;
                    }),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 14),
            child: Text('Prices and bids are shown in ${_country.currency}.',
                style: TextStyle(fontSize: 11.5, color: AppColors.text3)),
          ),
          const FieldLabel('Full name', required: true),
          AppInput(controller: _name, hint: 'e.g. Ali Khan', onChanged: (_) => setState(() {})),
          const SizedBox(height: 14),
          if (locked)
            LockedValue(
              label: 'Mobile number',
              value: p?.phone ?? '',
              hint: 'Country, phone and address are locked after store verification.',
            )
          else ...[
            const FieldLabel('Mobile number', required: true),
            AppInput(
              controller: _phone,
              hint: _country.phoneHint,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
          ],
          const FieldLabel('City', required: true),
          AppDropdown<String>(
            value: _city,
            items: _country.cities,
            hint: 'Select city',
            labelOf: (c) => c,
            onChanged: locked ? null : (v) => setState(() => _city = v),
          ),
          const SizedBox(height: 14),
          if (locked)
            LockedValue(
              label: 'Full address',
              value: p?.address ?? '',
              hint: 'Locked after store verification. Contact support to change.',
            )
          else ...[
            const FieldLabel('Full address', required: true),
            AppInput(
              controller: _address,
              hint: 'House / shop no., street, area',
              maxLines: 2,
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 28),
          PrimaryButton(
            label: widget.editMode ? 'Save changes' : 'Continue',
            onPressed: _valid ? _save : null,
          ),
        ],
      ),
    );
  }
}
