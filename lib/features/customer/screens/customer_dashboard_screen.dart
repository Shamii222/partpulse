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
import 'create_request_flow.dart';
import 'view_bids_screen.dart';
import 'match_contact_screen.dart';

enum _RequestFilter { all, active, matched }

/// Customer shell: Home (your requests) | New | Wallet | Switch.
/// Home and Wallet are different pages now.
class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({super.key});

  @override
  State<CustomerDashboardScreen> createState() => _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  int _tab = 0; // 0 = Home, 2 = Wallet

  void _onNav(int i) {
    hideKeyboard();
    switch (i) {
      case 1:
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreateRequestFlow()));
      case 3:
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
          (route) => route.isFirst,
        );
      default:
        setState(() => _tab = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.select<AppState, bool>((s) => s.isDemo);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          if (isDemo) const DemoBanner(),
          Expanded(child: _tab == 2 ? const WalletView(role: UserRole.customer) : const _CustomerHome()),
        ]),
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: _tab, onTap: _onNav, items: kCustomerNavItems),
    );
  }
}

class _CustomerHome extends StatefulWidget {
  const _CustomerHome();

  @override
  State<_CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<_CustomerHome> {
  _RequestFilter _filter = _RequestFilter.all;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await context.read<AppState>().refreshAll();
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final all = state.myRequests;
    final active = all.where((r) => r.status == RequestStatus.open).length;
    final matched = all.where((r) => r.status == RequestStatus.matched).length;
    final q = _query.trim().toLowerCase();
    final requests = all.where((r) {
      final f = switch (_filter) {
        _RequestFilter.all => true,
        _RequestFilter.active => r.status == RequestStatus.open,
        _RequestFilter.matched => r.status == RequestStatus.matched,
      };
      return f && (q.isEmpty || r.partName.toLowerCase().contains(q) || r.vehicle.toLowerCase().contains(q));
    }).toList();

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _refresh,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: _Header(tokens: state.customerTokens)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: _StatsRow(active: active, matched: matched, tokens: state.customerTokens),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: _SearchBar(controller: _searchController, onChanged: (v) => setState(() => _query = v)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: _FilterTabs(
                filter: _filter,
                counts: {
                  _RequestFilter.all: all.length,
                  _RequestFilter.active: active,
                  _RequestFilter.matched: matched,
                },
                onChanged: (f) => setState(() => _filter = f),
              ),
            ),
          ),
          if (requests.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(hasQuery: _query.isNotEmpty || _filter != _RequestFilter.all),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              sliver: SliverList.separated(
                itemCount: requests.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _RequestCard(request: requests[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int tokens;
  const _Header({required this.tokens});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');
    final name = context.select<AppState, String>((s) => (s.profile?.fullName ?? '').split(' ').first);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$greeting${name.isEmpty ? '' : ', $name'}',
                style: TextStyle(fontSize: 13, color: AppColors.text3, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text('Your Requests',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: -0.4)),
          ]),
        ),
        // Tap the token pill to top up directly.
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showBuyTokensSheet(context, UserRole.customer),
          child: TokenPill(amount: tokens),
        ),
        const NotificationBell(role: UserRole.customer),
        IconButton(
          tooltip: 'Profile',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ProfileScreen(role: UserRole.customer))),
          icon: Icon(Icons.person_outline_rounded, color: AppColors.text),
        ),
      ]),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int active, matched, tokens;
  const _StatsRow({required this.active, required this.matched, required this.tokens});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          Expanded(child: _StatItem(label: 'Active', value: '$active')),
          Container(width: 1, height: 36, color: AppColors.border),
          Expanded(child: _StatItem(label: 'Matched', value: '$matched')),
          Container(width: 1, height: 36, color: AppColors.border),
          Expanded(child: _StatItem(label: 'Tokens', value: '$tokens')),
        ]),
      );
}

class _StatItem extends StatelessWidget {
  final String label, value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 11.5, color: AppColors.text3, fontWeight: FontWeight.w600)),
      ]);
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => hideKeyboard(),
        onTapOutside: (_) => hideKeyboard(),
        style: TextStyle(fontSize: 14.5, color: AppColors.text),
        decoration: InputDecoration(
          hintText: 'Search part or vehicle...',
          prefixIcon: Icon(Icons.search_rounded, size: 20, color: AppColors.text3),
          contentPadding: EdgeInsets.symmetric(vertical: 12),
        ),
      );
}

class _FilterTabs extends StatelessWidget {
  final _RequestFilter filter;
  final Map<_RequestFilter, int> counts;
  final ValueChanged<_RequestFilter> onChanged;
  const _FilterTabs({required this.filter, required this.counts, required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        children: _RequestFilter.values.map((f) {
          final label = switch (f) {
            _RequestFilter.all => 'All',
            _RequestFilter.active => 'Active',
            _RequestFilter.matched => 'Matched',
          };
          return SelectableChip(label: '$label  ${counts[f]}', selected: f == filter, onTap: () => onChanged(f));
        }).toList(),
      );
}

class _RequestCard extends StatelessWidget {
  final RequestSummary request;
  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final r = request;
    final matched = r.status == RequestStatus.matched;
    final color = r.urgency.color;

    void open() {
      if (matched && r.matchId != null) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => MatchContactScreen(matchId: r.matchId!)));
      } else {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => ViewBidsScreen(request: r)));
      }
    }

    return AppCard(
      onTap: open,
      borderLeftColor: color,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.partName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.text)),
              const SizedBox(height: 2),
              Text('${r.vehicle} · ${r.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: AppColors.text3)),
            ]),
          ),
          UrgencyBadge(urgency: r.urgency),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.local_offer_rounded, size: 14, color: AppColors.text3),
          const SizedBox(width: 4),
          Text(matched ? 'Bid accepted' : '${r.activeBids} bids',
              style: TextStyle(fontSize: 12.5, color: AppColors.text3, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(matched ? timeAgo(r.createdAt) : timeLeft(r.expiresAt),
              style: TextStyle(fontSize: 12, color: AppColors.text3)),
          const SizedBox(width: 8),
          if (matched)
            StatusBadge(
                label: 'Contact', color: AppColors.green, bg: AppColors.greenBg, icon: Icons.chat_rounded)
          else
            Icon(Icons.chevron_right_rounded, color: AppColors.text3, size: 18),
        ]),
      ]),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasQuery;
  const _EmptyState({required this.hasQuery});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(hasQuery ? Icons.search_off_rounded : Icons.inventory_2_rounded, size: 44, color: AppColors.accent),
            const SizedBox(height: 14),
            Text(hasQuery ? 'No matching requests' : 'No requests yet',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 6),
            Text(
              hasQuery
                  ? 'Try a different search term or filter.'
                  : 'Tap “New” below to post a part request. Requests stay open for 3 days.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.text3, height: 1.4),
            ),
          ]),
        ),
      );
}
