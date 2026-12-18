part of 'consumer_screen.dart';

typedef RowData = Map<String, dynamic>;
final b = Backend.instance;
const ink = Color(0xff191c28);
const titleStyle = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w700,
  color: ink,
  letterSpacing: -.3,
);
const categories = {
  'Popular': Icons.local_fire_department_rounded,
  'Western': Icons.local_pizza_rounded,
  'Drinks': Icons.coffee_rounded,
  'Bakery': Icons.bakery_dining_rounded,
  'Dessert': Icons.icecream_rounded,
  'Asian': Icons.ramen_dining,
};

class Place {
  Place(this.data, LatLng origin)
    : km = const Distance().as(LengthUnit.Kilometer, origin, pointOf(data));
  final RowData data;
  final double km;
  static LatLng pointOf(RowData v) => LatLng(
    (v['latitude'] as num).toDouble(),
    (v['longitude'] as num).toDouble(),
  );
  String get name => (data['name'] as String).replaceFirst('Demo • ', '');
  String get description {
    final text = data['description'] as String;
    return data['is_demo'] == true ? text.replaceAll('Savora', 'idealapp') : text;
  }
  String get food => data['cuisine'] ?? data['category'];
  double get rating => data['votes'] == 0 ? 0 : data['stars'] / data['votes'];
  List<RowData> get deals => (data['deals'] as List)
      .cast<RowData>()
      .where(
        (d) =>
            DateTime.parse(d['starts_at']).isBefore(DateTime.now()) &&
            DateTime.parse(d['ends_at']).isAfter(DateTime.now()),
      )
      .toList();
  bool matches(String query) => [
    name,
    food,
    data['category'],
    data['address'],
    ...deals.map((d) => d['title']),
  ].join(' ').toLowerCase().contains(query.trim().toLowerCase());
}

Widget pill(String text, [Color color = green]) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(32),
  ),
  child: Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      color: color == Colors.black54 ? Colors.white : ink,
      fontWeight: FontWeight.w700,
      fontSize: 13,
    ),
  ),
);
Widget photo(Place p, double h) => Image.network(
  p.data['image_url'],
  height: h,
  width: double.infinity,
  fit: BoxFit.cover,
  errorBuilder: (_, _, _) => Container(
    height: h,
    color: const Color(0xffffedab),
    alignment: Alignment.center,
    child: Icon(categories[p.data['category']], size: 58),
  ),
);
void openPlace(BuildContext c, Place p) =>
    Navigator.push(c, MaterialPageRoute<void>(builder: (_) => VenueScreen(p)));
const forest = Color(0xff192f20);
const muted = Color(0xff4e4e50);
const elevated = [
  BoxShadow(color: Color(0x15000000), blurRadius: 26, offset: Offset(0, 7)),
];
double navMargin(BuildContext context) =>
    math.max(12, MediaQuery.viewPaddingOf(context).bottom * .64);
double navSpace(BuildContext context) =>
    MediaQuery.viewInsetsOf(context).bottom > 0 ? 0 : navMargin(context) + 62;
LatLng get cityCenter => b.city == 'Astana'
    ? const LatLng(51.1282, 71.4304)
    : const LatLng(43.2389, 76.8897);

List<Place> cityPlaces([LatLng? location]) {
  final places = b.venues
      .where((v) => v['city'] == b.city)
      .map((v) => Place(v, location ?? cityCenter))
      .where((p) => p.deals.isNotEmpty)
      .toList();
  places.sort((a, b) => a.km.compareTo(b.km));
  return places;
}

List<Place> ranked(List<Place> items) => [...items]
  ..sort((a, b) {
    final byVisits = (b.data['visits'] as int).compareTo(a.data['visits']);
    return byVisits == 0 ? a.km.compareTo(b.km) : byVisits;
  });

Widget heart(BuildContext c, Place p) {
  final saved = b.favorites.contains(p.data['id']);
  return Semantics(
    toggled: saved,
    child: IconButton(
      tooltip: saved ? 'Remove favorite' : 'Save restaurant',
      onPressed: () async {
        if (await requireAccount(c) && c.mounted) {
          await action(c, () => b.toggleFavorite(p.data['id']));
        }
      },
      padding: EdgeInsets.zero,
      icon: Container(
        height: 32,
        width: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xbfffffff),
          border: Border.all(color: Colors.white70),
          boxShadow: elevated,
        ),
        child: Icon(
          saved ? Icons.favorite : Icons.favorite_outline_rounded,
          color: saved ? forest : Colors.black,
          size: 20,
        ),
      ),
    ),
  );
}

Future<void> cities(BuildContext c) async {
  final inset = math.max(
    MediaQuery.viewPaddingOf(c).top,
    MediaQuery.sizeOf(c).height * .056,
  );
  final city = await showModalBottomSheet<String>(
    context: c,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    barrierColor: Colors.black.withValues(alpha: .20),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(38)),
    ),
    builder: (ctx) => SizedBox(
      height: MediaQuery.sizeOf(ctx).height - inset,
      child: const CityPicker(),
    ),
  );
  if (city != null && c.mounted) await action(c, () => b.choose(city));
}

class CityPicker extends StatelessWidget {
  const CityPicker({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: b,
    builder: (ctx, _) {
      final counts = {'Almaty': 0, 'Astana': 0};
      for (final v in b.venues) {
        counts.update(
          v['city'],
          (n) => n + Place(v, cityCenter).deals.length,
          ifAbsent: () => Place(v, cityCenter).deals.length,
        );
      }
      final names = counts.keys.toList()..sort();
      return Column(
        children: [
          Container(
            width: 36,
            height: 5,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(
              color: const Color(0xffc6c6c8),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                const Text(
                  'Cities',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                Positioned(
                  right: 16,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: elevated,
                    ),
                    child: IconButton(
                      tooltip: 'Close',
                      iconSize: 28,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 54,
            child: Row(
              children: [
                SizedBox(width: 16),
                CircleAvatar(
                  radius: 12,
                  backgroundColor: Color(0xfff4f4f4),
                  child: Text('🇰🇿', style: TextStyle(fontSize: 14)),
                ),
                SizedBox(width: 16),
                Text(
                  'KAZAKHSTAN',
                  style: TextStyle(
                    color: Color(0xff797980),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xffe7e7e7)),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: names.length,
              separatorBuilder: (_, _) => const Divider(
                height: 1,
                indent: 56,
                endIndent: 16,
                color: Color(0xffe7e7e7),
              ),
              itemBuilder: (ctx, i) {
                final city = names[i];
                final selected = city == b.city;
                return Semantics(
                  selected: selected,
                  button: true,
                  child: InkWell(
                    onTap: () => Navigator.pop(context, city),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: selected
                                ? const CircleAvatar(
                                    backgroundColor: green,
                                    radius: 12,
                                    child: Icon(
                                      Icons.check_rounded,
                                      color: ink,
                                      size: 19,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              city,
                              style: titleStyle.copyWith(
                                color: selected ? ink : const Color(0xff797980),
                              ),
                            ),
                          ),
                          Text(
                            '${counts[city]} Deals',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xff797980),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  );
}

Future<void> memberships(BuildContext context) async {
  if (b.user == null && !await requireAccount(context)) return;
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ListenableBuilder(
          listenable: b,
          builder: (_, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your membership', style: titleStyle),
              const SizedBox(height: 12),
              Text(
                b.membership == null
                    ? 'Free pilot · No renewal'
                    : '${b.membership!["status"]} · until ${b.membership!["expires_at"].substring(0, 10)}',
              ),
              const SizedBox(height: 12),
              const Text(
                'Save places, book deals and earn loyalty stamps. Demo offers are for testing only.',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> locateUser(
  BuildContext context,
  ValueChanged<LatLng> onLocation,
) => action(context, () async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (!context.mounted) return;
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Location access is off. Using the city center.'),
      ),
    );
    return;
  }
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.medium,
      timeLimit: Duration(seconds: 10),
    ),
  );
  if (context.mounted) onLocation(LatLng(pos.latitude, pos.longitude));
});
