import 'package:flutter/widgets.dart';

import 'package:postpop/progression/player_progress.dart';
import 'package:postpop/services/postpop_services.dart';

/// Provides the save, audio, and seams to every route.
class PostPopScope extends InheritedNotifier<PlayerProgress> {
  PostPopScope({required this.services, required super.child, super.key})
    : super(notifier: services.progress);

  final PostPopServices services;

  static PostPopServices of(BuildContext context) {
    final PostPopScope? scope = context
        .dependOnInheritedWidgetOfExactType<PostPopScope>();
    assert(scope != null, 'PostPopScope is missing above this widget');
    return scope!.services;
  }

  static PostPopServices? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<PostPopScope>()?.services;
  }

  /// Subscribes when the scope is present, and returns null when it is not.
  static PostPopServices? watch(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<PostPopScope>()?.services;
  }
}
