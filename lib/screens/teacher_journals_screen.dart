import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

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

  Future<void> _deleteItem(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Jurnal?'),
        content: const Text('Jurnal yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final res = await _api.deleteTeacherJournal(id);
    if (!mounted) return;
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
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
              final ok = res['success'] == true;
              AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
              if (ok) _load();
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
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateDialog,
        backgroundColor: tokens.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(14),
              children: const [
                AppSkeletonCard(lines: 3),
                SizedBox(height: 10),
                AppSkeletonCard(lines: 3),
              ],
            )
          : _items.isEmpty
              ? AppEmptyState(
                  title: 'Belum Ada Jurnal',
                  message: 'Tekan tombol + untuk mencatat jurnal mengajar hari ini.',
                  icon: Icons.edit_note_rounded,
                  actionLabel: 'Tambah Jurnal',
                  onAction: _showCreateDialog,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: tokens.primary,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 80),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final j = _items[index] as Map<String, dynamic>;
                      final id = (j['id'] as num?)?.toInt();
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${j['subject'] ?? '-'} • ${j['class_name'] ?? '-'}',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: tokens.textPrimary),
                                  ),
                                ),
                                AppBadge('${j['date'] ?? ''}', variant: AppBadgeVariant.primary),
                                if (id != null)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(Icons.delete_outline_rounded, size: 18, color: tokens.danger),
                                    onPressed: () => _deleteItem(id),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              j['material']?.toString() ?? '-',
                              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Jam ${j['time_start'] ?? '-'}–${j['time_end'] ?? '-'}',
                              style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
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
