import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/features/notes/notes_providers.dart';
import 'package:flutter_template/src/features/notes/presentation/notes_screen.dart';
import 'package:flutter_template/src/features/settings/presentation/settings_screen.dart';
import 'package:flutter_template/src/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// The notes feature's contribution to the settings screen: a header, the
/// [SyncSection], and the divider that closes it.
///
/// It lives here, not in the settings feature, and the router hands it to
/// `SettingsScreen.featureSections`. That keeps settings free of any import
/// from notes, so deleting this feature does not mean editing that one.
class NotesSyncSettings extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionHeader(context.l10n.sectionSync),
        const SyncSection(),
        const Divider(),
      ],
    );
  }
}

class SyncSection extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    return Column(
      children: [
        ListTile(
          key: const ValueKey('pending_sync_tile'),
          leading: const Icon(Icons.cloud_sync_outlined),
          title: Text(l10n.waitingToUpload),
          trailing: Text('${ref.watch(pendingSyncCountProvider)}'),
        ),
        ListTile(
          key: const ValueKey('sync_now_tile'),
          leading: const Icon(Icons.sync),
          title: Text(l10n.syncNowTooltip),
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            final report = await ref
                .read(notesControllerProvider.notifier)
                .sync();
            messenger.showSnackBar(
              SnackBar(content: Text(syncMessage(l10n, report))),
            );
          },
        ),
      ],
    );
  }
}
