part of 'consumer_screen.dart';

const _foods = {
  'Burgers': ('🍔', 'burgers'),
  'Café': ('☕', 'coffee'),
  'Pizza': ('🍕', 'pizza'),
  'Sushi': ('🍣', 'sushi'),
  'Breakfast': ('🍳', 'breakfast'),
  'Bakery': ('🥐', 'bakery'),
  'Dessert': ('🍨', 'dessert'),
  'Asian': ('🍜', 'asian'),
};

class Home extends StatefulWidget {
  const Home({super.key, required this.onSearch});
  final VoidCallback onSearch;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool showGift = true;
  LatLng? location;
  void collection(String name, bool Function(Place) include) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _Collection(name, include)),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: b,
    builder: (ctx, _) {
      final places = cityPlaces(location);
      final top = ranked(places).take(10).toList();
      final latest = [...places]
        ..sort(
          (a, b) =>
              (b.data['added_at'] as String).compareTo(a.data['added_at']),
        );
      final breakfast = places
          .where(
            (p) =>
                p.matches('coffee') ||
                p.matches('breakfast') ||
                p.matches('brunch'),
          )
          .toList();
      return SafeArea(
        bottom: false,
        minimum: const EdgeInsets.only(top: 12),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: _FloatingSurface(
                        onTap: () => cities(context),
                        label: 'Choose city',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  b.city,
                                  overflow: TextOverflow.ellipsis,
                                  style: titleStyle.copyWith(
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 26,
                                color: Colors.black,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _FloatingSurface(
                      onTap: widget.onSearch,
                      label: 'Search deals',
                      child: const SizedBox(
                        width: 44,
                        child: Icon(Icons.search_rounded, size: 26, color: ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: b.load,
                child: ListView(
                  key: ValueKey(b.city),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    0,
                    24,
                    0,
                    navSpace(context) + 24,
                  ),
                  children: [
                    const _Promo(),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 90,
                      child: ListView.separated(
                        itemCount: _foods.length,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) {
                          final food = _foods.entries.elementAt(i);
                          return InkWell(
                            borderRadius: BorderRadius.circular(32),
                            onTap: () => collection(
                              food.key,
                              (p) => p.matches(food.value.$2),
                            ),
                            child: SizedBox(
                              width: 64,
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 32,
                                    backgroundColor: const Color(0xfff5f5f5),
                                    child: Text(
                                      food.value.$1,
                                      style: const TextStyle(
                                        fontSize: 28,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      food.key,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                        fontSize: 12,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (b.error != null)
                      TextButton(onPressed: b.load, child: Text(b.error!)),
                    if (b.loading && places.isEmpty)
                      const Center(child: CircularProgressIndicator())
                    else if (places.isEmpty)
                      const Center(
                        child: Text('No active deals in this city.'),
                      ),
                    if (breakfast.isNotEmpty)
                      shelf('Coffee & breakfast', breakfast),
                    if (showGift)
                      _Promo(
                        gift: true,
                        onClose: () => setState(() => showGift = false),
                      ),
                    if (places.isNotEmpty) ...[
                      if (showGift) const SizedBox(height: 24),
                      shelf('Nearby', places, nearby: true),
                      shelf('Top 10 Highlights', top, rank: true),
                      shelf('New on idealapp', latest),
                      for (final category in ['Pizza', 'Burgers', 'Dessert'])
                        if (places.any((p) => p.matches(category)))
                          shelf(
                            category,
                            places.where((p) => p.matches(category)).toList(),
                          ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
  Widget shelf(
    String title,
    List<Place> places, {
    bool rank = false,
    bool nearby = false,
  }) {
    final width = (MediaQuery.sizeOf(context).width * .635).clamp(200.0, 355.0);
    final extra =
        math.max(0.0, MediaQuery.textScalerOf(context).scale(14) - 14) * 3;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: titleStyle.copyWith(color: Colors.black),
                ),
              ),
              if (nearby)
                IconButton(
                  tooltip: 'Use my location',
                  icon: const Icon(Icons.near_me),
                  onPressed: () =>
                      locateUser(context, (v) => setState(() => location = v)),
                ),
              Semantics(
                button: true,
                label: 'See all $title',
                child: InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => _AllPlaces(title, places),
                    ),
                  ),
                  child: const CircleAvatar(
                    backgroundColor: Color(0xfff5f5f5),
                    radius: 14,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 23,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: width * .565 + 104 + extra,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: places.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) =>
                _VenueCard(places[i], width, rank: rank ? i + 1 : null),
          ),
        ),
      ],
    );
  }
}

class _AllPlaces extends StatelessWidget {
  const _AllPlaces(this.title, this.places);
  final String title;
  final List<Place> places;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title, style: titleStyle)),
    body: ListenableBuilder(
      listenable: b,
      builder: (_, _) => ListView.builder(
        itemCount: places.length,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemBuilder: (_, i) => PlaceTile(places[i]),
      ),
    ),
  );
}

class _FloatingSurface extends StatelessWidget {
  const _FloatingSurface({
    required this.onTap,
    required this.child,
    required this.label,
  });
  final VoidCallback onTap;
  final Widget child;
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    child: Container(
      height: 44,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(40)),
        boxShadow: elevated,
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    ),
  );
}

class _Promo extends StatelessWidget {
  const _Promo({this.gift = false, this.onClose});
  final bool gift;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      color: gift ? ink : forest,
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: gift
              ? const _Ribbon()
              : Image.network(
                  'https://images.pexels.com/photos/1640774/pexels-photo-1640774.jpeg?auto=compress&cs=tinysrgb&w=1000',
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
        ),
        if (!gift)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [forest, forest, Color(0x16192f20)],
                  stops: [0, .42, 1],
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                gift ? 'The perfect gift' : 'Discover idealapp',
                style: TextStyle(
                  fontSize: gift ? 16 : 20,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              FractionallySizedBox(
                widthFactor: gift ? .62 : .8,
                child: Text(
                  gift
                      ? 'For every taste, occasion and appetite.'
                      : 'Join idealapp and start saving on every meal out.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: gift ? 14 : 12,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  minimumSize: const Size(0, 52),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  backgroundColor: green,
                  foregroundColor: Colors.black,
                ),
                onPressed: () => gift ? invite(context) : memberships(context),
                child: Text(
                  gift ? 'Invite friends' : 'View memberships',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (gift)
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: 'Dismiss',
              style: IconButton.styleFrom(backgroundColor: Colors.black26),
              onPressed: onClose,
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ),
      ],
    ),
  );
}

class _Ribbon extends StatelessWidget {
  const _Ribbon();
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: FractionallySizedBox(
      widthFactor: .37,
      heightFactor: 1,
      child: ClipRect(
        child: Transform.rotate(
          angle: -.75,
          child: Transform.scale(
            scale: 1.8,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Color(0xff153d28)),
                ),
                for (final dy in [-38.0, 0.0, 38.0])
                  Transform.translate(
                    offset: Offset(0, dy),
                    child: Container(
                      height: 24,
                      color: const Color(0xfffaf5eb),
                      alignment: Alignment.center,
                      child: const Text(
                        '✳ idealapp  ✳ idealapp',
                        softWrap: false,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: forest,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ),
                const Positioned(
                  top: 0,
                  bottom: 0,
                  width: 14,
                  child: ColoredBox(color: Color(0xffe33c29)),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  height: 14,
                  child: ColoredBox(color: Color(0xffe33c29)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> invite(BuildContext context) => action(context, () async {
  final box = context.findRenderObject() as RenderBox;
  await SharePlus.instance.share(
    ShareParams(
      text:
          'Let’s try a restaurant in ${b.city} together. Pick a deal with me on idealapp!',
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
    ),
  );
});

class Friends extends StatelessWidget {
  const Friends({super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: ListenableBuilder(
      listenable: b,
      builder: (context, _) {
        final saved = cityPlaces()
            .where((p) => b.favorites.contains(p.data['id']))
            .toList();
        return ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, navSpace(context) + 24),
          children: [
            Text('Friends', style: titleStyle.copyWith(fontSize: 28)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: forest,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Better together',
                    style: titleStyle.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose a place from your favorites and share it with a friend.',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => invite(context),
                    child: const Text('Invite friends'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('My favorites', style: titleStyle),
            const SizedBox(height: 12),
            if (b.user == null)
              OutlinedButton(
                onPressed: () => requireAccount(context),
                child: const Text('Sign in to see favorites'),
              )
            else if (saved.isEmpty)
              Text('Tap the heart on a restaurant to save it in ${b.city}.')
            else
              for (final place in saved) PlaceTile(place),
          ],
        );
      },
    ),
  );
}
