import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class DisposisiScreen extends StatefulWidget {
  const DisposisiScreen({super.key});

  @override
  State<DisposisiScreen> createState() => _DisposisiScreenState();
}

class _DisposisiScreenState extends State<DisposisiScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getDisposisi();
    if (!mounted) return;
    setState(() {
      _items = (res?['data']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _updateStatus(int id, String currentStatus) async {
    String selected = currentStatus;
    final catatanCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Update Status Disposisi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selected,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'menunggu', child: Text('Menunggu')),
                  DropdownMenuItem(value: 'dibaca', child: Text('Dibaca')),
                  DropdownMenuItem(value: 'dikerjakan', child: Text('Dikerjakan')),
                  DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => selected = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: catatanCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Catatan Penyelesaian (Opsional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final res = await _api.updateDisposisiStatus(id, selected, catatan: catatanCtrl.text.trim());
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'] ?? '')));
                if (res['success'] == true) _load();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Disposisi Surat')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _items.isEmpty
              ? Center(child: Text('Belum ada disposisi.', style: TextStyle(color: tokens.textMuted)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final d = _items[index] as Map<String, dynamic>;
                      final surat = d['surat_masuk'] as Map<String, dynamic>?;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    surat?['perihal']?.toString() ?? 'Disposisi #${d['id']}',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                                  ),
                                ),
                                Chip(label: Text(d['status']?.toString() ?? '-')),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Instruksi: ${d['instruksi'] ?? '-'}',
                                style: TextStyle(fontSize: 13, color: tokens.textSecondary)),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton(
                                onPressed: () => _updateStatus(d['id'] as int, d['status']?.toString() ?? 'menunggu'),
                                child: const Text('Update Status'),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
