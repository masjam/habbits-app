import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  late DateTime _selectedMonth;
  List<dynamic> _habitHistory = [];
  List<dynamic> _presensiHistory = [];
  Map<String, dynamic> _presensiStats = {};
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month, 1);
    _fetchAll();
  }

  String get _monthParam => DateFormat('yyyy-MM').format(_selectedMonth);

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _selectedMonth.year == now.year && _selectedMonth.month == now.month;
  }

  Future<void> _fetchAll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _apiService.getHistory(month: _monthParam),
        _apiService.getPresensi(month: _monthParam),
      ]);
      if (!mounted) return;
      final habitList = results[0] as List<dynamic>;
      final presensiRes = results[1] as Map<String, dynamic>?;
      final presensiData = (presensiRes?['data'] as Map<String, dynamic>?) ?? {};

      setState(() {
        _habitHistory = habitList;
        _presensiHistory = (presensiData['monthlyAttendances'] as List?) ?? [];
        _presensiStats = (presensiData['stats'] as Map<String, dynamic>?) ?? {};
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat riwayat: $e';
        _isLoading = false;
      });
    }
  }

  void _changeMonth(int delta) {
    final next = DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
    final now = DateTime.now();
    final currentMonthStart = DateTime(now.year, now.month, 1);
    if (next.isAfter(currentMonthStart)) return;
    setState(() => _selectedMonth = next);
    _fetchAll();
  }

  Future<void> _pickMonth() async {
    final now = DateTime.now();
    final months = List.generate(12, (i) => DateTime(now.year, now.month - i, 1));
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: months.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final m = months[i];
            final isSelected = m.year == _selectedMonth.year && m.month == _selectedMonth.month;
            return ListTile(
              dense: true,
              title: Text(
                DateFormat('MMMM yyyy', 'id_ID').format(m),
                style: TextStyle(fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500),
              ),
              trailing: isSelected ? const Icon(Icons.check_rounded, size: 18) : null,
              onTap: () => Navigator.pop(ctx, m),
            );
          },
        ),
      ),
    );
    if (picked != null && picked != _selectedMonth) {
      setState(() => _selectedMonth = picked);
      _fetchAll();
    }
  }

  String _formatDate(String dateStr) {
    try {
      return DateFormat('EEE, d MMM yyyy', 'id_ID').format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }

  String _shortTime(dynamic t) {
    if (t == null) return '--:--';
    final s = t.toString();
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  (String, AppBadgeVariant) _statusBadge(String? status) => switch (status) {
        'hadir' => ('Hadir', AppBadgeVariant.success),
        'terlambat' => ('Telat', AppBadgeVariant.warning),
        'dinas_luar' => ('Dinas', AppBadgeVariant.info),
        'izin' => ('Izin', AppBadgeVariant.neutral),
        'sakit' => ('Sakit', AppBadgeVariant.danger),
        _ => (status ?? '-', AppBadgeVariant.neutral),
      };

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Column(
            children: [
              // Filter Bulan
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(Icons.chevron_left_rounded, color: tokens.textPrimary),
                      onPressed: () => _changeMonth(-1),
                      tooltip: 'Bulan sebelumnya',
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _pickMonth,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.calendar_month_outlined, size: 15, color: tokens.primary),
                              const SizedBox(width: 6),
                              Text(
                                DateFormat('MMMM yyyy', 'id_ID').format(_selectedMonth),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(Icons.arrow_drop_down_rounded, size: 18, color: tokens.textMuted),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: _isCurrentMonth ? tokens.textMuted.withOpacity(0.35) : tokens.textPrimary,
                      ),
                      onPressed: _isCurrentMonth ? null : () => _changeMonth(1),
                      tooltip: 'Bulan berikutnya',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // 2 Tab: Habit & Presensi
              Container(
                height: 36,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: tokens.bgCardSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: TabBar(
                  indicator: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: tokens.primary,
                  unselectedLabelColor: tokens.textSecondary,
                  labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  tabs: [
                    Tab(text: 'Riwayat Habit (${_habitHistory.length})'),
                    Tab(text: 'Riwayat Presensi (${_presensiHistory.length})'),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: _isLoading
                    ? const Column(
                        children: [
                          AppSkeletonCard(lines: 3),
                          SizedBox(height: 10),
                          AppSkeletonCard(lines: 3),
                        ],
                      )
                    : _errorMessage != null
                        ? AppErrorState(message: _errorMessage!, onRetry: _fetchAll)
                        : TabBarView(
                            children: [
                              _buildHabitTab(tokens),
                              _buildPresensiTab(tokens),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHabitTab(AppThemeTokens tokens) {
    if (_habitHistory.isEmpty) {
      return AppEmptyState(
        title: 'Belum Ada Riwayat Habit',
        message: 'Tidak ada catatan habit untuk bulan ${DateFormat('MMMM yyyy', 'id_ID').format(_selectedMonth)}.',
        icon: Icons.fact_check_outlined,
        actionLabel: 'Muat Ulang',
        onAction: _fetchAll,
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchAll,
      color: tokens.primary,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: tokens.bgCardSubtle,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tanggal',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: tokens.textSecondary),
                        ),
                      ),
                      Text(
                        'Skor',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                for (var i = 0; i < _habitHistory.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: tokens.borderSubtle),
                  Builder(
                    builder: (_) {
                      final item = _habitHistory[i];
                      final dateStr = (item['tanggal'] ?? '').toString();
                      final totalScore = item['total_skor'] ?? 0;

                      return InkWell(
                        onTap: () => _showHistoryDetail(dateStr),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today_outlined, size: 14, color: tokens.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _formatDate(dateStr),
                                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: tokens.textPrimary),
                                ),
                              ),
                              AppBadge('$totalScore', variant: AppBadgeVariant.primary),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right_rounded, size: 16, color: tokens.textMuted),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresensiTab(AppThemeTokens tokens) {
    final hadir = (_presensiStats['total_hadir'] as num?)?.toInt() ?? 0;
    final telat = (_presensiStats['total_terlambat'] as num?)?.toInt() ?? 0;
    final izin = (_presensiStats['total_izin_sakit'] as num?)?.toInt() ?? 0;
    final dinas = (_presensiStats['total_dinas_luar'] as num?)?.toInt() ?? 0;

    if (_presensiHistory.isEmpty) {
      return AppEmptyState(
        title: 'Belum Ada Riwayat Presensi',
        message: 'Tidak ada data presensi untuk bulan ${DateFormat('MMMM yyyy', 'id_ID').format(_selectedMonth)}.',
        icon: Icons.fingerprint_rounded,
        actionLabel: 'Muat Ulang',
        onAction: _fetchAll,
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchAll,
      color: tokens.primary,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Expanded(child: _MiniStat(label: 'Hadir', value: '$hadir', color: tokens.success)),
                Expanded(child: _MiniStat(label: 'Telat', value: '$telat', color: tokens.warning)),
                Expanded(child: _MiniStat(label: 'Izin', value: '$izin', color: tokens.textSecondary)),
                Expanded(child: _MiniStat(label: 'Dinas', value: '$dinas', color: tokens.primary)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: tokens.bgCardSubtle,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Tanggal & Jam',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: tokens.textSecondary),
                        ),
                      ),
                      Text(
                        'Status',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: tokens.borderSubtle),
                for (var i = 0; i < _presensiHistory.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: tokens.borderSubtle),
                  Builder(
                    builder: (_) {
                      final item = _presensiHistory[i] as Map<String, dynamic>;
                      final dateStr = (item['date'] ?? '').toString();
                      final timeIn = _shortTime(item['time_in']);
                      final timeOut = _shortTime(item['time_out']);
                      final (label, variant) = _statusBadge(item['status']?.toString());

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _formatDate(dateStr),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Masuk $timeIn · Pulang $timeOut',
                                    style: TextStyle(fontSize: 11, color: tokens.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            AppBadge(label, variant: variant),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showHistoryDetail(String date) {
    final tokens = AppThemeTokens.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, _) => HistoryDetailSheet(date: date),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: TextStyle(fontSize: 10.5, color: tokens.textSecondary)),
      ],
    );
  }
}

class HistoryDetailSheet extends StatefulWidget {
  final String date;
  const HistoryDetailSheet({super.key, required this.date});

  @override
  State<HistoryDetailSheet> createState() => _HistoryDetailSheetState();
}

class _HistoryDetailSheetState extends State<HistoryDetailSheet> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<dynamic> _details = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final data = await _apiService.getHistoryDetail(widget.date);
    if (!mounted) return;
    if (data != null) {
      setState(() {
        _details = data['details'] ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = 'Gagal memuat detail riwayat';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: tokens.primary));
    }

    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)));
    }

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Detail Tanggal ${widget.date}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tokens.textPrimary),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Divider(color: tokens.borderSubtle),
          Expanded(
            child: ListView.separated(
              itemCount: _details.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: tokens.borderSubtle),
              itemBuilder: (context, index) {
                final item = _details[index];
                final isDone = item['is_done'] == true;
                return ListTile(
                  dense: true,
                  leading: Icon(
                    isDone ? Icons.check_circle : Icons.cancel_outlined,
                    size: 18,
                    color: isDone ? tokens.primary : tokens.textMuted,
                  ),
                  title: Text(
                    item['nama_habit'] ?? '',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tokens.textPrimary),
                  ),
                  subtitle: item['nilai_input'] != null
                      ? Text('${item['nilai_input']} ${item['satuan'] ?? ''}', style: TextStyle(fontSize: 11.5, color: tokens.textSecondary))
                      : null,
                  trailing: Text(
                    '${item['skor_diperoleh']}/${item['skor_maksimal']}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: isDone ? tokens.primary : tokens.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
