import 'package:material_ui/material_ui.dart';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../data/repositories/repositories.dart'
    show SupportMessage, SupportThread;
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

/// Inbox chat bantuan dari penyewa dan mitra.
/// Nanti tersambung ke Supabase Realtime (tabel percakapan & pesan).
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  /// Percakapan terpilih disimpan per id: objeknya diganti baru tiap data
  /// disegarkan (pesan masuk/terkirim), jadi tak boleh dipegang langsung.
  String? _pilihId;

  /// Yang perlu dibalas di atas, lalu yang terbaru.
  List<SupportThread> _daftar(AdminStore s) => [...s.chat]
    ..sort((a, b) {
      if (a.needsReply != b.needsReply) return a.needsReply ? -1 : 1;
      return b.messages.last.createdAt.compareTo(a.messages.last.createdAt);
    });

  @override
  void initState() {
    super.initState();
    // Kunci pilihan awal supaya tidak berpindah saat daftar diurutkan ulang
    // setelah admin membalas.
    _pilihId = _daftar(context.read<AdminStore>()).firstOrNull?.id;
  }

  void _buka(SupportThread c) => setState(() => _pilihId = c.id);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final daftar = _daftar(store);
    final aktif =
        daftar.where((c) => c.id == _pilihId).firstOrNull ?? daftar.firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Chat bantuan',
            subtitle: store.chatPerluDibalas == 0
                ? 'Semua chat sudah dibalas.'
                : '${store.chatPerluDibalas} percakapan menunggu balasan.',
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final sempit = c.maxWidth < 900;
                final inbox = Panel(
                  padding: const EdgeInsets.all(12),
                  child: ListView(
                    children: [
                      for (final p in daftar)
                        _ItemInbox(
                          c: p,
                          aktif: p.id == aktif?.id,
                          onTap: () => _buka(p),
                        ),
                    ],
                  ),
                );
                final ruang = aktif == null
                    ? const Panel(
                        child: KosongState(
                          icon: LucideIcons300.messagesSquare,
                          judul: 'Belum ada chat',
                          pesan: 'SupportMessage dari penyewa dan mitra muncul di sini.',
                        ),
                      )
                    : _RuangChat(key: ValueKey(aktif.id), c: aktif);
                if (sempit) {
                  return Column(
                    children: [
                      SizedBox(height: 220, child: inbox),
                      const SizedBox(height: 12),
                      Expanded(child: ruang),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 340, child: inbox),
                    const SizedBox(width: 12),
                    Expanded(child: ruang),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemInbox extends StatelessWidget {
  const _ItemInbox({required this.c, required this.aktif, required this.onTap});
  final SupportThread c;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Material(
      color: aktif ? AdminColors.subtle : Colors.transparent,
      borderRadius: AdminRadii.tileAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AdminRadii.tileAll,
        hoverColor: AdminColors.subtle,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Inisial(c.userName, size: 40, dark: c.peranLabel == 'Mitra'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c.userName,
                            style: AdminText.tableStrong,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          waktuLalu(c.messages.last.createdAt),
                          style: AdminText.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                    Text(
                      '${c.peranLabel} · ${c.subject}',
                      style: AdminText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${c.messages.last.fromAdmin ? 'Kamu: ' : ''}${c.messages.last.body}',
                            style: c.unread > 0
                                ? AdminText.table.copyWith(
                                    fontWeight: FontWeight.w600,
                                  )
                                : AdminText.table.copyWith(
                                    color: AdminColors.muted,
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (c.unread > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AdminColors.ink,
                              borderRadius: AdminRadii.pillAll,
                            ),
                            child: Text(
                              '${c.unread}',
                              style: AdminText.label.copyWith(
                                color: AdminColors.onInk,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RuangChat extends StatefulWidget {
  const _RuangChat({super.key, required this.c});
  final SupportThread c;

  @override
  State<_RuangChat> createState() => _RuangChatState();
}

class _RuangChatState extends State<_RuangChat> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  static final _template = [
    'Bukti bayarmu sedang kami cek, target ${BookingPolicy.adminVerifyTargetMinutes} menit pada jam kerja ${BookingPolicy.adminHoursLabel}.',
    'Pembayaran sudah terverifikasi, booking-mu sekarang Lunas.',
    'Dana mitra diteruskan paling lama ${BookingPolicy.payoutAdminSlaHours} jam sejak siap dicairkan (24 jam setelah acara selesai).',
    'Refund sudah kami transfer, silakan cek mutasi rekeningmu.',
  ];

  @override
  void initState() {
    super.initState();
    // Tandai dibaca setelah frame pertama (tidak boleh notify saat build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AdminStore>().tandaiDibaca(widget.c).catchError((_) {});
      }
    });
  }

  @override
  void didUpdateWidget(_RuangChat old) {
    super.didUpdateWidget(old);
    // Pesan baru (terkirim atau masuk): gulir ke bawah.
    if (widget.c.messages.length > old.c.messages.length) _keBawah();
  }

  void _keBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _kirim([String? teks]) async {
    final t = (teks ?? _ctrl.text).trim();
    if (t.isEmpty) return;
    final store = context.read<AdminStore>();
    final draf = _ctrl.text;
    _ctrl.clear();
    final ok = await jalankanAksi(context, () => store.kirimPesan(widget.c, t));
    if (!mounted) return;
    // Gagal terkirim: kembalikan teks supaya admin tidak mengetik ulang.
    if (!ok) {
      if (teks == null && _ctrl.text.isEmpty) _ctrl.text = draf;
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final store = context.watch<AdminStore>();
    final kode = c.kodeBooking;
    final adaBooking =
        kode != null && store.bookings.any((b) => b.code == kode);
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              children: [
                Inisial(c.userName, size: 40, dark: c.peranLabel == 'Mitra'),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.userName, style: AdminText.panelTitle),
                      Text(
                        '${c.peranLabel} · ${c.subject}',
                        style: AdminText.caption,
                      ),
                    ],
                  ),
                ),
                if (adaBooking) ...[
                  GhostButton(
                    label: 'Buka $kode',
                    icon: LucideIcons300.receiptText,
                    onPressed: () => context.go(
                      Uri(
                        path: '/booking',
                        queryParameters: {'kode': kode},
                      ).toString(),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (c.needsReply)
                  const Pill(
                    'Perlu dibalas',
                    fg: AdminColors.warning,
                    bg: AdminColors.warningSoft,
                  )
                else
                  const Pill(
                    'Sudah dibalas',
                    fg: AdminColors.success,
                    bg: AdminColors.successSoft,
                  ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(20),
              itemCount: c.messages.length,
              itemBuilder: (context, i) => _Gelembung(p: c.messages[i]),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _template.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, i) => ActionChip(
                      label: Text(_template[i], style: AdminText.label),
                      onPressed: () => _ctrl.text = _template[i],
                      backgroundColor: AdminColors.subtle,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: AdminRadii.pillAll,
                      ),
                      tooltip: 'Pakai template ini',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _kirim(),
                        decoration: InputDecoration(
                          hintText: 'Balas ${c.userName}…',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Kirim',
                      onPressed: _kirim,
                      style: IconButton.styleFrom(
                        backgroundColor: AdminColors.ink,
                        foregroundColor: AdminColors.onInk,
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(LucideIcons300.sendHorizontal, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Gelembung extends StatelessWidget {
  const _Gelembung({required this.p});
  final SupportMessage p;

  @override
  Widget build(BuildContext context) {
    final admin = p.fromAdmin;
    return Align(
      alignment: admin ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: admin ? AdminColors.ink : AdminColors.subtle,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(admin ? 16 : 4),
              bottomRight: Radius.circular(admin ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: admin
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Text(
                p.body,
                style: AdminText.body.copyWith(
                  color: admin ? AdminColors.onInk : AdminColors.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${tanggalPendek(p.createdAt)} · ${jamMenit(p.createdAt)}',
                style: AdminText.caption.copyWith(
                  fontSize: 11,
                  color: admin ? AdminColors.barSoft : AdminColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
