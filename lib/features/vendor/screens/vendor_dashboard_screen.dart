import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/core/keyboard.dart';
import 'package:partpulse/data/models.dart';
import 'package:partpulse/features/shared/screens/notifications_screen.dart';
import 'package:partpulse/features/shared/screens/profile_screen.dart';
import 'package:partpulse/features/shared/screens/role_selection_screen.dart';
import 'package:partpulse/features/shared/screens/wallet_screen.dart';
import 'package:partpulse/features/shared/widgets/app_bottom_nav.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/common.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'active_bids_screen.dart';
import 'submit_quote_screen.dart';

/// Vendor shell: Home (all customer requests) | Bids | Wallet | Switch.
class VendorDashboardScreen extends StatefulWidget {
  const VendorDashboardScreen({super.key});

  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen> {
  int _tab = 0;

  void _onNav(int i) {
    hideKeyboard();
    if (i == 3) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        (route) => route.isFirst,
      );
      return;
    }
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    const titles = ['Customer Requests', 'My Bids', 'Wallet'];
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(titles[_tab], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        actions: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => showBuyTokensSheet(context, UserRole.vendor),
            child: TokenPill(amount: state.vendorTokens),
          ),
          const NotificationBell(role: UserRole.vendor),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ProfileScreen(role: UserRole.vendor))),
            icon: Icon(Icons.account_circle_outlined, color: AppColors.text, size: 26),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(children: [
        if (state.isDemo) const DemoBanner(),
        Expanded(
          child: switch (_tab) {
            1 => const VendorBidsView(),
            2 => const WalletView(role: UserRole.vendor),
            _ => const _FeedView(),
          },
        ),
      ]),
      bottomNavigationBar: AppBottomNav(currentIndex: _tab, onTap: _onNav, items: kVendorNavItems),
    );
  }
}

class _FeedView extends StatelessWidget {
  const _FeedView();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final feed = state.feed;
    final store = state.vendorStore;
    final accepted = state.myBids.where((b) => b.status == BidStatus.accepted).length;

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: () async {
        try {
          await state.refreshAll();
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (store != null && !store.isLive) _StoreStatusBanner(status: store.status),
          Row(children: [
            Expanded(child: _Stat(label: 'Open', value: '${feed.length}', color: AppColors.accent)),
            const SizedBox(width: 10),
            Expanded(
                child: _Stat(
                    label: 'Active bids',
                    value: '${state.myBids.where((b) => b.status == BidStatus.pending).length}',
                    color: AppColors.blue)),
            const SizedBox(width: 10),
            Expanded(child: _Stat(label: 'Matches', value: '$accepted', color: AppColors.green)),
          ]),
          const SizedBox(height: 10),
          Text('Each bid costs ${state.rules.vendorBidCost} tokens · bids stay open for 3 days',
              style: TextStyle(fontSize: 12, color: AppColors.text3)),
          const SizedBox(height: 16),
          if (feed.isEmpty)
            Container(
              padding: const EdgeInsets.all(36),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(children: [
                Icon(Icons.inbox_rounded, size: 44, color: AppColors.text3),
                SizedBox(height: 10),
                Text('No open requests', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
                SizedBox(height: 4),
                Text('New customer requests will appear here.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.text3)),
              ]),
            )
          else
            ...feed.map((r) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _FeedCard(item: r))),
        ],
      ),
    );
  }
}

class _StoreStatusBanner extends StatelessWidget {
  final VendorStatus status;
  const _StoreStatusBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final rejected = status == VendorStatus.rejected;
    final text = switch (status) {
      VendorStatus.pendingReview => 'Your business document is under review. You can bid once your store is verified.',
      VendorStatus.rejected => 'Your document was rejected. Open Profile to upload a valid document.',
      VendorStatus.suspended => 'Your store is suspended. Please contact support.',
      _ => 'Upload your business registration document to go live.',
    };
    return InkWell(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ProfileScreen(role: UserRole.vendor))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: rejected ? AppColors.redBg : AppColors.yellowBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Icon(rejected ? Icons.error_outline_rounded : Icons.hourglass_top_rounded,
              color: rejected ? AppColors.red : AppColors.accentDim),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, color: AppColors.text, height: 1.35))),
          Icon(Icons.chevron_right_rounded, color: AppColors.text3),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.text3)),
        ]),
      );
}

/// Request card for vendors. Shows the part + vehicle + area only —
/// never the customer's name, phone or address.
class _FeedCard extends StatelessWidget {
  final FeedItem item;
  const _FeedCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final r = item;
    final bidSent = r.myBidId != null;
    return AppCard(
      borderLeftColor: r.urgency.color,
      onTap: bidSent
          ? null
          : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SubmitQuoteScreen(item: r))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(r.partName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
          ),
          UrgencyBadge(urgency: r.urgency),
        ]),
        const SizedBox(height: 4),
        Text('${r.vehicle} · ${r.category} · ${r.condition.label}',
            style: TextStyle(fontSize: 12.5, color: AppColors.text3)),
        if (r.mismatch != null) _Note(text: r.mismatch!, color: AppColors.accentDim, bg: AppColors.yellowBg),
        if (r.ownDemoRequest)
          _Note(text: 'Your own request (demo only — live app hides it)', color: AppColors.blue, bg: AppColors.bg),
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.location_on_outlined, size: 14, color: AppColors.text3),
          const SizedBox(width: 3),
          Text(r.area, style: TextStyle(fontSize: 12, color: AppColors.text3)),
          const SizedBox(width: 12),
          Icon(Icons.groups_2_outlined, size: 14, color: AppColors.text3),
          const SizedBox(width: 3),
          Text('${r.bidCount} bids', style: TextStyle(fontSize: 12, color: AppColors.text3)),
          const Spacer(),
          if (bidSent)
            StatusBadge(label: 'Bid sent', color: AppColors.green, bg: AppColors.greenBg, icon: Icons.check_rounded)
          else
            Text(timeLeft(r.expiresAt), style: TextStyle(fontSize: 12, color: AppColors.text3)),
        ]),
      ]),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  final Color color, bg;
  const _Note({required this.text, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(Icons.info_outline_rounded, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ),
        ]),
      );
}
