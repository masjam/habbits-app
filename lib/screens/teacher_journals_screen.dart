import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class TeacherJournalsScreen extends StatefulWidget {
  const TeacherJournalsScreen({super.key});

  @override
  State<TeacherJournalsScreen> createState() => _TeacherJournalsScreenState();
}

class _TeacherJournalsScreenState extends State<TeacherJournalsScreen> {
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
    final res = await _api.getTeacherJournals();
    if (!mounted) return;
    setState(() {
      _items = (res?['data']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _showCreateDialog() async {
    final classCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    final materialCtrl = TextEditingController();
    final startCtrl = TextEditingController(text: '07:00');
    final endCtrl = TextEditingController(text: '08:30');
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Jurnal Guru'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: classCtrl, decoration: const InputDecoration(labelText: 'Kelas')),
              const SizedBox(height: 10),
              TextField(controller: subjectCtrl, decoration: const InputDecoration(labelText: 'Mata Pelajaran')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Mulai (HH:mm)'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'Selesai (HH:mm)'))),
                ],
              ),
              const SizedBox(height: 10),
              TextField(controller: materialCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Materi Pembelajaran')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final res = await _api.createTeacherJournal({
                'date': dateStr,
                'class_name': classCtrl.text.trim(),
                'subject': subjectCtrl.text.trim(),
                'time_start': startCtrl.text.trim(),
                'time_end': endCtrl.text.trim(),
                'material': materialCtrl.text.trim(),
              });
              if (res['success'] == true && ctx.mounted) Navigator.pop(ctx);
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

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Jurnal Harian Guru')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateDialog,
        backgroundColor: tokens.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Isi Jurnal'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _items.isEmpty
              ? Center(child: Text('Belum ada jurnal.', style: TextStyle(color: tokens.textMuted)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final j = _items[index] as Map<String, dynamic>;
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
                                Text(
                                  '${j['subject'] ?? '-'} • ${j['class_name'] ?? '-'}',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary),
                                ),
                                Text(j['date']?.toString() ?? '', style: TextStyle(fontSize: 12, color: tokens.textMuted)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(j['material']?.toString() ?? '-', style: TextStyle(color: tokens.textPrimary)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
