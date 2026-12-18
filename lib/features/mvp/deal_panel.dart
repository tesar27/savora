import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

enum PanelStop { collapsed, preview, expanded }

/// A permanent map, a fixed search strip and a translating results viewport.
/// Keep the map camera and the list's scroll position alive across snaps.
class DealPanel extends StatefulWidget {
  const DealPanel({
    super.key,
    required this.mapBuilder,
    required this.controls,
    required this.actions,
    required this.top,
    required this.bottom,
    required this.itemCount,
    required this.itemBuilder,
    required this.empty,
  });
  final Widget Function(VoidCallback onMapDrag, EdgeInsets previewInsets)
  mapBuilder;
  final Widget Function(bool expanded) controls;
  final Widget actions, empty;
  final double top, bottom;
  final int itemCount;
  final Widget Function(BuildContext, int, double) itemBuilder;
  @override
  State<DealPanel> createState() => DealPanelState();
}

class _PanelGeometry {
  _PanelGeometry(double height, double top, double bottom) {
    // At phone size allow 70 for the title and 132 for each of two places.
    // On short screens keep part of the map accessible above the preview.
    full = math.min(top, math.max(0, height - 70));
    collapsed = math.max(full, height - bottom - 68);
    final travel = collapsed - full;
    rowHeight = ((travel - 80) / 2).clamp(82.0, 132.0);
    preview = math.max(
      full + math.min(80, travel * .30),
      collapsed - 2 * rowHeight,
    );
  }
  late final double full, collapsed, preview, rowHeight;
  double y(double step) => step < 1
      ? collapsed + (preview - collapsed) * step
      : preview + (full - preview) * (step - 1);
  double step(double y) => y >= preview
      ? (collapsed - y) / math.max(1, collapsed - preview)
      : 1 + (preview - y) / math.max(1, preview - full);
}

class DealPanelState extends State<DealPanel>
    with SingleTickerProviderStateMixin {
  late final _step = AnimationController(
    vsync: this,
    lowerBound: 0,
    upperBound: 2,
    value: 1,
  );
  late final _list = _PanelScrollController(this);
  late _PanelGeometry _geometry;
  PanelStop _stop = PanelStop.preview;
  double _start = 0, _delta = 0;
  bool _dragging = false;
  PanelStop get stop => _stop;
  late EdgeInsets _previewInsets;
  EdgeInsets get previewInsets => _previewInsets;

  void snap(PanelStop target) {
    _dragging = false;
    _stop = target;
    if (target != PanelStop.expanded) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    _step
        .animateTo(
          target.index.toDouble(),
          curve: Curves.easeOutCubic,
          duration: const Duration(milliseconds: 285),
        )
        .whenCompleteOrCancel(() {
          if (mounted &&
              _step.value == target.index &&
              target != PanelStop.expanded &&
              _list.hasClients &&
              _list.offset != 0) {
            _list.jumpTo(0);
          }
        });
  }

  void resetList() {
    if (_list.hasClients) _list.jumpTo(0);
  }

  void _panMap() {
    if (_stop != PanelStop.collapsed) snap(PanelStop.collapsed);
  }

  void _begin() {
    _step.stop();
    _dragging = true;
    _start = _geometry.y(_step.value);
    _delta = 0;
  }

  void _move(double dy) {
    if (!_dragging) return;
    _delta += dy;
    _step.value = _geometry.step(_start + _delta).clamp(0.0, 2.0);
  }

  void _end() {
    if (!_dragging) return;
    // A short pull is enough, even if released with no velocity.
    if (_delta.abs() < 3) {
      snap(_stop);
      return;
    }
    if (_delta < 0) return snap(PanelStop.expanded);
    snap(
      _stop == PanelStop.expanded && _step.value >= .5
          ? PanelStop.preview
          : PanelStop.collapsed,
    );
  }

  void _cancel() {
    if (_dragging) snap(_stop);
  }

  Widget _dragTarget(
    BuildContext context,
    Widget child, {
    VoidCallback? onTap,
  }) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(gestureSettings: const DeviceGestureSettings(touchSlop: 5)),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragStart: (_) => _begin(),
      onVerticalDragUpdate: (d) => _move(d.delta.dy),
      onVerticalDragEnd: (_) => _end(),
      onVerticalDragCancel: _cancel,
      onTap: onTap,
      child: child,
    ),
  );

  @override
  void dispose() {
    _list.dispose();
    _step.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _geometry = _PanelGeometry(box.maxHeight, widget.top, widget.bottom);
      final sheet = MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(gestureSettings: const DeviceGestureSettings(touchSlop: 5)),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: ListView.builder(
            controller: _list,
            dragStartBehavior: DragStartBehavior.down,
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(16, 0, 16, widget.bottom + 92),
            itemCount: 1 + math.max(widget.itemCount, 1),
            itemBuilder: (ctx, i) {
              if (i == 0) return const SizedBox(height: 57);
              if (widget.itemCount == 0) return widget.empty;
              return widget.itemBuilder(ctx, i - 1, _geometry.rowHeight);
            },
          ),
        ),
      );
      final title = _dragTarget(
        context,
        Container(
          height: 57,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 8, bottom: 16),
                  width: 43,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xffe4e4e4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Browse all deals',
                    style: TextStyle(
                      height: 1.4,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        onTap: () => snap(
          _stop == PanelStop.expanded ? PanelStop.preview : PanelStop.expanded,
        ),
      );
      final deck = RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            sheet,
            Positioned(top: 0, left: 0, right: 0, child: title),
          ],
        ),
      );
      // Fit the first camera to the part above the results, once. Dragging
      // the sheet must never resize, rebuild, or re-center the map.
      _previewInsets = EdgeInsets.fromLTRB(
        26,
        _geometry.full,
        76,
        box.maxHeight - _geometry.preview,
      );
      final map = RepaintBoundary(
        child: widget.mapBuilder(_panMap, _previewInsets),
      );
      final controls = widget.controls(false);
      final whiteControls = widget.controls(true);
      return AnimatedBuilder(
        animation: _step,
        child: deck,
        builder: (ctx, child) {
          final y = _geometry.y(_step.value);
          final full = _step.value == 2;
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.hardEdge,
            children: [
              Offstage(
                offstage: full,
                child: TickerMode(enabled: !full, child: map),
              ),
              if (!full)
                Positioned(
                  bottom: box.maxHeight - y + 16,
                  right: 0,
                  child: widget.actions,
                ),
              if (_step.value > 1.7)
                IgnorePointer(
                  child: ColoredBox(
                    color: Colors.white.withValues(
                      alpha: ((_step.value - 1.7) / .3).clamp(0.0, 1.0),
                    ),
                  ),
                ),
              Positioned(
                key: const ValueKey('search-strip'),
                top: 0,
                left: 0,
                right: 0,
                child: full ? whiteControls : controls,
              ),
              Positioned(
                key: const ValueKey('results-deck'),
                top: _geometry.full,
                bottom: 0,
                left: 0,
                right: 0,
                child: Transform.translate(
                  offset: Offset(0, y - _geometry.full),
                  child: child,
                ),
              ),
              if (_step.value < 2 && widget.bottom > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: widget.bottom + 16,
                  child: AbsorbPointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0),
                            Colors.white.withValues(
                              alpha: (2 - _step.value).clamp(0.0, 1.0),
                            ),
                          ],
                          stops: const [0, .1],
                        ),
                      ),
                    ),
                  ),
                ),
              if (box.maxHeight - widget.top > 230)
                Positioned(
                  key: const ValueKey('map-button'),
                  bottom: widget.bottom + 22,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Offstage(
                      offstage: !full,
                      child: _dragTarget(
                        ctx,
                        FilledButton.icon(
                          onPressed: () => snap(PanelStop.preview),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xff192f20),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            minimumSize: const Size(92, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          icon: const Icon(Icons.map, size: 20),
                          label: const Text(
                            'Map',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}

/// The scrollable owns the vertical gesture (including a drag on a deal chip).
/// Decide once per drag so an expanding panel never flings the list underneath.
class _PanelScrollController extends ScrollController {
  _PanelScrollController(this.panel) : super(keepScrollOffset: false);
  final DealPanelState panel;
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _PanelPosition(
    panel,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    keepScrollOffset: false,
  );
}

class _PanelPosition extends ScrollPositionWithSingleContext {
  _PanelPosition(
    this.panel, {
    required super.physics,
    required super.context,
    super.oldPosition,
    super.keepScrollOffset,
  });
  final DealPanelState panel;
  @override
  Drag drag(DragStartDetails details, VoidCallback dragCancelCallback) =>
      _PanelDrag(panel, super.drag(details, dragCancelCallback));
  @override
  void pointerScroll(double delta) {
    if (panel._stop != PanelStop.expanded) {
      if (!panel._step.isAnimating && delta != 0) {
        panel.snap(delta > 0 ? PanelStop.expanded : PanelStop.collapsed);
      }
    } else if (!panel._step.isAnimating) {
      super.pointerScroll(delta);
    }
  }
}

class _PanelDrag implements Drag {
  _PanelDrag(this.panel, this.scroll);
  final DealPanelState panel;
  final Drag scroll;
  bool? movesPanel;
  @override
  void update(DragUpdateDetails details) {
    final dy = details.delta.dy;
    if (dy == 0) return;
    if (movesPanel == null) {
      movesPanel = dy > 0 || panel._step.value < 2;
      if (movesPanel!) panel._begin();
    }
    if (movesPanel!) {
      panel._move(dy);
    } else {
      scroll.update(details);
    }
  }

  @override
  void end(DragEndDetails details) {
    if (movesPanel == true) {
      scroll.cancel();
      panel._end();
    } else {
      scroll.end(details);
    }
  }

  @override
  void cancel() {
    scroll.cancel();
    if (movesPanel == true) panel._cancel();
  }
}
