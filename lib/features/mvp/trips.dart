part of 'consumer_screen.dart';

class Trips extends StatefulWidget {
  const Trips({super.key});
  @override
  State<Trips> createState() => _TripsState();
}

class _TripsState extends State<Trips> {
  bool busy = false, past = false;
  bool active(RowData r) =>
      r['status'] == 'booked' &&
      DateTime.parse(
        r['slot_at'],
      ).add(const Duration(hours: 1)).isAfter(DateTime.now());
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: b,
    builder: (context, _) {
      final rows = b.bookings.where((r) => active(r) != past).toList()
        ..sort(
          (a, b) =>
              DateTime.parse(
                a['slot_at'],
              ).compareTo(DateTime.parse(b['slot_at'])) *
              (past ? -1 : 1),
        );
      return SafeArea(
        child: RefreshIndicator(
          onRefresh: b.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Text('Bookings', style: titleStyle.copyWith(fontSize: 30)),
              const SizedBox(height: 20),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Upcoming')),
                  ButtonSegment(value: true, label: Text('History')),
                ],
                selected: {past},
                onSelectionChanged: (v) => setState(() => past = v.first),
              ),
              const SizedBox(height: 28),
              if (b.error != null)
                TextButton(onPressed: b.load, child: Text(b.error!)),
              if (b.user == null)
                FilledButton(
                  onPressed: () => requireAccount(context),
                  child: const Text('Sign in to see bookings'),
                )
              else if (rows.isEmpty)
                Center(
                  child: Text(
                    past
                        ? 'No previous visits'
                        : 'Your next deal will appear here.',
                  ),
                ),
              for (final r in rows)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xfff6f6f6),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        r['deals']?['venues']?['name'] ?? 'Archived restaurant',
                        style: titleStyle,
                      ),
                      Text('${stamp(DateTime.parse(r["slot_at"]))} · UTC+5'),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: pill(r['deals']?['title'] ?? 'Archived deal'),
                      ),
                      const SizedBox(height: 14),
                      if (!past) ...[
                        Text(r['deals']?['terms'] ?? ''),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: busy ? null : () => redeem(r),
                          child: const Text('Show to staff'),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => updateBooking(r, 'cancelled'),
                          child: const Text('Cancel booking'),
                        ),
                      ] else if (r['status'] == 'redeemed') ...[
                        Text(
                          'Redeemed · ${stamp(DateTime.parse(r["redeemed_at"]))}',
                        ),
                        SelectableText(r['redemption_code']),
                        const SizedBox(height: 8),
                        Text(
                          r['rating'] == null
                              ? 'Rate your visit'
                              : 'Your rating',
                        ),
                        Row(
                          children: [
                            for (int n = 1; n <= 5; n++)
                              Flexible(
                                child: IconButton(
                                  onPressed: r['rating'] != null
                                      ? null
                                      : () => action(context, () async {
                                          await b.db
                                              .from('bookings')
                                              .update({'rating': n})
                                              .eq('id', r['id']);
                                          await b.load();
                                        }),
                                  icon: Icon(
                                    n <= (r['rating'] ?? 0)
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: ink,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ] else
                        Text(r['status'] == 'booked' ? 'Expired' : 'Cancelled'),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
  Future<void> redeem(RowData r) async {
    double progress = 0;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  r['deals']?['venues']?['name'] ?? 'Restaurant',
                  style: titleStyle,
                ),
                Text(r['deals']?['title'] ?? ''),
                Text(stamp(DateTime.parse(r['slot_at']))),
                const SizedBox(height: 20),
                const Text(
                  'Show staff before payment. Redemption is final. Valid from 15 minutes before until 1 hour after your booking.',
                ),
                const SizedBox(height: 18),
                const Center(
                  child: Text('Swipe to redeem →', style: titleStyle),
                ),
                Slider(
                  value: progress,
                  activeColor: green,
                  onChanged: (v) => refresh(() => progress = v),
                  onChangeEnd: (v) {
                    if (v >= .96) {
                      Navigator.pop(ctx, true);
                    } else {
                      refresh(() => progress = 0);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    await action(context, () async {
      await b.transition(r['id'], 'redeemed');
      if (mounted) setState(() => past = true);
    });
    if (mounted) setState(() => busy = false);
  }

  Future<void> updateBooking(Map<String, dynamic> r, String status) async {
    if (status == "redeemed") {
      await redeem(r);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          status == 'redeemed'
              ? 'Show this to restaurant staff'
              : 'Cancel this deal?',
        ),
        content: Text(
          status == 'redeemed'
              ? 'Only confirm when staff have checked your deal. Redemption is final and available from 15 minutes before until 1 hour after your slot.'
              : 'You can book another available time later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    await action(context, () => b.transition(r['id'], status));
    if (mounted) setState(() => busy = false);
  }
}
