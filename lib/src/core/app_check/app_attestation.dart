import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/config/app_environment.dart';
import 'package:flutter_template/src/core/config/config_providers.dart';
import 'package:flutter_template/src/core/logging/app_logger.dart';

/// Proves to Firebase that a request comes from this app.
///
/// The project's API key and ids ship inside every build, so they identify the
/// project rather than protect it: without attestation anyone holding them can
/// call Firestore, Storage and Functions from a script. Security rules still
/// decide *what* a signed-in user may touch; this decides whether the caller
/// is the app at all.
///
/// An interface for the same reason as error reporting: activation crosses a
/// platform channel, and it must never be the reason the app fails to start.
abstract interface class AppAttestation {
  /// Starts attesting. Never throws.
  Future<void> activate();
}

/// Which attestation a build uses.
enum AttestationMode {
  /// No attestation at all — the emulators neither need nor check it.
  off,

  /// A debug token, registered by hand in the Firebase console. Lets a
  /// simulator or a CI build through, which no real attestation would.
  debug,

  /// Play Integrity, App Attest, or reCAPTCHA Enterprise.
  platform,
}

/// The mode [config] calls for.
///
/// Emulators win over the environment because a debug token means nothing to
/// them and activation would only add a failing network call to every launch.
AttestationMode attestationModeFor(AppConfig config) {
  if (config.useEmulators) return AttestationMode.off;
  return config.isProd ? AttestationMode.platform : AttestationMode.debug;
}

/// Production implementation backed by Firebase App Check.
class FirebaseAppAttestation implements AppAttestation {
  const new(
    this._appCheck, {
    required this.mode,
    required this.webSiteKey,
    this.isWeb = kIsWeb,
  });

  final FirebaseAppCheck _appCheck;
  final AttestationMode mode;

  /// The reCAPTCHA Enterprise site key, from
  /// `--dart-define=APP_CHECK_WEB_KEY=…`. Empty when not supplied.
  final String webSiteKey;

  /// Injected so the web branch is testable on the VM.
  final bool isWeb;

  @override
  Future<void> activate() async {
    if (mode == AttestationMode.off) return;

    final platform = mode == AttestationMode.platform;
    if (platform && isWeb && webSiteKey.isEmpty) {
      // Activating with an empty key fails every token request, which under
      // enforcement is a total outage. Unattested is the recoverable state.
      AppLogger.instance.w(
        'App Check not activated: no APP_CHECK_WEB_KEY for a production web '
        'build',
      );
      return;
    }

    try {
      await _appCheck.activate(
        providerWeb: platform
            ? ReCaptchaEnterpriseProvider(webSiteKey)
            : WebDebugProvider(),
        providerAndroid: platform
            ? const AndroidPlayIntegrityProvider()
            : const AndroidDebugProvider(),
        providerApple: platform
            ? const AppleAppAttestWithDeviceCheckFallbackProvider()
            : const AppleDebugProvider(),
      );
    } catch (error, stackTrace) {
      // Fail open. Whether an unattested request is refused is a console
      // switch; a thrown activation must not decide it by stopping the launch.
      AppLogger.instance.w(
        'App Check activation failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

/// Records activation instead of performing it, for tests.
class RecordingAppAttestation implements AppAttestation {
  int activations = 0;

  @override
  Future<void> activate() async => activations++;
}

final firebaseAppCheckProvider = Provider<FirebaseAppCheck>(
  (ref) => FirebaseAppCheck.instance,
);

final appAttestationProvider = Provider<AppAttestation>(
  (ref) => FirebaseAppAttestation(
    ref.watch(firebaseAppCheckProvider),
    mode: attestationModeFor(ref.watch(appConfigProvider)),
    webSiteKey: AppConfig.appCheckWebSiteKey,
  ),
);
