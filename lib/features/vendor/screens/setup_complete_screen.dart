import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/common.dart';
import 'vendor_dashboard_screen.dart';

/// Shown after "Launch My Shop". The store becomes visible / can bid only
/// once an admin approves the business document.
class SetupCompleteScreen extends StatelessWidget {
  const SetupCompleteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final store = state.vendorStore;
    final live = store?.isLive ?? false;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(children: [
            const Spacer(),
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(color: AppColors.accentGlow, shape: BoxShape.circle),
              child: Icon(live ? Icons.check_rounded : Icons.hourglass_top_rounded, color: AppColors.accent, size: 46),
            ),
            const SizedBox(height: 20),
            Text(live ? 'Your Shop is Live!' : 'Shop submitted for review',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 8),
            Text(
              live
                  ? '${store?.details.businessName ?? ''} can now bid on matching requests.'
                  : 'We are verifying your business document. You can browse matching requests now; '
                      'bidding unlocks as soon as your store is verified (usually within 24 hours).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.text3, height: 1.4),
            ),
            const SizedBox(height: 28),
            Row(children: [
                StatBox(
                    label: 'Categories', value: '${store?.details.categories.length ?? 0}', icon: Icons.category_rounded),
                const SizedBox(width: 10),
                StatBox(
                    label: 'Brands',
                    value: (store?.details.brands.isEmpty ?? true) ? 'All' : '${store!.details.brands.length}',
                    icon: Icons.directions_car_rounded),
                const SizedBox(width: 10),
                StatBox(label: 'Tokens', value: '${state.tokens(UserRole.vendor)}', icon: Icons.diamond_rounded),
              ]),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const VendorDashboardScreen()),
                  (route) => route.isFirst,
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('View Matching Requests'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
