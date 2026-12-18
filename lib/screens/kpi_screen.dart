import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';

class KpiScreen extends StatefulWidget {
  const KpiScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<KpiScreen> createState() => _KpiScreenState();
}

class _KpiScreenState extends State<KpiScreen> {
  final _api = ApiService();
  bool _loading = true;
  List<dynamic> _evaluations = [];
  List<dynamic> _assignments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _api.getMyKpi(),
      _api.getAssignedKpi(),
    ]);
    if (!mounted) return;
    final myRes = results[0];
    final assignedRes = results[1];
    final assignedData = assignedRes?['data'];

    setState(() {
      _evaluations = (myRes?['data']?['evaluations'] as List?) ?? [];
      _assignments = assignedData is Map
          ? ((assignedData['assignments'] as List?) ?? (assignedData['data'] as List?) ?? [])
          : (assignedData is List ? assignedData : []);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        appBar: AppBar(
          title: const Text('Penilaian Kinerja (KPI)'),
          bottom: TabBar(
            labelColor: tokens.primary,
            unselectedLabelColor: tokens.textSecondary,
            indicatorColor: tokens.primary,
            tabs: [
              Tab(text: 'Rapor Saya (${_evaluations.length})'),
              Tab(text: 'Tugas Penilaian (${_assignments.length})'),
            ],
          ),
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
            : TabBarView(
                children: [
                  _buildMyKpi(tokens),
                  _buildAssignedKpi(tokens),
                ],
              ),
      ),
    );
  }

  Widget _buildMyKpi(AppThemeTokens tokens) {
    if (_evaluations.isEmpty) {
      return AppEmptyState(
        title: 'Belum Ada Rapor KPI',
        message: 'Belum ada hasil KPI yang dipublikasikan.',
        icon: Icons.insights_rounded,
        actionLabel: 'Muat Ulang',
        onAction: _load,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: tokens.primary,
      child: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: _evaluations.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final e = _evaluations[index] as Map<String, dynamic>;
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        e['period_display']?.toString() ?? '-',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: tokens.textPrimary),
                      ),
                    ),
                    AppBadge('${e['final_score'] ?? 0} (${e['predicate'] ?? '-'})', variant: AppBadgeVariant.primary),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Penilai: ${e['evaluator_name'] ?? '-'}',
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary)),
                if (e['notes'] != null && e['notes'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(e['notes'].toString(), style: TextStyle(fontSize: 12, color: tokens.textMuted)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAssignedKpi(AppThemeTokens tokens) {
    if (_assignments.isEmpty) {
      return AppEmptyState(
        title: 'Tidak Ada Tugas Penilaian',
        message: 'Anda belum memiliki delegasi penilaian KPI rekan.',
        icon: Icons.assignment_turned_in_outlined,
        actionLabel: 'Muat Ulang',
        onAction: _load,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: tokens.primary,
      child: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: _assignments.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final a = _assignments[index] as Map<String, dynamic>;
          final status = (a['status'] ?? 'pending').toString();
          final done = status == 'submitted' || status == 'published';
          final targetName = a['target_user']?['name'] ?? a['user_name'] ?? a['name'] ?? '-';
          return AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(targetName.toString(),
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: tokens.textPrimary)),
                      const SizedBox(height: 2),
                      Text(
                        '${a['period_label'] ?? a['period'] ?? '-'}',
                        style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
                AppBadge(
                  done ? 'Selesai' : 'Menunggu',
                  variant: done ? AppBadgeVariant.success : AppBadgeVariant.warning,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
