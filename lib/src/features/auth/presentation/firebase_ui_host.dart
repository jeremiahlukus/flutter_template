import 'package:material_ui/material_ui.dart';

/// Hosts a `firebase_ui_auth` screen inside this app's theme and locale.
///
/// The app builds on `package:material_ui`. `firebase_ui_auth` 4.0.0 still
/// builds on the Material library inside the Flutter SDK, which is a separate
/// copy: its widgets look up a different `Theme` and a different
/// `MaterialLocalizations` from the ones `MaterialApp` provides here, find
/// neither, and throw "No MaterialLocalizations found". The bridge maps this
/// app's theme and locale across so those screens render in the brand colours
/// and the chosen language.
///
/// This is the only place the bridge is used, so it is the only thing to
/// delete: when `firebase_ui_auth` adopts `material_ui`, remove this widget
/// and return its `child` directly at the two call sites in
/// `sign_in_screen.dart`. `test/architecture/architecture_test.dart` keeps the
/// bridge from spreading in the meantime. → 0007-R22
class FirebaseUiHost extends StatelessWidget {
  const new({required this.child, super.key});

  /// The `firebase_ui_auth` screen to host.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The bridge is annotated `@Deprecated` by `material_ui` to mark it as
    // temporary, not because a replacement exists: it is the documented way to
    // host a package that has not migrated, and `firebase_ui_auth` 4.0.0 (the
    // latest) has not. Remove this ignore together with the widget.
    // ignore: deprecated_member_use
    return MaterialUiCompatibilityBridge(child: child);
  }
}
