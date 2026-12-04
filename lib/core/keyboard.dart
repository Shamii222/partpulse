import 'package:flutter/material.dart';

/// Closes the keyboard. Safe to call any time.
void hideKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

/// Closes the keyboard whenever a screen is pushed, popped (including the
/// Android edge-swipe "back" gesture) or replaced, so it never stays open
/// on top of the next screen.
class KeyboardDismissObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => hideKeyboard();
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => hideKeyboard();
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => hideKeyboard();
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => hideKeyboard();
  @override
  void didStartUserGesture(Route<dynamic> route, Route<dynamic>? previousRoute) => hideKeyboard();
}

/// Wrap the whole app: tapping anywhere outside a text field closes the keyboard.
class TapOutsideToDismiss extends StatelessWidget {
  final Widget child;
  const TapOutsideToDismiss({super.key, required this.child});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: hideKeyboard,
        child: child,
      );
}
