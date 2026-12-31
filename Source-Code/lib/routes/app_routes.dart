import 'package:material_ui/material_ui.dart';

import '../screens/hackathon_detail_screen.dart';

abstract final class AppRoutes {
  static Future<void> openHackathonDetail(
    BuildContext context,
    String hackathonId,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HackathonDetailScreen(hackathonId: hackathonId),
      ),
    );
  }
}
