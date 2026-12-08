import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

/// Log aktivitas admin (`admin_logs`): siapa mengubah apa dan kapan.
class LogPage extends StatelessWidget {
  const LogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final logs = store.logs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: 'Log aktivitas',
            subtitle: 'Setiap aksi admin (verifikasi, refund, pencairan, sengketa, force majeure, QRIS) tercatat otomatis.',
          ),
          Expanded(
            child: Panel(
              child: logs.isEmpty
                  ? const KosongState(
                      icon: LucideIcons300.scrollText,
                      judul: 'Belum ada aktivitas',
                      pesan: 'Aksi admin akan tercatat di sini.',
                    )
                  : ListView.separated(
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final l = logs[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 150,
                                child: Text(
                                  tanggalJam(l.createdAt),
                                  style: AdminText.caption,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.action,
                                      style: AdminText.tableStrong,
                                    ),
                                    Text(
                                      '${l.tableName} · ${l.rowId}'
                                      '${l.note == null ? '' : ' · ${l.note}'}',
                                      style: AdminText.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
