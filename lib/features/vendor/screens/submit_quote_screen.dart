import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/data/models.dart';
import 'package:partpulse/features/shared/screens/wallet_screen.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/common.dart';
import 'package:partpulse/widgets/ui_helpers.dart';
import 'vendor_setup_flow.dart';

/// Send a bid. Costs [AppRules.vendorBidCost] tokens (25). The customer sees
/// only "Vendor A/B/C" + these terms; your shop address is never shown here.
class SubmitQuoteScreen extends StatefulWidget {
  final FeedItem item;
  const SubmitQuoteScreen({super.key, required this.item});

  @override
  State<SubmitQuoteScreen> createState() => _SubmitQuoteScreenState();
}

class _SubmitQuoteScreenState extends State<SubmitQuoteScreen> {
  final _price = TextEditingController();
  final _note = TextEditingController();
  late PartCondition _condition =
      widget.item.condition == PartCondition.any ? PartCondition.newPart : widget.item.condition;
  Availability _availability = Availability.inStock;
  String _deliveryTime = kDeliveryTimes[1];
  int _warranty = 0;
  String _returnPolicy = kReturnPolicies.first;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>().vendorStore?.details;
    if (s != null && kDeliveryTimes.contains(s.deliveryTime)) _deliveryTime = s.deliveryTime;
  }

  @override
  void dispose() {
    _price.dispose();
    _note.dispose();
    super.dispose();
  }

  double? get _priceValue => double.tryParse(_price.text.replaceAll(',', '').trim());

  Future<void> _submit() async {
    final state = context.read<AppState>();
    final cost = state.rules.vendorBidCost;
    if (!(state.vendorStore?.isLive ?? false)) {
      showError(context, const BackendException('VENDOR_NOT_LIVE'));
      return;
    }
    if (state.vendorTokens < cost) {
      final buy = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Top up needed'),
          content: Text('A bid costs $cost tokens. You have ${state.vendorTokens}.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buy tokens')),
          ],
        ),
      );
      if (buy == true && mounted) await showBuyTokensSheet(context, UserRole.vendor);
      return;
    }
    final mismatch = widget.item.mismatch;
    if (mismatch != null) {
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Not in your store'),
          content: Text('$mismatch.\n\nYou can still send a bid if you can supply this part, '
              'or add it to your store so similar requests match next time.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'edit'), child: const Text('Edit store')),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, 'bid'), child: const Text('Bid anyway')),
          ],
        ),
      );
      if (!mounted) return;
      if (choice == 'edit') {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VendorSetupFlow(editMode: true)));
        return;
      }
      if (choice != 'bid') return;
    }
    final ok = await runBusy(
      context,
      () => state.placeBid(PlaceBidInput(
        requestId: widget.item.requestId,
        price: _priceValue!,
        condition: _condition,
        availability: _availability.label,
        deliveryTime: _deliveryTime,
        warrantyMonths: _warranty,
        returnPolicy: _returnPolicy,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      )),
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    showInfo(context, 'Bid sent! $cost tokens used. The customer has been notified.');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = widget.item;
    final cost = state.rules.vendorBidCost;
    final live = state.vendorStore?.isLive ?? false;

    Widget chips<T>(List<T> items, T selected, ValueChanged<T> onTap, String Function(T) label) => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items
              .map((i) => SelectableChip(label: label(i), selected: i == selected, onTap: () => setState(() => onTap(i))))
              .toList(),
        );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Send Bid')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
              Text('${r.vehicle} · ${r.category}', style: TextStyle(fontSize: 12.5, color: AppColors.text3)),
              Text('Wanted: ${r.condition.label} · Area: ${r.area} · ${timeLeft(r.expiresAt)}',
                  style: TextStyle(fontSize: 12.5, color: AppColors.text3)),
            ]),
          ),
          if (r.mismatch != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.yellowBg, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(Icons.info_outline_rounded, color: AppColors.accentDim, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${r.mismatch}. You can still bid if you can supply it.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.text, height: 1.35)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 20),
          FieldLabel('Your price (${state.country.currency})', required: true),
          AppInput(
            controller: _price,
            hint: 'e.g. 8500',
            keyboardType: TextInputType.number,
            action: TextInputAction.done,
            prefixText: '${state.country.symbol} ',
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 18),
          const FieldLabel('Condition', required: true),
          chips<PartCondition>(const [PartCondition.newPart, PartCondition.used, PartCondition.reconditioned],
              _condition, (c) => _condition = c, (c) => c.label),
          const SizedBox(height: 18),
          const FieldLabel('Availability', required: true),
          chips<Availability>(Availability.values, _availability, (a) => _availability = a, (a) => a.label),
          const SizedBox(height: 18),
          const FieldLabel('Delivery time', required: true),
          chips<String>(kDeliveryTimes, _deliveryTime, (t) => _deliveryTime = t, (t) => t),
          const SizedBox(height: 18),
          const FieldLabel('Warranty', required: true),
          chips<int>(kWarrantyOptions, _warranty, (w) => _warranty = w, (w) => w == 0 ? 'No warranty' : '$w month${w > 1 ? 's' : ''}'),
          const SizedBox(height: 18),
          const FieldLabel('Return policy', required: true),
          chips<String>(kReturnPolicies, _returnPolicy, (p) => _returnPolicy = p, (p) => p),
          const SizedBox(height: 18),
          const FieldLabel('Note to customer (optional)'),
          AppInput(controller: _note, hint: 'e.g. Genuine Denso part, box packed', maxLines: 2),
          const SizedBox(height: 20),
          AppCard(
            child: Row(children: [
              Icon(Icons.diamond_rounded, color: AppColors.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Sending this bid uses $cost tokens (you have ${state.vendorTokens}). '
                  'Your shop name and address stay hidden until the customer accepts. '
                  'The bid stays open for 3 days.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.text2, height: 1.35),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          if (!live)
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('Bidding unlocks after your store is verified.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w600)),
            ),
          PrimaryButton(
            label: 'Send bid · $cost tokens',
            icon: Icons.send_rounded,
            onPressed: live && (_priceValue ?? 0) > 0 ? _submit : null,
          ),
        ],
      ),
    );
  }
}
