import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';

class NotulenScreen extends StatefulWidget {
  const NotulenScreen({super.key});

  @override
  State<NotulenScreen> createState() => _NotulenScreenState();
}

class _NotulenScreenState extends State<NotulenScreen> {
  final _api = ApiService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _api.getNotulen(search: _searchCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _items = (res?['data']?['data'] as List?) ?? [];
      _loading = false;
    });
  }

  Future<void> _markHadir(int id) async {
    final res = await _api.markNotulenHadir(id);
    if (!mounted) return;
    final ok = res['success'] == true;
    AppToast.show(context, (res['message'] ?? '').toString(), isSuccess: ok, isError: !ok);
    if (ok) _load();
  }

  Future<void> _showDetail(int id) async {
    final tokens = AppThemeTokens.of(context);
    final res = await _api.getNotulenDetail(id);
    if (!mounted) return;
    final detail = res?['data'] as Map<String, dynamic>?;
    if (detail == null) {
      AppToast.show(context, 'Gagal memuat detail notulen.', isError: true);
      return;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  detail['judul_rapat']?.toString() ?? '-',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  '${detail['jenis_rapat'] ?? '-'} • ${detail['lokasi'] ?? '-'} • ${detail['tanggal_rapat'] ?? detail['date'] ?? '-'}',
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
                const Divider(height: 20),
                if (detail['agenda'] != null) ...[
                  Text('Agenda', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: tokens.textPrimary)),
                  const SizedBox(height: 4),
                  Text(detail['agenda'].toString(), style: TextStyle(fontSize: 12.5, color: tokens.textSecondary)),
                  const SizedBox(height: 12),
                ],
                if (detail['hasil_rapat'] != null || detail['kesimpulan'] != null) ...[
                  Text('Hasil / Keputusan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: tokens.textPrimary)),
                  const SizedBox(height: 4),
                  Text(
                    (detail['hasil_rapat'] ?? detail['kesimpulan']).toString(),
                    style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('Notulen Rapat')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Cari notulen rapat...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  onPressed: _load,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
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
                        title: 'Belum Ada Notulen',
                        message: 'Belum ada notulen rapat yang tersedia.',
                        icon: Icons.groups_outlined,
                        actionLabel: 'Muat Ulang',
                        onAction: _load,
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        color: tokens.primary,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: _items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final n = _items[index] as Map<String, dynamic>;
                            final approved = n['is_approved'] == true;
                            final id = (n['id'] as num?)?.toInt();
                            return AppCard(
                              onTap: id != null ? () => _showDetail(id) : null,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n['judul_rapat']?.toString() ?? '-',
                                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: tokens.textPrimary),
                                        ),
                                      ),
                                      AppBadge(
                                        approved ? 'Disetujui' : 'Draft',
                                        variant: approved ? AppBadgeVariant.success : AppBadgeVariant.neutral,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${n['jenis_rapat'] ?? '-'} • ${n['lokasi'] ?? '-'}',
                                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                                  ),
                                  if (id != null) ...[
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: OutlinedButton.icon(
                                        onPressed: () => _markHadir(id),
                                        icon: const Icon(Icons.how_to_reg_outlined, size: 16),
                                        label: const Text('Tandai Hadir', style: TextStyle(fontSize: 12)),
                                      ),
                                    ),
                                  ],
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
