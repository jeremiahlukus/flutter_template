import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/app_check/app_attestation.dart';
import 'package:flutter_template/src/core/config/app_environment.dart';
import 'package:flutter_template/src/core/config/config_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAppCheck extends Mock implements FirebaseAppCheck;

void main() {
  late _MockAppCheck appCheck;

  /// The providers the last `activate` call was given.
  ({
    WebProvider? web,
    AndroidAppCheckProvider android,
    AppleAppCheckProvider apple,
  })
  activatedWith() {
    final captured = verify(
      () => appCheck.activate(
        providerWeb: captureAny(named: 'providerWeb'),
        providerAndroid: captureAny(named: 'providerAndroid'),
        providerApple: captureAny(named: 'providerApple'),
      ),
    ).captured;
    // Picked by type: mocktail does not promise the order of named captures.
    return (
      web: captured.whereType<WebProvider>().firstOrNull,
      android: captured.whereType<AndroidAppCheckProvider>().single,
      apple: captured.whereType<AppleAppCheckProvider>().single,
    );
  }

  FirebaseAppAttestation attestation(
    AttestationMode mode, {
    String webSiteKey = '',
    bool isWeb = false,
  }) => FirebaseAppAttestation(
    appCheck,
    mode: mode,
    webSiteKey: webSiteKey,
    isWeb: isWeb,
  );

  setUpAll(() {
    registerFallbackValue(const AndroidDebugProvider());
    registerFallbackValue(const AppleDebugProvider());
  });

  setUp(() {
    appCheck = _MockAppCheck();
    when(
      () => appCheck.activate(
        providerWeb: any(named: 'providerWeb'),
        providerAndroid: any(named: 'providerAndroid'),
        providerApple: any(named: 'providerApple'),
      ),
    ).thenAnswer((_) async {});
  });

  group('attestationModeFor', () {
    test('uses platform attestation in production', () {
      expect(
        attestationModeFor(AppConfig.forEnvironment(AppEnvironment.prod)),
        AttestationMode.platform,
      );
    });

    test('uses the debug provider outside production', () {
      for (final env in [AppEnvironment.dev, AppEnvironment.staging]) {
        expect(
          attestationModeFor(AppConfig.forEnvironment(env)),
          AttestationMode.debug,
          reason: env.key,
        );
      }
    });

    test('is off whenever the build points at the emulators', () {
      for (final env in AppEnvironment.values) {
        expect(
          attestationModeFor(AppConfig.forEnvironment(env, useEmulators: true)),
          AttestationMode.off,
          reason: env.key,
        );
      }
    });
  });

  group('FirebaseAppAttestation', () {
    test(
      'platform mode uses Play Integrity, App Attest and reCAPTCHA',
      () async {
        await attestation(
          AttestationMode.platform,
          webSiteKey: 'site-key',
        ).activate();

        final providers = activatedWith();
        expect(providers.android, isA<AndroidPlayIntegrityProvider>());
        expect(
          providers.apple,
          isA<AppleAppAttestWithDeviceCheckFallbackProvider>(),
        );
        expect(
          providers.web,
          isA<ReCaptchaEnterpriseProvider>().having(
            (p) => p.siteKey,
            'siteKey',
            'site-key',
          ),
        );
      },
    );

    test('activates the debug providers in debug mode', () async {
      await attestation(AttestationMode.debug).activate();

      final providers = activatedWith();
      expect(providers.android, isA<AndroidDebugProvider>());
      expect(providers.apple, isA<AppleDebugProvider>());
      expect(providers.web, isA<WebDebugProvider>());
    });

    test('does not touch App Check when off', () async {
      await attestation(AttestationMode.off).activate();

      verifyZeroInteractions(appCheck);
    });

    test('never lets a failed activation reach the caller', () async {
      when(
        () => appCheck.activate(
          providerWeb: any(named: 'providerWeb'),
          providerAndroid: any(named: 'providerAndroid'),
          providerApple: any(named: 'providerApple'),
        ),
      ).thenThrow(StateError('no attestation on this device'));

      await expectLater(
        attestation(AttestationMode.platform).activate(),
        completes,
      );
    });

    test('skips a production web build that has no site key', () async {
      await attestation(AttestationMode.platform, isWeb: true).activate();

      verifyZeroInteractions(appCheck);
    });

    test('a missing site key does not stop a mobile build attesting', () async {
      await attestation(AttestationMode.platform).activate();

      expect(activatedWith().android, isA<AndroidPlayIntegrityProvider>());
    });
  });

  group('appAttestationProvider', () {
    test('builds the mode from the config in force', () {
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(
            AppConfig.forEnvironment(AppEnvironment.prod),
          ),
          firebaseAppCheckProvider.overrideWithValue(appCheck),
        ],
      );
      addTearDown(container.dispose);

      expect(
        container.read(appAttestationProvider),
        isA<FirebaseAppAttestation>().having(
          (a) => a.mode,
          'mode',
          AttestationMode.platform,
        ),
      );
    });
  });

  group('RecordingAppAttestation', () {
    test('counts activations instead of performing them', () async {
      final recording = RecordingAppAttestation();

      await recording.activate();

      expect(recording.activations, 1);
    });
  });
}
