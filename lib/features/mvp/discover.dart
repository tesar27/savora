part of 'consumer_screen.dart';

class Discover extends StatefulWidget {
  const Discover({super.key});
  @override
  State<Discover> createState() => DiscoverState();
}

class DiscoverState extends State<Discover> {
  final _panel = GlobalKey<DealPanelState>();
  final _focus = FocusNode();
  final _query = TextEditingController();
  final _map = MapController();
  DiscoverFilters _filters = const DiscoverFilters();
  LatLng? _here;
  String _city = b.city;
  bool _awaitingCatalog = b.venues.isEmpty;
  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    b.addListener(_onCity);
  }

  void _onCity() {
    final changed = _city != b.city;
    if (!changed && (!_awaitingCatalog || b.venues.isEmpty)) return;
    _awaitingCatalog = b.venues.isEmpty;
    if (changed) {
      _city = b.city;
      _here = null;
      _query.clear();
      _filters = const DiscoverFilters();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final panel = _panel.currentState;
      if (panel == null) return;
      final fit = _fitCity(cityPlaces(), panel.previewInsets);
      if (fit == null) {
        _map.move(cityCenter, 12);
      } else {
        _map.fitCamera(fit);
      }
      if (!changed) return;
      _panel.currentState?.resetList();
      _panel.currentState?.snap(PanelStop.preview);
    });
  }

  @override
  void dispose() {
    b.removeListener(_onCity);
    _focus.dispose();
    _map.dispose();
    _query.dispose();
    super.dispose();
  }

  void search() {
    _focus.requestFocus();
    _panel.currentState?.snap(PanelStop.expanded);
  }

  void _onFocus() {
    if (_focus.hasFocus) _panel.currentState?.snap(PanelStop.expanded);
  }

  void _apply(DiscoverFilters filters) {
    _panel.currentState?.resetList();
    setState(() => _filters = filters);
  }

  Future<void> _pick(bool cuisine) async {
    _focus.unfocus();
    final next = await showModalBottomSheet<DiscoverFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _FilterPicker(_filters, cuisine: cuisine),
    );
    if (next == null || !mounted) return;
    if (next.options.contains(DealFilter.saved) &&
        !await requireAccount(context)) {
      return;
    }
    if (mounted) _apply(next);
  }

  Future<void> _time() async {
    _focus.unfocus();
    final now = TimeOfDay.fromDateTime(kz(DateTime.now()));
    final selected = await showTimePicker(
      context: context,
      initialTime: _filters.time ?? now,
      helpText: 'Open at · Kazakhstan time',
    );
    if (selected != null && mounted) {
      _apply(
        DiscoverFilters(
          options: _filters.options,
          cuisines: _filters.cuisines,
          time: selected,
        ),
      );
    }
  }

  Future<void> _saved() async {
    if (!await requireAccount(context) || !mounted) return;
    final options = {..._filters.options};
    if (!options.remove(DealFilter.saved)) options.add(DealFilter.saved);
    _apply(
      DiscoverFilters(
        options: options,
        cuisines: _filters.cuisines,
        time: _filters.time,
      ),
    );
  }

  void _clear() {
    _query.clear();
    _apply(const DiscoverFilters());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: b,
    builder: (context, _) {
      final all = cityPlaces(_here);
      final ranks = {
        for (final (i, p) in ranked(all).take(10).indexed) p: i + 1,
      };
      final items = all
          .where((p) => p.matches(_query.text) && _filters.includes(p))
          .toList();
      return DealPanel(
        key: _panel,
        top: MediaQuery.viewPaddingOf(context).top + 114,
        bottom: navSpace(context),
        mapBuilder: (onDrag, insets) => _DiscoveryMap(
          controller: _map,
          initialFit: _fitCity(all, insets),
          items: items,
          ranks: ranks,
          here: _here,
          onDrag: onDrag,
        ),
        actions: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (b.user == null && MediaQuery.sizeOf(context).height >= 650) ...[
              Material(
                color: const Color(0xff0b1b10),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(14),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => memberships(context),
                  child: Container(
                    width: 61,
                    height: 90,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Join',
                          style: TextStyle(
                            color: green,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 29,
                          height: 29,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: green,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Text(
                            'i',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: forest,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Material(
                elevation: 3,
                shadowColor: Colors.black38,
                color: Colors.white,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'My location',
                  icon: const Icon(Icons.near_me, color: Colors.black),
                  onPressed: () => locateUser(context, (v) {
                    setState(() => _here = v);
                    _map.move(v, 14);
                    _panel.currentState?.snap(PanelStop.collapsed);
                  }),
                ),
              ),
            ),
          ],
        ),
        controls: (full) => _SearchStrip(
          expanded: full,
          searchFocus: _focus,
          query: _query,
          filters: _filters,
          onSearch: (_) => _apply(_filters),
          onFilters: _pick,
          onTime: _time,
          onSaved: _saved,
          onClear: _clear,
        ),
        itemCount: items.length,
        itemBuilder: (ctx, i, h) => PlaceTile(
          items[i],
          extent: h,
          rank: ranks[items[i]],
          key: ValueKey(items[i].data['id']),
        ),
        empty: Center(
          child: b.loading
              ? const CircularProgressIndicator()
              : b.error != null
              ? TextButton(onPressed: b.load, child: Text(b.error!))
              : TextButton(
                  onPressed: _clear,
                  child: const Text('No matches · Clear filters'),
                ),
        ),
      );
    },
  );
}

CameraFit? _fitCity(List<Place> places, EdgeInsets insets) {
  if (places.length < 2) return null;
  return CameraFit.bounds(
    bounds: LatLngBounds.fromPoints(
      places.map((p) => Place.pointOf(p.data)).toList(),
    ),
    padding: insets + const EdgeInsets.symmetric(vertical: 21),
    minZoom: 11.8,
    maxZoom: 13.8,
  );
}

class _DiscoveryMap extends StatelessWidget {
  const _DiscoveryMap({
    required this.controller,
    required this.initialFit,
    required this.items,
    required this.ranks,
    required this.here,
    required this.onDrag,
  });
  final MapController controller;
  final CameraFit? initialFit;
  final List<Place> items;
  final Map<Place, int> ranks;
  final LatLng? here;
  final VoidCallback onDrag;
  @override
  Widget build(BuildContext context) => FlutterMap(
    mapController: controller,
    options: MapOptions(
      initialCenter: cityCenter,
      initialZoom: 12,
      initialCameraFit: initialFit,
      minZoom: 3,
      maxZoom: 19,
      backgroundColor: const Color(0xffeaf1ea),
      onMapEvent: (event) {
        if ((event is MapEventMoveStart &&
                event.source != MapEventSource.mapController) ||
            event is MapEventScrollWheelZoom) {
          onDrag();
        }
      },
    ),
    children: [
      TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'kz.idealapp.consumer',
      ),
      MarkerLayer(
        markers: [
          if (here != null)
            Marker(
              point: here!,
              child: const Icon(Icons.my_location, color: Colors.blue),
            ),
          for (final p in items)
            Marker(
              point: Place.pointOf(p.data),
              width: 44,
              height: 44,
              child: _Pin(p, ranks[p]),
            ),
        ],
      ),
      Positioned(
        top: MediaQuery.viewPaddingOf(context).top + 112,
        left: 6,
        child: GestureDetector(
          onTap: () =>
              launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
          child: const ColoredBox(
            color: Colors.white70,
            child: Text(
              ' © OpenStreetMap contributors ',
              style: TextStyle(fontSize: 9, color: ink),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Pin extends StatelessWidget {
  const _Pin(this.p, this.rank);
  final Place p;
  final int? rank;
  @override
  Widget build(BuildContext context) => Semantics(
    label: p.name,
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openPlace(context, p),
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            top: 12,
            child: Icon(Icons.location_pin, size: 32, color: Color(0xff43975a)),
          ),
          Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: green,
              shape: BoxShape.circle,
              border: Border.all(width: 1.5, color: const Color(0xff43975a)),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              categories[p.data['category']] ?? Icons.restaurant,
              color: Colors.black,
              size: 14,
            ),
          ),
          if (rank != null || p.data['visits'] == 0)
            Positioned(
              top: 0,
              left: 19,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: rank == null ? forest : yellow,
                ),
                child: Text(
                  rank == null ? 'NEW' : '#$rank',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: rank == null ? Colors.white : Colors.black,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
