import 'package:flutter/material.dart';
import 'package:partpulse/theme/app_theme.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BottomNavItem> items;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(items.length, (i) {
            final selected = i == currentIndex;
            final item = items[i];
            return InkWell(
              onTap: () => onTap(i),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.icon,
                      size: 22,
                      color: selected ? AppColors.accent : AppColors.text3,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: selected ? AppColors.accent : AppColors.text3,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class BottomNavItem {
  final IconData icon;
  final String label;

  const BottomNavItem(this.icon, this.label);
}

const List<BottomNavItem> kCustomerNavItems = [
  BottomNavItem(Icons.home_rounded, 'Home'),
  BottomNavItem(Icons.add_circle_rounded, 'New'),
  BottomNavItem(Icons.account_balance_wallet_rounded, 'Wallet'),
  BottomNavItem(Icons.swap_horiz_rounded, 'Switch'),
];

const List<BottomNavItem> kVendorNavItems = [
  BottomNavItem(Icons.dashboard_rounded, 'Home'),
  BottomNavItem(Icons.receipt_long_rounded, 'Bids'),
  BottomNavItem(Icons.account_balance_wallet_rounded, 'Wallet'),
  BottomNavItem(Icons.swap_horiz_rounded, 'Switch'),
];
