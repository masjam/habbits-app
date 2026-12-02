import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class KajianScreen extends StatefulWidget {
  const KajianScreen({super.key});

  @override
  State<KajianScreen> createState() => _KajianScreenState();
}

class _KajianScreenState extends State<KajianScreen> {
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
    final res = await _api.getKajian();
    if (!mounted) return;
    setState(() {
      _items = (res?['data']?['catatan'] as List?) ?? [];
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Catatan Kajian & Bacaan')),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _items.isEmpty
              ? Center(child: Text('Belum ada catatan kajian bulan ini.', style: TextStyle(color: tokens.textMuted)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final log = _items[index] as Map<String, dynamic>;
                      final details = (log['details'] is Map) ? log['details'] as Map<String, dynamic> : <String, dynamic>{};
                      final habitName = log['habit']?['nama_habit']?.toString() ?? 'Kajian';
                      final isi = (details['isi'] ?? details['catatan'] ?? '').toString();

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
                                Text(habitName, style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary)),
                                Text(log['tanggal']?.toString() ?? '', style: TextStyle(fontSize: 12, color: tokens.textMuted)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(isi, style: TextStyle(fontSize: 13.5, color: tokens.textPrimary)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
