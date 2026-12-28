import 'dart:async';

import 'package:postpop/shell/postpop_widgets.dart';

/// Looping menu decoration is off in tests so `pumpAndSettle` can settle.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AmbientMotion.enabled = false;
  await testMain();
}
