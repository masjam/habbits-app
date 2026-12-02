import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class QuranSessionsScreen extends StatefulWidget {
  const QuranSessionsScreen({super.key});

  @override
  State<QuranSessionsScreen> createState() => _QuranSessionsScreenState();
}

class _QuranSessionsScreenState extends State<QuranSessionsScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _sessions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getQuranTodaySessions();
    if (!mounted) return;
    setState(() {
      _sessions = (res?['sessions'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _showTandaiDialog(String action) async {
    final surahNoCtrl = TextEditingController(text: '1');
    final surahNamaCtrl = TextEditingController(text: 'Al-Fatihah');
    final ayatCtrl = TextEditingController(text: '1');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(action == 'mulai' ? 'Tandai Mulai Baca' : 'Tandai Selesai Baca'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: surahNoCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Nomor Surat (1-114)'),
            ),
            const SizedBox(height: 10),
            TextField(controller: surahNamaCtrl, decoration: const InputDecoration(labelText: 'Nama Surat')),
            const SizedBox(height: 10),
            TextField(
              controller: ayatCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Nomor Ayat'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final res = await _api.tandaiBacaQuran(
                action: action,
                surahNomor: int.tryParse(surahNoCtrl.text) ?? 1,
                surahNama: surahNamaCtrl.text.trim(),
                ayatNomor: int.tryParse(ayatCtrl.text) ?? 1,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
              if (res['success'] == true) _load();
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSession(String sesiId) async {
    final res = await _api.hapusSesiQuran(sesiId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
    if (res['success'] == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Al-Qur\'an & Sesi Tilawah')),
      body: RefreshIndicator(
        onRefresh: _load,
        color: tokens.primary,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showTandaiDialog('mulai'),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Mulai Baca'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showTandaiDialog('selesai'),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Selesai Baca'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Sesi Hari Ini', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: tokens.textPrimary)),
            const SizedBox(height: 8),
            if (_loading)
              Center(child: Padding(padding: const EdgeInsets.all(24), child: CircularProgressIndicator(color: tokens.primary)))
            else if (_sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text('Belum ada sesi baca hari ini.', style: TextStyle(color: tokens.textMuted))),
              )
            else
              ..._sessions.map((s) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: ListTile(
                      title: Text(
                        '${s['surat_awal'] ?? '-'} (${s['ayat_awal'] ?? '-'}) → ${s['surat_akhir'] ?? 'Berjalan'} ${s['ayat_akhir'] != null ? '(${s['ayat_akhir']})' : ''}',
                        style: TextStyle(fontWeight: FontWeight.w600, color: tokens.textPrimary),
                      ),
                      subtitle: Text(
                        'Jam: ${s['jam_mulai'] ?? '-'} - ${s['jam_selesai'] ?? 'Aktif'} • Durasi: ${s['durasi'] ?? '-'} mnt',
                        style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _deleteSession(s['id'].toString()),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
