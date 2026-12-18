import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'nav_tab.dart';

class CustomBottomNavBar extends StatelessWidget {
  const CustomBottomNavBar({
    required this.tabs,
    required this.currentIndex,
    required this.onSelected,
    super.key,
  });
  final List<NavTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(40));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            blurRadius: 32,
            offset: Offset(0, 8),
            color: Color(0x29000000),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 62,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: radius,
              color: const Color(0xbfffffff),
              border: Border.all(color: const Color(0xe6ffffff)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: LayoutBuilder(
                builder: (context, box) {
                  final extra = (box.maxWidth - 50 * tabs.length).clamp(
                    0.0,
                    12.0,
                  );
                  final base = (box.maxWidth - extra) / tabs.length;
                  return Row(
                    children: [
                      for (final (i, tab) in tabs.indexed)
                        TweenAnimationBuilder<double>(
                          key: ValueKey(i),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOutCubic,
                          tween: Tween(end: currentIndex == i ? 1 : 0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                tab.icon,
                                size: 23,
                                color: const Color(0xff16161a),
                              ),
                              const SizedBox(height: 1),
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      tab.label,
                                      style: const TextStyle(
                                        color: Color(0xff15151a),
                                        height: 1.25,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          builder: (context, t, child) => Semantics(
                            selected: currentIndex == i,
                            button: true,
                            child: InkWell(
                              borderRadius: radius,
                              onTap: () => onSelected(i),
                              child: Container(
                                key: ValueKey('pill-$i'),
                                width: base + t * extra,
                                decoration: BoxDecoration(
                                  borderRadius: radius,
                                  color: Colors.black.withValues(
                                    alpha: .075 * t,
                                  ),
                                ),
                                child: child,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
