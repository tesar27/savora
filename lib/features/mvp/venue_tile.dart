part of 'consumer_screen.dart';

String _ratingLabel(Place p) => p.rating == 0
    ? 'New'
    : '${p.rating.toStringAsFixed(1)} (${p.data['votes']})';

class DealTags extends StatelessWidget {
  const DealTags(this.place, {super.key});
  final Place place;
  @override
  Widget build(BuildContext context) {
    final offers = place.deals;
    return SizedBox(
      height: 25,
      child: ListView.separated(
        primary: false,
        padding: EdgeInsets.zero,
        scrollDirection: Axis.horizontal,
        itemCount: offers.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (_, i) => Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: green,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            offers[i]['title'],
            style: const TextStyle(
              color: Colors.black,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail(this.p, {this.rank, required this.size, this.wide = false});
  final Place p;
  final int? rank;
  final double size;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final count = p.data['visits'] as int;
    final demo = p.data['is_demo'] == true;
    return SizedBox(
      height: size,
      width: wide ? double.infinity : size,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: photo(p, size),
            ),
          ),
          if (rank != null || count > 0 || demo)
            Positioned(
              left: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: rank == null
                      ? Colors.black.withValues(alpha: .7)
                      : yellow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (rank == null && count > 0)
                      const Icon(
                        Icons.local_fire_department_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                    Text(
                      rank != null
                          ? '#$rank'
                          : count == 0
                          ? 'Demo'
                          : wide
                          ? ' $count redemptions'
                          : ' $count',
                      style: TextStyle(
                        fontSize: 9,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: rank == null ? Colors.white : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(top: 2, right: 2, child: heart(context, p)),
        ],
      ),
    );
  }
}

class PlaceTile extends StatelessWidget {
  const PlaceTile(this.place, {super.key, this.rank, this.extent = 136});
  final Place place;
  final int? rank;
  final double extent;
  @override
  Widget build(BuildContext context) {
    final compact = extent < 122;
    final size = math.min(104.0, extent - 16);
    final style = TextStyle(
      color: muted,
      fontSize: compact ? 11 : 12,
      height: 1.4,
      fontWeight: FontWeight.w500,
    );
    return InkWell(
      onTap: () => openPlace(context, place),
      child: Container(
        constraints: BoxConstraints(minHeight: extent),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xffeeeeee))),
        ),
        padding: EdgeInsets.symmetric(vertical: compact ? 6 : 13),
        child: Row(
          children: [
            _Thumbnail(place, rank: rank, size: size),
            SizedBox(width: compact ? 10 : 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    place.name,
                    style: TextStyle(
                      fontSize: compact ? 13 : 14,
                      color: Colors.black,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (!compact) const SizedBox(height: 4),
                  if (extent >= 100)
                    Text(
                      place.food,
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 14, color: muted),
                      Expanded(
                        child: Text(
                          ' ${_ratingLabel(place)}  •  ${place.km.toStringAsFixed(1)} km',
                          style: style,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 3 : 8),
                  DealTags(place),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VenueCard extends StatelessWidget {
  const _VenueCard(this.place, this.width, {this.rank});
  final Place place;
  final double width;
  final int? rank;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: InkWell(
      onTap: () => openPlace(context, place),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Thumbnail(place, rank: rank, size: width * .565, wide: true),
          const SizedBox(height: 8),
          Text(
            place.name,
            style: const TextStyle(
              fontSize: 14,
              height: 1.35,
              color: Colors.black,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const Icon(Icons.star_rounded, size: 14, color: muted),
              Expanded(
                child: Text(
                  ' ${_ratingLabel(place)}  •  ${place.km.toStringAsFixed(1)} km  •  ${place.food}',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: muted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DealTags(place),
        ],
      ),
    ),
  );
}

class _Collection extends StatelessWidget {
  const _Collection(this.title, this.include);
  final String title;
  final bool Function(Place) include;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title, style: titleStyle)),
    body: ListenableBuilder(
      listenable: b,
      builder: (context, _) {
        final matches = cityPlaces().where(include).toList();
        if (matches.isEmpty) {
          return Center(child: Text('No matching deals in ${b.city}.'));
        }
        return ListView.builder(
          itemCount: matches.length,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemBuilder: (_, i) => PlaceTile(matches[i]),
        );
      },
    ),
  );
}
