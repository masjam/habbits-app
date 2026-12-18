import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key, this.manageMode = false});

  final bool manageMode;

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  final _api = ApiService();
  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _agendas = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final path = widget.manageMode ? '/admin/agendas' : '/agendas';
    final res = await _api.getJson(path);
    if (!mounted) return;
    final data = res?['data'];
    List raw = const [];
    if (data is List) {
      raw = data;
    } else if (data is Map) {
      raw = (data['agendas'] as List?) ?? (data['items'] as List?) ?? (data['data'] as List?) ?? const [];
    }
    setState(() {
      _agendas = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      _loading = false;
    });
  }

  Future<void> _runAction(Future<Map<String, dynamic>> Function() fn) async {
    setState(() => _saving = true);
    final res = await fn();
    if (!mounted) return;
    setState(() => _saving = false);
    AppToast.show(context, res['message']?.toString() ?? 'Selesai', isError: res['success'] != true);
    if (res['success'] == true) _load();
  }

  Future<void> _openCreateDialog() async {
    final titleCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final startCtrl = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Agenda Baru'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul Agenda')),
              const SizedBox(height: 10),
              TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Tanggal (YYYY-MM-DD)')),
              const SizedBox(height: 10),
              TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Lokasi')),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await _runAction(() => _api.postJson('/admin/agendas', {
            'title': titleCtrl.text.trim(),
            'start_date': startCtrl.text.trim(),
            'location': locCtrl.text.trim(),
            'description': descCtrl.text.trim(),
          }));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(
        title: Text(widget.manageMode ? 'Kelola Agenda Sekolah' : 'Kalender Agenda'),
        actions: [
          if (widget.manageMode)
            IconButton(
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Tambah Agenda',
              onPressed: _saving ? null : _openCreateDialog,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: tokens.primary,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (_loading) ...[
              const AppSkeletonCard(lines: 3),
              const SizedBox(height: 10),
              const AppSkeletonCard(lines: 3),
            ] else if (_agendas.isEmpty) ...[
              AppEmptyState(
                title: 'Belum Ada Agenda',
                message: 'Tidak ada agenda terjadwal saat ini.',
                actionLabel: 'Muat Ulang',
                onAction: _load,
              ),
            ] else ...[
              for (final a in _agendas) ...[
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              (a['title'] ?? a['judul'] ?? '-').toString(),
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tokens.textPrimary),
                            ),
                          ),
                          if (a['status'] != null)
                            AppBadge(
                              a['status'].toString(),
                              variant: a['status'] == 'published' ? AppBadgeVariant.success : AppBadgeVariant.warning,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tanggal: ${a['start_date'] ?? a['tanggal'] ?? '-'}'
                        '${a['location'] != null && a['location'].toString().isNotEmpty ? ' • ${a['location']}' : ''}',
                        style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                      ),
                      if (a['description'] != null && a['description'].toString().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          a['description'].toString(),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                        ),
                      ],
                      if (widget.manageMode && a['id'] != null) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _runAction(() => _api.postJson('/admin/agendas/${a['id']}/publish')),
                              child: const Text('Publish'),
                            ),
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _runAction(() => _api.postJson('/admin/agendas/${a['id']}/cancel')),
                              child: const Text('Batalkan'),
                            ),
                            TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => _runAction(() => _api.deleteJson('/admin/agendas/${a['id']}')),
                              child: Text('Hapus', style: TextStyle(color: tokens.danger)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
