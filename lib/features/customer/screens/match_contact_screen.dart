import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:partpulse/data/models.dart';
import 'package:partpulse/models/enums.dart';
import 'package:partpulse/state/app_state.dart';
import 'package:partpulse/theme/app_theme.dart';
import 'package:partpulse/widgets/ui_helpers.dart';

/// Shown to BOTH sides after a bid is accepted. Loads the other party's
/// contact from the server (it is never sent before the match).
/// The WhatsApp button only appears if the other side has a WhatsApp number.
class MatchContactScreen extends StatefulWidget {
  final String matchId;
  final bool justAccepted;
  const MatchContactScreen({super.key, required this.matchId, this.justAccepted = false});

  @override
  State<MatchContactScreen> createState() => _MatchContactScreenState();
}

class _MatchContactScreenState extends State<MatchContactScreen> {
  MatchContact? _c;
  Object? _error;

  @override
  void initState() {
    super.initState();
    context.read<AppState>().matchContact(widget.matchId).then((c) {
      if (mounted) setState(() => _c = c);
    }).catchError((Object e) {
      if (mounted) setState(() => _error = e);
    });
  }

  Future<void> _open(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) showInfo(context, 'Could not open ${uri.scheme == 'tel' ? 'the dialer' : 'WhatsApp'}');
  }

  void _whatsApp(MatchContact c) {
    final digits = c.whatsapp!.replaceAll(RegExp(r'[^0-9]'), '');
    final text = Uri.encodeComponent(
        'Assalam o Alaikum! This is about "${c.partName}" on PartPulse (agreed price ${formatPrice(c.agreedPrice, c.currency)}).');
    _open(Uri.parse('https://wa.me/$digits?text=$text'));
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Contact')),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error is BackendException ? (_error as BackendException).friendly : 'Could not load contact',
                    textAlign: TextAlign.center, style: TextStyle(color: AppColors.text3)),
              ),
            )
          : c == null
              ? Center(child: CircularProgressIndicator(color: AppColors.accent))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    if (widget.justAccepted)
                      Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(color: AppColors.greenBg, borderRadius: BorderRadius.circular(14)),
                        child: Row(children: [
                          Icon(Icons.check_circle_rounded, color: AppColors.green),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text('Quote accepted! You can now contact each other.',
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                          ),
                        ]),
                      ),
                    Text(c.otherRole == UserRole.vendor ? 'Your vendor' : 'Your customer',
                        style: TextStyle(fontSize: 13, color: AppColors.text3, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Row(children: [
                      Flexible(
                        child: Text(c.displayName,
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text)),
                      ),
                      if (c.verified && c.otherRole == UserRole.vendor) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.verified_rounded, color: AppColors.green, size: 20),
                      ],
                    ]),
                    const SizedBox(height: 16),
                    _line(Icons.inventory_2_outlined, 'Part', c.partName),
                    _line(Icons.payments_outlined, 'Agreed price', formatPrice(c.agreedPrice, c.currency)),
                    if ((c.phone ?? '').isNotEmpty) _line(Icons.phone_outlined, 'Phone', c.phone!),
                    if ((c.city ?? '').isNotEmpty) _line(Icons.location_city_rounded, 'City', c.city!),
                    if ((c.address ?? '').isNotEmpty) _line(Icons.place_outlined, 'Address', c.address!),
                    const SizedBox(height: 22),
                    if (c.canWhatsApp)
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () => _whatsApp(c),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.whatsapp,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.chat_rounded),
                          label: const Text('Message on WhatsApp'),
                        ),
                      ),
                    if ((c.phone ?? '').isNotEmpty) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => _open(Uri(scheme: 'tel', path: c.phone)),
                        icon: const Icon(Icons.call_rounded),
                        label: const Text('Call'),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      'Tip: inspect the part before paying. PartPulse does not handle the part payment.',
                      style: TextStyle(fontSize: 12, color: AppColors.text3),
                    ),
                  ],
                ),
    );
  }

  Widget _line(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(width: 12),
          SizedBox(width: 100, child: Text(label, style: TextStyle(color: AppColors.text3))),
          Expanded(child: Text(value, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text))),
        ]),
      );
}
