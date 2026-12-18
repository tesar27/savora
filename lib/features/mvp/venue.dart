part of 'consumer_screen.dart';

DateTime kz(DateTime instant) => instant.toUtc().add(const Duration(hours: 5));
String stamp(DateTime t) => kz(t).toString().substring(0, 16);
List<DateTime> availableSlots(DateTime now, DateTime end, String hours) {
  final local = kz(now);
  final times = RegExp(r'(\d{1,2}):(\d{2})')
      .allMatches(hours)
      .map((m) => 60 * int.parse(m[1]!) + int.parse(m[2]!))
      .toList();
  if (times.length != 2) return [];
  final midnight = DateTime.utc(
    local.year,
    local.month,
    local.day,
  ).subtract(const Duration(hours: 5));
  return [
        for (int day = 0; day < 7; day++)
          for (int min = times.first; min + 60 <= times.last; min += 30)
            midnight.add(Duration(days: day, minutes: min)),
      ]
      .where(
        (t) => t.isAfter(now) && t.add(const Duration(hours: 1)).isBefore(end),
      )
      .toList();
}

class VenueScreen extends StatelessWidget {
  const VenueScreen(this.p, {super.key});
  final Place p;
  @override
  Widget build(BuildContext context) {
    final v = p.data;
    final coords = Place.pointOf(v);
    final link = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${coords.latitude},${coords.longitude}',
    });
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            leading: const BackButton(
              style: ButtonStyle(
                backgroundColor: WidgetStatePropertyAll(Colors.white),
              ),
            ),
            actions: [
              Builder(
                builder: (ctx) => IconButton.filledTonal(
                  icon: const Icon(Icons.ios_share),
                  onPressed: () => action(ctx, () async {
                    final box = ctx.findRenderObject() as RenderBox;
                    await SharePlus.instance.share(
                      ShareParams(
                        text:
                            '${v["is_demo"] ? "Demo · " : ""}${p.name} on Savora · ${p.food}\n$link',
                        sharePositionOrigin:
                            box.localToGlobal(Offset.zero) & box.size,
                      ),
                    );
                  }),
                ),
              ),
              ListenableBuilder(
                listenable: b,
                builder: (ctx, _) => heart(ctx, p),
              ),
              const SizedBox(width: 12),
            ],
            flexibleSpace: FlexibleSpaceBar(background: photo(p, 300)),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList.list(
              children: [
                Text(p.name, style: titleStyle.copyWith(fontSize: 30)),
                Text(p.food),
                const SizedBox(height: 12),
                if (v['is_demo'])
                  const Text(
                    'Demo only · These deals have no cash value.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(v['address']),
                  subtitle: Text(v['opening_hours']),
                  trailing: const Icon(Icons.directions),
                  onTap: () => launchUrl(link),
                ),
                const Divider(),
                const SizedBox(height: 16),
                const Text('Choose your deal', style: titleStyle),
                if (p.deals.isEmpty) const Text('No current deals'),
                for (final d in p.deals)
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      color: const Color(0xffedfdf4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: pill(d['title']),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          d['terms'],
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Save up to ${d["saving_kzt"]} ₸ · Once every 30 days',
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () async {
                            if (await requireAccount(context) &&
                                context.mounted) {
                              await showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                showDragHandle: true,
                                builder: (_) =>
                                    SlotPicker(d, v['opening_hours']),
                              );
                            }
                          },
                          child: const Text('Book deal'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
                const Text('About', style: titleStyle),
                Text(v['description']),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  icon: const Icon(Icons.loyalty_outlined),
                  onPressed: () async {
                    if (await requireAccount(context) && context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const LoyaltyScreen(),
                        ),
                      );
                    }
                  },
                  label: const Text('Loyalty cards'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SlotPicker extends StatefulWidget {
  const SlotPicker(this.deal, this.hours, {super.key});
  final RowData deal;
  final String hours;
  @override
  State<SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends State<SlotPicker> {
  late final slots = availableSlots(
    DateTime.now(),
    DateTime.parse(widget.deal['ends_at']),
    widget.hours,
  );
  late DateTime? selected = slots.firstOrNull;
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final days = slots.map((t) => stamp(t).substring(0, 10)).toSet();
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.deal['title'], style: titleStyle),
          const SizedBox(height: 14),
          const Text('Choose a time · Kazakhstan time (UTC+5)'),
          if (selected == null)
            const Text('No available slots this week.')
          else ...[
            SizedBox(
              height: 64,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final day in days)
                    ChoiceChip(
                      label: Text(day.substring(5)),
                      selected: stamp(selected!).startsWith(day),
                      onSelected: (_) => setState(
                        () => selected = slots.firstWhere(
                          (t) => stamp(t).startsWith(day),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final t in slots.where(
                  (t) => kz(t).day == kz(selected!).day,
                ))
                  ChoiceChip(
                    label: Text(stamp(t).substring(11)),
                    selected: t == selected,
                    onSelected: (_) => setState(() => selected = t),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'This reserves the deal only. Arrange a table separately and show the booking before ordering.',
              ),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      setState(() => busy = true);
                      await action(context, () async {
                        await b.book(widget.deal['id'], selected!);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Booked · Open Bookings to redeem.',
                              ),
                            ),
                          );
                          Navigator.pop(context);
                        }
                      });
                      if (mounted) setState(() => busy = false);
                    },
              child: Text('Confirm · ${stamp(selected!)}'),
            ),
          ],
        ],
      ),
    );
  }
}
