import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/data/models.dart';
import 'package:partpulse/features/customer/screens/match_contact_screen.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/common.dart';
import 'package:partpulse/widgets/ui_helpers.dart';

/// Vendor "Bids" tab. Pending bids show a 3-day countdown and disappear
/// when they expire. Accepted bids stay and open the customer contact.
class VendorBidsView extends StatelessWidget {
  const VendorBidsView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bids = state.myBids;
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: () async {
        try {
          await state.refreshAll();
        } catch (e) {
          if (context.mounted) showError(context, e);
        }
      },
      child: bids.isEmpty
          ? ListView(children: [
              SizedBox(height: 120),
              Icon(Icons.receipt_long_rounded, size: 44, color: AppColors.text3),
              SizedBox(height: 10),
              Center(child: Text('No active bids', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text))),
              SizedBox(height: 4),
              Center(
                child: Text('Bids you send appear here for 3 days.',
                    style: TextStyle(fontSize: 13, color: AppColors.text3)),
              ),
            ])
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: bids.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _BidRow(bid: bids[i]),
            ),
    );
  }
}

class _BidRow extends StatelessWidget {
  final MyBid bid;
  const _BidRow({required this.bid});

  @override
  Widget build(BuildContext context) {
    final accepted = bid.status == BidStatus.accepted && bid.matchId != null;
    return AppCard(
      onTap: accepted
          ? () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => MatchContactScreen(matchId: bid.matchId!)))
          : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(bid.partName,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text)),
          ),
          accepted
              ? StatusBadge(
                  label: 'Accepted', color: AppColors.green, bg: AppColors.greenBg, icon: Icons.check_circle_rounded)
              : StatusBadge(
                  label: 'Pending', color: AppColors.accentDim, bg: AppColors.yellowBg, icon: Icons.hourglass_top_rounded),
        ]),
        const SizedBox(height: 4),
        Text(bid.vehicle, style: TextStyle(fontSize: 12.5, color: AppColors.text3)),
        const SizedBox(height: 8),
        Row(children: [
          Text(formatPrice(bid.price, bid.currency),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
          const Spacer(),
          if (accepted)
            Row(children: [
              Icon(Icons.chat_rounded, size: 16, color: AppColors.whatsapp),
              SizedBox(width: 4),
              Text('Contact customer', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.green)),
            ])
          else
            Text('Hides in ${timeLeft(bid.expiresAt).replaceAll(' left', '')}',
                style: TextStyle(fontSize: 12, color: AppColors.text3)),
        ]),
      ]),
    );
  }
}
