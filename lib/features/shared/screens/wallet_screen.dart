import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/data/models.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/ui_helpers.dart';

/// Wallet tab — different from Home: balance, expiry warning, top-up packs
/// and the full token history (bonus, purchases, bids, accepts, expiry).
class WalletView extends StatefulWidget {
  final UserRole role;
  const WalletView({super.key, required this.role});

  @override
  State<WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<WalletView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      await context.read<AppState>().loadWallet(widget.role);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final w = state.wallets[widget.role] ?? const WalletInfo(balance: 0);
    final txns = state.walletTxns[widget.role] ?? const <WalletTxn>[];
    final rules = state.rules;
    final costLine = widget.role == UserRole.vendor
        ? 'Each bid costs ${rules.vendorBidCost} tokens'
        : 'Accepting a quote costs ${rules.customerAcceptCost} tokens';

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text('Wallet', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.accent, AppColors.accentDim]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${widget.role == UserRole.vendor ? 'Vendor' : 'Customer'} tokens',
                    style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Icon(Icons.diamond_rounded, color: Colors.white, size: 26),
                  const SizedBox(width: 8),
                  Text('${w.balance}',
                      style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 6),
                Text(costLine, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => showBuyTokensSheet(context, widget.role),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.accentDim,
                      minimumSize: const Size.fromHeight(46),
                    ),
                    icon: const Icon(Icons.add_circle_rounded, size: 18),
                    label: const Text('Buy tokens'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.timer_outlined,
            color: w.expiringSoon > 0 ? AppColors.red : AppColors.text3,
            text: w.expiringSoon > 0
                ? '${w.expiringSoon} tokens expire within 7 days — use them soon.'
                : 'Unused tokens expire ${rules.tokenTtl.inDays} days after you get them.',
          ),
          if (state.isDemo)
            _InfoRow(
              icon: Icons.info_outline_rounded,
              color: AppColors.accentDim,
              text: 'Demo mode: purchases add tokens without payment.',
            ),
          const SizedBox(height: 18),
          Text('History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(height: 8),
          if (txns.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No activity yet', style: TextStyle(color: AppColors.text3))),
            )
          else
            ...txns.map((t) => _TxnTile(t)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _InfoRow({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12.5, color: color))),
        ]),
      );
}

class _TxnTile extends StatelessWidget {
  final WalletTxn t;
  const _TxnTile(this.t);

  @override
  Widget build(BuildContext context) {
    final plus = t.amount > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: plus ? AppColors.greenBg : AppColors.redBg,
          child: Icon(plus ? Icons.south_west_rounded : Icons.north_east_rounded,
              size: 18, color: plus ? AppColors.green : AppColors.red),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.title, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
            if ((t.note ?? '').isNotEmpty)
              Text(t.note!, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: AppColors.text3)),
            Text(timeAgo(t.createdAt), style: TextStyle(fontSize: 11.5, color: AppColors.text3)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${plus ? '+' : ''}${t.amount}',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: plus ? AppColors.green : AppColors.red)),
          Text('bal ${t.balanceAfter}', style: TextStyle(fontSize: 11, color: AppColors.text3)),
        ]),
      ]),
    );
  }
}

/// Bottom sheet with token packs. Opened from the Wallet tab and from the
/// token pill at the top of Home. Payment goes through Google Play; the app
/// owner receives the money in the Play Console merchant account.
Future<void> showBuyTokensSheet(BuildContext context, UserRole role) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => _BuyTokensSheet(role: role),
  );
}

class _BuyTokensSheet extends StatefulWidget {
  final UserRole role;
  const _BuyTokensSheet({required this.role});

  @override
  State<_BuyTokensSheet> createState() => _BuyTokensSheetState();
}

class _BuyTokensSheetState extends State<_BuyTokensSheet> {
  bool _loading = true;
  String? _buying;

  @override
  void initState() {
    super.initState();
    context.read<AppState>().loadTokenPacks().catchError((Object e) {
      if (mounted) showError(context, e);
    }).whenComplete(() {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _buy(TokenPack p) async {
    setState(() => _buying = p.productId);
    try {
      await context.read<AppState>().buyTokens(widget.role, p);
      if (!mounted) return;
      Navigator.of(context).pop();
      showInfo(context, '${p.tokens} tokens added to your wallet');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _buying = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Top up tokens', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 4),
            Text('Current balance: ${state.tokens(widget.role)} tokens',
                style: TextStyle(color: AppColors.text3)),
            const SizedBox(height: 16),
            if (_loading)
              Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
              )
            else if (state.tokenPacks.isEmpty)
              Padding(
                padding: EdgeInsets.all(16),
                child: Text('Token packs are not available right now.', style: TextStyle(color: AppColors.text3)),
              )
            else
              ...state.tokenPacks.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: _buying == null ? () => _buy(p) : null,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(children: [
                            Icon(Icons.diamond_rounded, color: AppColors.accent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(p.label,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
                            ),
                            if (_buying == p.productId)
                              SizedBox(
                                  width: 20, height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
                            else
                              Text(p.price ?? '',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.accentDim)),
                          ]),
                        ),
                      ),
                    ),
                  )),
            const SizedBox(height: 6),
            Text(
              state.isDemo
                  ? 'Demo mode: no payment. In the live app Google Play shows each price in your local currency '
                      '(${state.country.currency} for ${state.country.name}). Tokens expire if unused for ${state.rules.tokenTtl.inDays} days.'
                  : 'Paid securely through Google Play in your local currency. '
                      'Tokens expire if unused for ${state.rules.tokenTtl.inDays} days.',
              style: TextStyle(fontSize: 11.5, color: AppColors.text3),
            ),
          ],
        ),
      ),
    );
  }
}
