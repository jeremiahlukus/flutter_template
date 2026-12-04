import 'package:flutter_template/src/features/storage/storage_repository.dart';
import 'package:flutter_template/src/l10n/l10n.dart';

/// Maps a [StorageFailure] code to localised copy. The reasoning is beside
/// `localisedAuthMessage`: a repository has no `BuildContext`, so the UI maps
/// the code, and an unmapped code falls back to the failure's own message.
String localisedStorageMessage(AppLocalizations l10n, StorageFailure failure) =>
    switch (failure.code) {
      'unauthorized' => l10n.storageUnauthorized,
      'object-not-found' => l10n.storageNotFound,
      'quota-exceeded' => l10n.storageQuotaExceeded,
      'canceled' => l10n.storageCanceled,
      'unknown' => l10n.storageGeneric,
      _ => failure.message,
    };
