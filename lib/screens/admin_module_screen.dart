import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class AdminModuleScreen extends StatefulWidget {
  const AdminModuleScreen({super.key, required this.moduleKey, required this.title});

  final String moduleKey;
  final String title;

  @override
  State<AdminModuleScreen> createState() => _AdminModuleScreenState();
}

class _AdminModuleScreenState extends State<AdminModuleScreen> {
  final _api = ApiService();
  bool _loading = true;
  bool _saving = false;
  Map<String, dynamic> _data = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _endpoint => switch (widget.moduleKey) {
        'pengaturan-surat' => '/tata-usaha/pengaturan-surat',
        'delegasi-kpi' => '/admin/performance-evaluations/assignments',
        'persetujuan-kpi' => '/admin/performance-evaluations/approvals',
        'jadwal-piket' => '/admin/duty-schedules',
        'jadwal-khusus' => '/admin/special-schedules',
        'hari-libur' => '/admin/holidays',
        'master-habit' => '/admin/habits',
        'daftar-divisi' => '/admin/divisions',
        'settings' => '/admin/settings',
        'settings-hr' => '/admin/settings/hr',
        'login-logs' => '/admin/login-logs',
        'system-monitor' => '/admin/system-monitor',
        _ => '/admin/settings',
      };

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getJson(_endpoint);
    if (!mounted) return;
    final raw = res?['data'];
    setState(() {
      if (raw is Map) {
        _data = Map<String, dynamic>.from(raw);
      } else if (res != null) {
        _data = Map<String, dynamic>.from(res);
      } else {
        _data = const {};
      }
      _loading = false;
    });
  }

  Future<void> _runAction(Future<Map<String, dynamic>> Function() fn) async {
    setState(() => _saving = true);
    final res = await fn();
    if (!mounted) return;
    setState(() => _saving = false);
    AppToast.show(context, res['message']?.toString() ?? 'Berhasil', isError: res['success'] != true);
    if (res['success'] == true) _load();
  }

  List<Map<String, dynamic>> _findPrimaryList() {
    for (final key in const [
      'items',
      'data',
      'habits',
      'divisions',
      'holidays',
      'schedules',
      'specialSchedules',
      'dutySchedules',
      'assignments',
      'evaluations',
      'logs',
    ]) {
      final v = _data[key];
      if (v is List) return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  Future<void> _openQuickCreateDialog() async {
    final nameCtrl = TextEditingController();
    final extraCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tambah ${widget.title}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: widget.moduleKey == 'hari-libur' ? 'Nama Hari Libur' : 'Nama / Judul',
              ),
            ),
            if (widget.moduleKey == 'hari-libur' || widget.moduleKey == 'jadwal-khusus') ...[
              const SizedBox(height: 8),
              TextField(
                controller: extraCtrl,
                decoration: const InputDecoration(labelText: 'Tanggal (YYYY-MM-DD)'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    final name = nameCtrl.text.trim();
    final extra = extraCtrl.text.trim();
    final payload = switch (widget.moduleKey) {
      'daftar-divisi' => {'name': name},
      'hari-libur' => {'name': name, 'date': extra.isEmpty ? DateTime.now().toIso8601String().substring(0, 10) : extra},
      'master-habit' => {'nama_habit': name, 'skor_maksimal': 10, 'status_aktif': true},
      _ => {'name': name, 'title': name},
    };
    await _runAction(() => _api.postJson(_endpoint, payload));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final list = _findPrimaryList();
    final canCreate = const ['daftar-divisi', 'hari-libur', 'master-habit'].contains(widget.moduleKey);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (canCreate)
            IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: _saving ? null : _openQuickCreateDialog,
            ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: tokens.primary,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            if (widget.moduleKey == 'hari-libur') ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () => _runAction(() => _api.postJson('/admin/holidays/sync')),
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sinkron Nasional'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : () => _runAction(() => _api.postJson('/admin/holidays/sync-khgt')),
                    icon: const Icon(Icons.mosque_outlined, size: 18),
                    label: const Text('Sinkron KHGT'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (_loading) ...[
              const AppSkeletonCard(lines: 3),
              const SizedBox(height: 10),
              const AppSkeletonCard(lines: 3),
            ] else if (list.isNotEmpty) ...[
              for (final item in list) ...[
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              (item['name'] ??
                                      item['nama_habit'] ??
                                      item['title'] ??
                                      item['user']?['name'] ??
                                      item['email'] ??
                                      '#${item['id'] ?? '-'}')
                                  .toString(),
                              style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                            ),
                          ),
                          if (item['status'] != null)
                            AppBadge(item['status'].toString(), variant: AppBadgeVariant.primary),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (item['date'] ??
                                item['tanggal'] ??
                                item['period_label'] ??
                                item['ip_address'] ??
                                item['description'] ??
                                '')
                            .toString(),
                        style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                      ),
                      if (widget.moduleKey == 'persetujuan-kpi' && item['id'] != null) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton(
                              onPressed: _saving
                                  ? null
                                  : () => _runAction(() => _api.postJson(
                                      '/admin/performance-evaluations/${item['id']}/approve')),
                              child: const Text('Setujui'),
                            ),
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _runAction(() => _api.postJson(
                                      '/admin/performance-evaluations/${item['id']}/request-revision',
                                      {'revision_notes': 'Mohon tinjau ulang.'})),
                              child: const Text('Minta Revisi'),
                            ),
                          ],
                        ),
                      ] else if (widget.moduleKey == 'jadwal-khusus' && item['id'] != null) ...[
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => _runAction(() => _api.postJson(
                                  '/admin/special-schedules/${item['id']}/recalculate')),
                          child: const Text('Hitung Ulang'),
                        ),
                      ] else if (const ['daftar-divisi', 'hari-libur', 'jadwal-piket', 'delegasi-kpi']
                              .contains(widget.moduleKey) &&
                          item['id'] != null) ...[
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _saving
                                ? null
                                : () => _runAction(() => _api.deleteJson('$_endpoint/${item['id']}')),
                            child: Text('Hapus', style: TextStyle(color: tokens.danger)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ] else if (_data.isNotEmpty) ...[
              for (final entry in _data.entries) ...[
                if (entry.value is! List && entry.value is! Map)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(entry.key, style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
                          ),
                          Text('${entry.value}', style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary)),
                        ],
                      ),
                    ),
                  ),
              ],
            ] else ...[
              AppEmptyState(title: 'Data Kosong', message: 'Belum ada data pada ${widget.title}.', onAction: _load),
            ],
          ],
        ),
      ),
    );
  }
}
