import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class NotulenScreen extends StatefulWidget {
  const NotulenScreen({super.key});

  @override
  State<NotulenScreen> createState() => _NotulenScreenState();
}

class _NotulenScreenState extends State<NotulenScreen> {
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
    final res = await _api.getNotulen();
    if (!mounted) return;
    setState(() {
      _items = (res?['data']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _markHadir(int id) async {
    final res = await _api.markNotulenHadir(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res['message'] ?? ''),
        backgroundColor: res['success'] == true ? AppThemeTokens.of(context).primary : Colors.red,
      ),
    );
    if (res['success'] == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Notulen Rapat')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _items.isEmpty
              ? Center(child: Text('Belum ada notulen rapat.', style: TextStyle(color: tokens.textMuted)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final n = _items[index] as Map<String, dynamic>;
                      final approved = n['is_approved'] == true;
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
                                    n['judul_rapat']?.toString() ?? '-',
                                    style: TextStyle(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                                  ),
                                ),
                                Chip(label: Text(approved ? 'Disetujui' : 'Draft')),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${n['jenis_rapat'] ?? '-'} • ${n['lokasi'] ?? '-'}',
                              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () => _markHadir(n['id'] as int),
                                icon: const Icon(Icons.how_to_reg_outlined, size: 17),
                                label: const Text('Tandai Hadir'),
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
