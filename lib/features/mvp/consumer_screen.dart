import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/backend.dart';
import 'deal_panel.dart';

part 'home.dart';
part 'discover.dart';
part 'filters.dart';
part 'venue_tile.dart';

part 'browse.dart';
part 'venue.dart';
part 'trips.dart';
part 'account.dart';
part 'auth.dart';

const yellow = Color(0xFFFACB75);
const green = Color(0xFF85ED9D);

Future<void> action(BuildContext context, Future<void> Function() run) async {
  try {
    await run();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is PostgrestException
                ? e.message
                : e is AuthException
                ? e.message
                : 'Something went wrong. Please try again.',
          ),
        ),
      );
    }
  }
}

Future<bool> requireAccount(BuildContext context) async {
  if (Backend.instance.user != null) return true;
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PhoneScreen()));
  return Backend.instance.user != null;
}
