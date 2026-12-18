part of 'consumer_screen.dart';

enum DealFilter { pairs, savings, saved, nearby, rated }

const _choices = {
  DealFilter.pairs: '2-for-1 deals',
  DealFilter.savings: 'Discounts',
  DealFilter.saved: 'My favorites',
  DealFilter.nearby: 'Within 3 km',
  DealFilter.rated: 'Rated 4.5 or higher',
};

class DiscoverFilters {
  const DiscoverFilters({
    this.options = const {},
    this.cuisines = const {},
    this.time,
  });
  final Set<DealFilter> options;
  final Set<String> cuisines;
  final TimeOfDay? time;
  bool get active => options.isNotEmpty || cuisines.isNotEmpty || time != null;

  bool includes(Place p) {
    if (options.contains(DealFilter.nearby) && p.km > 3) return false;
    if (options.contains(DealFilter.rated) && p.rating < 4.5) return false;
    if (options.contains(DealFilter.saved) &&
        !b.favorites.contains(p.data['id'])) {
      return false;
    }
    if (cuisines.isNotEmpty &&
        !cuisines.any((name) => p.matches(_foods[name]!.$2))) {
      return false;
    }
    if (time != null) {
      final hours = RegExp(r'(\d{1,2}):(\d{2})')
          .allMatches(p.data['opening_hours'] as String)
          .map((m) => int.parse(m[1]!) * 60 + int.parse(m[2]!))
          .toList();
      final minutes = time!.hour * 60 + time!.minute;
      if (hours.length != 2 || minutes < hours.first || minutes >= hours.last) {
        return false;
      }
    }
    final pairs = options.contains(DealFilter.pairs),
        discounts = options.contains(DealFilter.savings);
    if (pairs == discounts) return true;
    return p.deals.any(
      (d) => (d['title'] as String).contains('2-for-1') == pairs,
    );
  }
}

class _FilterPicker extends StatefulWidget {
  const _FilterPicker(this.filters, {required this.cuisine});
  final DiscoverFilters filters;
  final bool cuisine;
  @override
  State<_FilterPicker> createState() => _FilterPickerState();
}

class _FilterPickerState extends State<_FilterPicker> {
  late final options = {...widget.filters.options};
  late final cuisines = {...widget.filters.cuisines};
  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.cuisine ? 'Cuisine' : 'Filters',
                style: titleStyle,
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                if (widget.cuisine) {
                  cuisines.clear();
                } else {
                  options.clear();
                }
              }),
              child: const Text('Clear'),
            ),
          ],
        ),
        if (widget.cuisine)
          for (final f in _foods.entries)
            CheckboxListTile(
              title: Text(f.key),
              secondary: Text(f.value.$1, style: const TextStyle(fontSize: 20)),
              value: cuisines.contains(f.key),
              onChanged: (add) => setState(() {
                if (add!) {
                  cuisines.add(f.key);
                } else {
                  cuisines.remove(f.key);
                }
              }),
            )
        else
          for (final o in _choices.entries)
            CheckboxListTile(
              title: Text(o.value),
              value: options.contains(o.key),
              onChanged: (add) => setState(() {
                if (add!) {
                  options.add(o.key);
                } else {
                  options.remove(o.key);
                }
              }),
            ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            DiscoverFilters(
              options: options,
              cuisines: cuisines,
              time: widget.filters.time,
            ),
          ),
          child: const Text('Show deals'),
        ),
      ],
    ),
  );
}

class _SearchStrip extends StatelessWidget {
  const _SearchStrip({
    required this.expanded,
    required this.searchFocus,
    required this.query,
    required this.filters,
    required this.onSearch,
    required this.onFilters,
    required this.onTime,
    required this.onSaved,
    required this.onClear,
  });
  final bool expanded;
  final TextEditingController query;
  final FocusNode searchFocus;
  final DiscoverFilters filters;
  final ValueChanged<String> onSearch;
  final ValueChanged<bool> onFilters;
  final VoidCallback onTime, onSaved, onClear;
  @override
  Widget build(BuildContext context) {
    final shadow = expanded
        ? null
        : const [
            BoxShadow(
              blurRadius: 5,
              offset: Offset(0, 2),
              color: Color(0x36000000),
            ),
          ];
    Widget chip(
      IconData icon,
      String label,
      VoidCallback tap, {
      bool arrow = false,
      bool active = false,
      bool gradient = false,
    }) {
      return Container(
        margin: const EdgeInsets.only(right: 4),
        padding: EdgeInsets.all(gradient ? 2 : 1),
        decoration: BoxDecoration(
          color: const Color(0xffe4e4e4),
          borderRadius: BorderRadius.circular(26),
          boxShadow: shadow,
          gradient: gradient
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [green, Color(0xfffff397), green],
                )
              : null,
        ),
        child: Material(
          borderRadius: BorderRadius.circular(26),
          color: active ? green : Colors.white,
          child: InkWell(
            onTap: tap,
            borderRadius: BorderRadius.circular(26),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(icon, size: 15, color: Colors.black),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  if (arrow)
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.black,
                      size: 19,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.viewPaddingOf(context).top + 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: expanded ? const Color(0xffe4e4e4) : Colors.transparent,
              ),
              boxShadow: shadow,
              borderRadius: BorderRadius.circular(30),
            ),
            child: TextField(
              focusNode: searchFocus,
              controller: query,
              onChanged: onSearch,
              onSubmitted: (_) => searchFocus.unfocus(),
              onTapOutside: (_) => searchFocus.unfocus(),
              textAlignVertical: TextAlignVertical.center,
              textInputAction: TextInputAction.search,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: 'Search deals & more',
                hintStyle: const TextStyle(
                  color: Color(0xff818181),
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Colors.grey,
                  size: 22,
                ),
                suffixIcon: query.text.isEmpty && !filters.active
                    ? null
                    : IconButton(
                        tooltip: 'Clear search and filters',
                        onPressed: onClear,
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              children: [
                chip(
                  Icons.tune,
                  'Filters',
                  () => onFilters(false),
                  gradient: true,
                  arrow: true,
                  active: filters.options.isNotEmpty,
                ),
                chip(
                  Icons.watch_later,
                  filters.time?.format(context) ?? 'Now',
                  onTime,
                  active: filters.time != null,
                ),
                chip(
                  Icons.restaurant,
                  'Cuisine',
                  () => onFilters(true),
                  arrow: true,
                  active: filters.cuisines.isNotEmpty,
                ),
                chip(
                  Icons.favorite,
                  'My favorites',
                  onSaved,
                  active: filters.options.contains(DealFilter.saved),
                ),
                chip(
                  Icons.location_city,
                  b.city,
                  () => cities(context),
                  arrow: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
