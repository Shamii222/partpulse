import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:partpulse/data/models.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  final UserRole role;
  const NotificationsScreen({super.key, required this.role});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppState>().markNotificationsRead().catchError((_) {}));
  }

  IconData _icon(String type) => switch (type) {
        'new_bid' => Icons.local_offer_rounded,
        'new_request' => Icons.inbox_rounded,
        'bid_accepted' => Icons.handshake_rounded,
        'bid_rejected' || 'request_expired' || 'bid_expired' => Icons.hourglass_disabled_rounded,
        'doc_approved' => Icons.verified_rounded,
        'doc_rejected' => Icons.report_gmailerrorred_rounded,
        'tokens_expired' => Icons.timer_off_rounded,
        'tokens_credited' => Icons.diamond_rounded,
        _ => Icons.notifications_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AppState>().notificationsFor(widget.role);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Notifications')),
      body: list.isEmpty
          ? Center(child: Text('No notifications yet', style: TextStyle(color: AppColors.text3)))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final AppNotification n = list[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: n.isRead ? AppColors.surface : AppColors.accentTint,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: n.isRead ? AppColors.border : AppColors.accentGlow),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(_icon(n.type), color: AppColors.accent, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n.title, style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text)),
                        const SizedBox(height: 2),
                        Text(n.body, style: TextStyle(fontSize: 13, color: AppColors.text2, height: 1.35)),
                        const SizedBox(height: 4),
                        Text(timeAgo(n.createdAt), style: TextStyle(fontSize: 11.5, color: AppColors.text3)),
                      ]),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}

/// Bell icon with unread badge, used in both home headers.
class NotificationBell extends StatelessWidget {
  final UserRole role;
  const NotificationBell({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<AppState>().unreadFor(role);
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => NotificationsScreen(role: role))),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        backgroundColor: AppColors.red,
        child: Icon(Icons.notifications_none_rounded, color: AppColors.text),
      ),
    );
  }
}
