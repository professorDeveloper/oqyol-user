import 'package:flutter/widgets.dart';

/// Lets descendant tabs switch which bottom-nav tab is active.
///
/// Indexes match the shell: 0 = Home, 1 = Orders, 2 = Inbox, 3 = Profile.
class HomeShellScope extends InheritedWidget {
  const HomeShellScope({
    super.key,
    required this.switchToTab,
    required super.child,
  });

  final void Function(int index) switchToTab;

  static HomeShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeShellScope>();

  static HomeShellScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No HomeShellScope found above this widget.');
    return scope!;
  }

  @override
  bool updateShouldNotify(HomeShellScope oldWidget) =>
      switchToTab != oldWidget.switchToTab;
}
