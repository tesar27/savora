import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../features/mvp/consumer_screen.dart';
import 'custom_bottom_nav_bar.dart';
import 'nav_tab.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});
  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int index = 0;
  final visited = {0};
  final discover = GlobalKey<DiscoverState>();

  void select(int tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      visited.add(tab);
      index = tab;
    });
  }

  void search() {
    select(2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && index == 2) discover.currentState?.search();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final pages = [
      Home(onSearch: search),
      const Friends(),
      Discover(key: discover),
      const Padding(padding: EdgeInsets.only(bottom: 80), child: Trips()),
      const Padding(padding: EdgeInsets.only(bottom: 80), child: Account()),
    ];
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(
        context,
      ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            IndexedStack(
              index: index,
              children: [
                for (int i = 0; i < pages.length; i++)
                  TickerMode(
                    enabled: i == index,
                    child: visited.contains(i)
                        ? pages[i]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
            if (!keyboard)
              Positioned(
                bottom: navMargin(context),
                left: 20,
                right: 20,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 510),
                    child: CustomBottomNavBar(
                      currentIndex: index,
                      onSelected: select,
                      tabs: [
                        NavTab(label: t.homeTab, icon: Icons.home_filled),
                        NavTab(
                          label: t.friends,
                          icon: Icons.favorite_outline_rounded,
                        ),
                        NavTab(
                          label: t.discoverTab,
                          icon: Icons.explore_outlined,
                        ),
                        NavTab(
                          label: t.bookingsTab,
                          icon: Icons.history_rounded,
                        ),
                        NavTab(
                          label: t.profileTab,
                          icon: Icons.person_outline_rounded,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
