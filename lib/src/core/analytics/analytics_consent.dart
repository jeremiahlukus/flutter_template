import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/settings/setting_keys.dart';
import 'package:flutter_template/src/database/app_database.dart';

/// Opt-out switch for analytics collection, persisted locally.
class AnalyticsEnabledController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final stored = await ref
        .watch(appDatabaseProvider)
        .readSetting(SettingKeys.analyticsEnabled);
    // Default on; only an explicit 'false' opts out.
    return stored != 'false';
  }

  Future<void> set(bool enabled) async {
    state = AsyncValue.data(enabled);
    await ref
        .read(appDatabaseProvider)
        .writeSetting(SettingKeys.analyticsEnabled, enabled.toString());
  }
}

final analyticsEnabledControllerProvider =
    AsyncNotifierProvider<AnalyticsEnabledController, bool>(
      AnalyticsEnabledController.new,
    );

/// Synchronous view; defaults to enabled while the read is in flight.
final analyticsEnabledProvider = Provider<bool>(
  (ref) => ref.watch(analyticsEnabledControllerProvider).value ?? true,
);
