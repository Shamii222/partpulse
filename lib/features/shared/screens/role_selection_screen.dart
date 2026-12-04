import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/core/utils/animations.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/features/customer/screens/customer_dashboard_screen.dart';
import 'package:partpulse/features/vendor/screens/vendor_setup_flow.dart';
import 'package:partpulse/features/vendor/screens/vendor_dashboard_screen.dart';
import 'package:partpulse/widgets/ui_helpers.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ============================================================
              // HEADER
              // ============================================================
              const SizedBox(height: 8),

              // Back Button
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.text,
                    size: 22,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              Text(
                'How will you use\nPartPulse?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Select your role to get started.',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.text3,
                ),
              ),

              const SizedBox(height: 40),

              // ============================================================
              // ROLE CARDS - Now Clickable
              // ============================================================
              _RoleCard(
                icon: Icons.person_outline_rounded,
                title: 'Customer',
                subtitle: 'I need auto parts — post a request and let vendors bid.',
                onTap: () => _pickCustomer(context),
              ),

              const SizedBox(height: 16),

              _RoleCard(
                icon: Icons.storefront_rounded,
                title: 'Vendor',
                subtitle: 'I sell parts — get matched to requests and submit quotes.',
                onTap: () => _pickVendor(context),
              ),

              const Spacer(),

              // ============================================================
              // FOOTER
              // ============================================================
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      context.watch<AppState>().profile?.email ?? '',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: AppColors.text3),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await context.read<AppState>().signOut();
                      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                    },
                    child: Text(
                      'Sign out',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.accent),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCustomer(BuildContext context) async {
    final state = context.read<AppState>();
    final ok = await runBusy(context, () => state.enterRole(UserRole.customer));
    if (!ok || !context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CustomerDashboardScreen()),
      (route) => route.isFirst,
    );
  }

  Future<void> _pickVendor(BuildContext context) async {
    final state = context.read<AppState>();
    final ok = await runBusy(context, () => state.enterRole(UserRole.vendor));
    if (!ok || !context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => state.vendorStore == null ? const VendorSetupFlow() : const VendorDashboardScreen(),
      ),
      (route) => route.isFirst,
    );
  }
}

// ============================================================
// ROLE CARD COMPONENT - Fixed Clickability, Black Icons, No Box
// ============================================================
class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      splashColor: AppColors.accent.withOpacity(0.1),
      highlightColor: AppColors.accent.withOpacity(0.05),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.border,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Icon - no box, just the icon directly
            Icon(
              icon,
              color: AppColors.text,
              size: 30,
            ),

            const SizedBox(width: 16),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.text3,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            // Chevron
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.text,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}


