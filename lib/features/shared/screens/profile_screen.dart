import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/features/vendor/screens/vendor_setup_flow.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/theme/theme_controller.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'profile_setup_screen.dart';

/// Profile page for both roles (opened from the person icon, top-right).
/// Vendors also see their store, verification status and documents.
class ProfileScreen extends StatelessWidget {
  final UserRole role;
  const ProfileScreen({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profile;
    final store = state.vendorStore;
    final isVendor = role == UserRole.vendor;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text(isVendor ? 'Vendor Profile' : 'My Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Row(children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.accentTint,
              child: Text(
                (p?.fullName?.isNotEmpty ?? false) ? p!.fullName!.substring(0, 1).toUpperCase() : '?',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.accent),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p?.fullName ?? '', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.text)),
                Text(isVendor ? 'Vendor account' : 'Customer account', style: TextStyle(color: AppColors.text3)),
              ]),
            ),
          ]),
          const SizedBox(height: 22),
          _Section(title: 'Account', children: [
            _Row(Icons.mail_outline_rounded, 'Email', p?.email ?? '', locked: true),
            _Row(Icons.public_rounded, 'Country', '${state.country.label} · ${state.country.currency}',
                locked: store?.contactLocked ?? false),
            _Row(Icons.phone_outlined, 'Phone', p?.phone ?? '', locked: store?.contactLocked ?? false),
            _Row(Icons.location_city_rounded, 'City', p?.city ?? ''),
            _Row(Icons.home_outlined, 'Address', p?.address ?? '', locked: store?.contactLocked ?? false),
          ]),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ProfileSetupScreen(editMode: true))),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Edit profile'),
          ),
          const SizedBox(height: 26),
          const _AppearancePicker(),
          if (isVendor && store != null) ...[
            const SizedBox(height: 26),
            _Section(
              title: 'Store',
              trailing: _StatusChip(status: store.status, live: store.isLive),
              children: [
                _Row(Icons.storefront_rounded, 'Business', store.details.businessName, locked: store.contactLocked),
                _Row(Icons.category_rounded, 'Type', store.details.businessType),
                _Row(Icons.chat_rounded, 'WhatsApp', store.details.whatsapp, locked: store.contactLocked),
                _Row(Icons.place_outlined, 'Shop address',
                    '${store.details.shopAddress}, ${store.details.market.isEmpty ? '' : '${store.details.market}, '}${store.details.city}',
                    locked: store.contactLocked),
                _Row(Icons.local_shipping_outlined, 'Delivery',
                    '${store.details.deliveryRadius.label} · ${store.details.deliveryTime}'),
                _Row(Icons.build_circle_outlined, 'Categories', store.details.categories.join(', ')),
                _Row(Icons.directions_car_rounded, 'Brands',
                    store.details.brands.isEmpty ? 'All brands' : store.details.brands.join(', ')),
                if (store.ratingCount > 0)
                  _Row(Icons.star_rounded, 'Rating', '${store.rating.toStringAsFixed(1)} (${store.ratingCount} reviews)'),
              ],
            ),
            const SizedBox(height: 10),
            if (store.contactLocked)
              Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'For customer trust, business name, WhatsApp, phone and addresses are locked after verification. '
                  'Contact support to change them.',
                  style: TextStyle(fontSize: 12, color: AppColors.text3, height: 1.35),
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const VendorSetupFlow(editMode: true))),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Edit store details'),
            ),
            const SizedBox(height: 22),
            _Section(
              title: 'Business documents',
              children: state.vendorDocs.isEmpty
                  ? <Widget>[Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('No document uploaded', style: TextStyle(color: AppColors.text3)))]
                  : state.vendorDocs
                      .map<Widget>((d) => _Row(
                            d.status == 'approved'
                                ? Icons.verified_rounded
                                : d.status == 'rejected'
                                    ? Icons.cancel_outlined
                                    : Icons.hourglass_top_rounded,
                            d.type.label,
                            '${d.fileName} — ${d.status}${d.rejectionReason != null ? ' (${d.rejectionReason})' : ''}',
                          ))
                      .toList(),
            ),
            if (state.isDemo && store.status == VendorStatus.pendingReview) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => runBusy(context, () => state.demoApproveStore()),
                icon: const Icon(Icons.admin_panel_settings_outlined),
                label: const Text('Demo: approve my document (admin)'),
              ),
            ],
          ],
          const SizedBox(height: 26),
          TextButton.icon(
            onPressed: () async {
              await state.signOut();
              if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            },
            icon: Icon(Icons.logout_rounded, color: AppColors.red),
            label: Text('Sign out', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  const _Section({required this.title, required this.children, this.trailing});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
            ),
            if (trailing != null) trailing!,
          ]),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(children: children),
          ),
        ],
      );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool locked;
  const _Row(this.icon, this.label, this.value, {this.locked = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: AppColors.text3),
          const SizedBox(width: 12),
          SizedBox(width: 92, child: Text(label, style: TextStyle(color: AppColors.text3, fontSize: 13))),
          Expanded(
            child: Text(value.isEmpty ? '—' : value,
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 13.5)),
          ),
          if (locked) Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.text3),
        ]),
      );
}

class _StatusChip extends StatelessWidget {
  final VendorStatus status;
  final bool live;
  const _StatusChip({required this.status, required this.live});

  @override
  Widget build(BuildContext context) {
    final ok = status == VendorStatus.approved;
    final bad = status == VendorStatus.rejected || status == VendorStatus.suspended;
    final color = ok ? AppColors.green : bad ? AppColors.red : AppColors.yellow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(ok ? Icons.verified_rounded : Icons.info_outline_rounded, size: 14, color: color),
        const SizedBox(width: 4),
        Text(live ? 'Verified · Live' : status.label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }
}

/// Profile > Appearance: System (follow phone) / Light / Dark. Saved on device.
class _AppearancePicker extends StatelessWidget {
  const _AppearancePicker();

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Appearance', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.phone_android_rounded), label: Text('System')),
            ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_rounded), label: Text('Light')),
            ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_rounded), label: Text('Dark')),
          ],
          selected: {theme.mode},
          onSelectionChanged: (s) => theme.setMode(s.first),
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected) ? Colors.white : AppColors.text),
            backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected) ? AppColors.accent : AppColors.surface),
            side: WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('System follows your phone\'s dark mode setting.',
            style: TextStyle(fontSize: 11.5, color: AppColors.text3)),
      ),
    ]);
  }
}
