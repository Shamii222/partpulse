import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/data/models.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/common.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'package:partpulse/features/shared/screens/wallet_screen.dart';
import 'match_contact_screen.dart';

/// Bids for one request. Vendors are shown as "Vendor A / B / C" with no
/// name, phone or address. Identity + contact unlock only after accepting.
/// Bids older than 3 days disappear automatically.
class ViewBidsScreen extends StatefulWidget {
  final RequestSummary request;
  const ViewBidsScreen({super.key, required this.request});

  @override
  State<ViewBidsScreen> createState() => _ViewBidsScreenState();
}

class _ViewBidsScreenState extends State<ViewBidsScreen> {
  List<BidView>? _bids;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final b = await context.read<AppState>().bidsFor(widget.request.id);
      if (mounted) setState(() => _bids = b);
    } catch (e) {
      if (mounted) {
        setState(() => _bids = const []);
        showError(context, e);
      }
    }
  }

  Future<void> _accept(BidView bid) async {
    final state = context.read<AppState>();
    final cost = state.rules.customerAcceptCost;
    if (state.customerTokens < cost) {
      final buy = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Not enough tokens'),
          content: Text('Accepting a quote costs $cost tokens. You have ${state.customerTokens}.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buy tokens')),
          ],
        ),
      );
      if (buy == true && mounted) await showBuyTokensSheet(context, UserRole.customer);
      return;
    }

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AcceptSheet(bid: bid, cost: cost),
    );
    if (confirmed != true || !mounted) return;

    String? matchId;
    final ok = await runBusy(context, () async {
      matchId = await state.acceptBid(bid.id);
    });
    if (!ok || !mounted || matchId == null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => MatchContactScreen(matchId: matchId!, justAccepted: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final bids = _bids;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Bids Received')),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            AppCard(
              borderLeftColor: r.urgency.color,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(r.partName,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
                  ),
                  UrgencyBadge(urgency: r.urgency),
                ]),
                const SizedBox(height: 4),
                Text('${r.vehicle} · ${r.condition.label} · ${r.area}',
                    style: TextStyle(fontSize: 12.5, color: AppColors.text3)),
                const SizedBox(height: 6),
                Text('Request open: ${timeLeft(r.expiresAt)}',
                    style: TextStyle(fontSize: 12, color: AppColors.accentDim, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.text3),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Vendor names, numbers and addresses are hidden until you accept a quote.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.text3),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            if (bids == null)
              Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
              )
            else if (bids.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Column(children: [
                  Icon(Icons.hourglass_empty_rounded, size: 40, color: AppColors.accent),
                  SizedBox(height: 12),
                  Text('No bids yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
                  SizedBox(height: 6),
                  Text("We'll notify you as soon as a vendor sends a quote.",
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.text3)),
                ]),
              )
            else
              ...bids.asMap().entries.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _BidCard(
                      bid: e.value,
                      lowest: e.key == 0,
                      onAccept: e.value.status == BidStatus.pending ? () => _accept(e.value) : null,
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

class _BidCard extends StatelessWidget {
  final BidView bid;
  final bool lowest;
  final VoidCallback? onAccept;
  const _BidCard({required this.bid, required this.lowest, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    final b = bid;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: lowest ? AppColors.accentTint : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lowest ? AppColors.accent : AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.surface2,
            child: Icon(Icons.storefront_rounded, size: 18, color: AppColors.text3),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(b.vendorLabel,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text)),
                if (b.vendorVerified) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.verified_rounded, size: 15, color: AppColors.green),
                ],
              ]),
              Text(
                b.vendorReviews > 0
                    ? '★ ${b.vendorRating.toStringAsFixed(1)} · ${b.vendorReviews} reviews'
                    : 'Verified vendor · new on PartPulse',
                style: TextStyle(fontSize: 12, color: AppColors.text3),
              ),
            ]),
          ),
          if (lowest) StatusBadge(label: 'Best price', color: AppColors.accentDim, bg: AppColors.bg),
        ]),
        const SizedBox(height: 12),
        Text(formatPrice(b.price, b.currency),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _chip(Icons.build_circle_outlined, b.condition.label),
          _chip(Icons.inventory_2_outlined, b.availability),
          if ((b.deliveryTime ?? '').isNotEmpty) _chip(Icons.local_shipping_outlined, b.deliveryTime!),
          _chip(Icons.shield_outlined, b.warrantyMonths == 0 ? 'No warranty' : '${b.warrantyMonths} mo warranty'),
          _chip(Icons.assignment_return_outlined,
              (b.returnPolicy ?? 'No return') == 'No return' ? 'No return' : '${b.returnPolicy} return'),
        ]),
        if ((b.note ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('“${b.note}”', style: TextStyle(fontSize: 12.5, color: AppColors.text2)),
        ],
        const SizedBox(height: 8),
        Text('Quote valid: ${timeLeft(b.expiresAt)}', style: TextStyle(fontSize: 11.5, color: AppColors.text3)),
        if (onAccept != null) ...[
          const SizedBox(height: 12),
          PrimaryButton(label: 'Accept quote', icon: Icons.check_circle_rounded, onPressed: onAccept),
        ],
      ]),
    );
  }

  Widget _chip(IconData icon, String text) =>
      StatusBadge(label: text, color: AppColors.text2, bg: AppColors.surface2, icon: icon);
}

class _AcceptSheet extends StatelessWidget {
  final BidView bid;
  final int cost;
  const _AcceptSheet({required this.bid, required this.cost});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(20)),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Accept ${bid.vendorLabel}\'s quote?',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 8),
            Text(
              'Price ${formatPrice(bid.price, bid.currency)}. This uses $cost tokens. '
              'You will see the vendor\'s name, shop address and WhatsApp, and the vendor will see your contact. '
              'Other quotes will be closed.',
              style: TextStyle(fontSize: 13.5, color: AppColors.text3, height: 1.4),
            ),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
              ),
            ]),
          ]),
        ),
      );
}
