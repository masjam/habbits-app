import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/dashboard_data.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_skeleton.dart';
import 'form_habit_screen.dart';
import 'kpi_screen.dart';
import 'presensi_screen.dart';
import 'vouchers_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _apiService = ApiService();
  bool _isLoading = true;
  DashboardData? _dashboardData;
  List<Habit> _habits = [];
  Map<int, HabitLog> _logs = {};
  Map<String, dynamic>? _presensiData;
  Map<String, dynamic>? _latestKpi;
  final String _todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final results = await Future.wait([
      _apiService.getDashboardData(),
      _apiService.getHabitForm(_todayDate),
      _apiService.getPresensi(),
      _apiService.getMyKpi(),
    ]);

    final dashboard = results[0] as DashboardData?;
    if (dashboard == null && mounted) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal mengambil data Dasbor. Pastikan koneksi aktif.';
      });
      return;
    }

    final formData = results[1] as Map<String, dynamic>?;
    final presensiRes = results[2] as Map<String, dynamic>?;
    final kpiRes = results[3] as Map<String, dynamic>?;
    final kpiList = (kpiRes?['data']?['evaluations'] as List?) ?? [];

    if (!mounted) return;
    setState(() {
      _dashboardData = dashboard;
      _presensiData = presensiRes?['data'] as Map<String, dynamic>?;
      _latestKpi = kpiList.isNotEmpty ? kpiList.first as Map<String, dynamic> : null;

      if (formData != null) {
        _habits = (formData['habits'] as List).map((e) => Habit.fromJson(e)).toList();
        final logsRaw = formData['logs'];
        _logs = {};
        if (logsRaw is Map) {
          logsRaw.forEach((key, value) {
            _logs[int.parse(key.toString())] = HabitLog.fromJson(value);
          });
        } else if (logsRaw is List) {
          for (final value in logsRaw) {
            final log = HabitLog.fromJson(value);
            _logs[log.habitId] = log;
          }
        }
      }
      _isLoading = false;
    });
  }

  Future<void> _openFormScreen() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const FormHabitScreen()),
    );
    if (result == true) _fetchData();
  }

  Future<void> _openPresensi() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PresensiScreen()),
    );
    _fetchData();
  }

  String _shortTime(dynamic t) {
    if (t == null) return '--:--';
    final s = t.toString();
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: tokens.bgBase,
        body: const Padding(
          padding: EdgeInsets.all(14),
          child: Column(
            children: [
              AppSkeletonCard(lines: 2),
              SizedBox(height: 10),
              AppSkeletonCard(lines: 3),
              SizedBox(height: 10),
              AppSkeletonCard(lines: 4),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null || _dashboardData == null) {
      return Scaffold(
        backgroundColor: tokens.bgBase,
        body: AppErrorState(
          message: _errorMessage ?? 'Gagal memuat data dasbor.',
          onRetry: _fetchData,
        ),
      );
    }

    final todayAtt = _presensiData?['todayAttendance'] as Map<String, dynamic>?;
    final attStats = (_presensiData?['stats'] as Map<String, dynamic>?) ?? {};
    final schedule = (_presensiData?['schedule'] as Map<String, dynamic>?) ?? {};

    final checkedIn = todayAtt?['time_in'] != null;
    final checkedOut = todayAtt?['time_out'] != null;
    final attBtnLabel = checkedIn && !checkedOut ? 'Check-Out' : (checkedIn ? 'Presensi' : 'Check-In');
    final attValue = !checkedIn
        ? 'Belum masuk'
        : (checkedOut
            ? '${_shortTime(todayAtt!['time_in'])}–${_shortTime(todayAtt['time_out'])}'
            : 'Masuk ${_shortTime(todayAtt!['time_in'])}');

    final hadirCount = ((attStats['total_hadir'] as num?)?.toInt() ?? 0) +
        ((attStats['total_terlambat'] as num?)?.toInt() ?? 0) +
        ((attStats['total_dinas_luar'] as num?)?.toInt() ?? 0);
    final terlambatCount = (attStats['total_terlambat'] as num?)?.toInt() ?? 0;
    final izinCount = (attStats['total_izin_sakit'] as num?)?.toInt() ?? 0;
    final dinasCount = (attStats['total_dinas_luar'] as num?)?.toInt() ?? 0;

    final habitDoneCount = _habits.where((h) {
      final log = _logs[h.id];
      return log != null && log.skorDiperoleh > 0;
    }).length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Compact Header + Quick Actions
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _presensiData?['serverDate']?.toString() ??
                              DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now()),
                          style: TextStyle(fontSize: 11, color: tokens.textMuted, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Halo, ${_dashboardData!.userName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tokens.textPrimary),
                        ),
                        Text(
                          'Jam kerja ${schedule['work_start'] ?? '07:00'}–${schedule['work_end'] ?? '15:00'}',
                          style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton(
                    onPressed: _openPresensi,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primary,
                      backgroundColor: tokens.bgSurface,
                      side: BorderSide(color: tokens.borderColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(attBtnLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: _openFormScreen,
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.add_task_rounded, size: 15),
                    label: const Text('Isi Habit', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                  ),
                ],
              ),
              if (_dashboardData!.isSedangHaid) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.pink.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.pink.withOpacity(0.3)),
                  ),
                  child: const Text(
                    'Mode Haid Aktif — Habit pengganti haid ditampilkan',
                    style: TextStyle(color: Colors.pink, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 10),

              // 2. Compact 2x2 KPI Summary
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _CompactStatTile(
                        tokens: tokens,
                        label: 'Presensi Hari Ini',
                        value: attValue,
                        subtext: checkedIn
                            ? (todayAtt?['status'] == 'terlambat' ? 'Terlambat' : 'Tercatat hadir')
                            : 'Silakan presensi',
                        accent: !checkedIn || todayAtt?['status'] == 'terlambat'
                            ? tokens.warning
                            : tokens.primary,
                        onTap: _openPresensi,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _CompactStatTile(
                        tokens: tokens,
                        label: 'Habit Hari Ini',
                        value: '${_dashboardData!.skorHariIni} / ${_dashboardData!.skorMaksimalHariIni}',
                        subtext: 'Streak ${_dashboardData!.currentStreak} hari',
                        accent: tokens.primary,
                        progress: _dashboardData!.skorMaksimalHariIni > 0
                            ? (_dashboardData!.skorHariIni / _dashboardData!.skorMaksimalHariIni).clamp(0.0, 1.0)
                            : 0.0,
                        onTap: _openFormScreen,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _CompactStatTile(
                        tokens: tokens,
                        label: 'Kehadiran Bulan Ini',
                        value: '$hadirCount hari',
                        subtext: '$terlambatCount telat · $izinCount izin',
                        accent: terlambatCount > 2 ? tokens.warning : tokens.primary,
                        onTap: _openPresensi,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _CompactStatTile(
                        tokens: tokens,
                        label: 'Rapor KPI Terbaru',
                        value: _latestKpi != null
                            ? ((_latestKpi!['final_score'] as num?)?.toDouble() ?? 0).toStringAsFixed(1)
                            : 'Belum ada',
                        subtext: _latestKpi != null ? '${_latestKpi!['predicate'] ?? '-'}' : 'Menunggu penilaian',
                        accent: _latestKpi != null ? tokens.primary : tokens.textMuted,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KpiScreen())),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 3. Segmented TabBar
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
                  labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  tabs: [
                    Tab(text: 'Habit ($habitDoneCount/${_habits.length})'),
                    const Tab(text: 'Grafik 30H'),
                    const Tab(text: 'Ringkasan'),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // 4. Tab Views (fills remaining 1-screen height without outer scroll)
              Expanded(
                child: TabBarView(
                  children: [
                    _buildHabitsTab(tokens),
                    _buildChartTab(tokens),
                    _buildSummaryTab(tokens, hadirCount, terlambatCount, izinCount, dinasCount),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHabitsTab(AppThemeTokens tokens) {
    if (_habits.isEmpty) {
      return AppEmptyState(
        title: 'Belum Ada Habit Aktif',
        message: 'Tidak ada daftar habit untuk hari ini.',
        icon: Icons.check_circle_outline_rounded,
        actionLabel: 'Muat Ulang',
        onAction: _fetchData,
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchData,
      color: tokens.primary,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 4),
        itemCount: _habits.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final habit = _habits[index];
          final log = _logs[habit.id];
          final isDone = log != null && log.skorDiperoleh > 0;

          return AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            onTap: _openFormScreen,
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isDone ? tokens.primary : tokens.bgCardSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isDone ? Icons.check_rounded : Icons.schedule_rounded,
                    size: 15,
                    color: isDone ? Colors.white : tokens.textMuted,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                          decoration: isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      if (habit.isPenggantiHaid)
                        const Text(
                          'Pengganti Haid',
                          style: TextStyle(color: Colors.pink, fontSize: 10.5, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppBadge(
                  isDone ? '+${log.skorDiperoleh} pts' : 'Belum',
                  variant: isDone ? AppBadgeVariant.primary : AppBadgeVariant.neutral,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChartTab(AppThemeTokens tokens) {
    final chartData = _dashboardData!.dailyChartData;
    if (chartData.isEmpty) {
      return const AppEmptyState(
        title: 'Belum Ada Data Grafik',
        message: 'Skor harian 30 hari terakhir akan tampil setelah Anda mengisi habit.',
        icon: Icons.show_chart_rounded,
      );
    }

    final scores = chartData.map((e) => (e['skor'] as num?)?.toDouble() ?? 0.0).toList();
    final avg = scores.isEmpty ? 0.0 : scores.reduce((a, b) => a + b) / scores.length;
    final maxScore = scores.isEmpty ? 0.0 : scores.reduce((a, b) => a > b ? a : b);

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Skor Harian (30 Hari)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.textPrimary),
              ),
              Row(
                children: [
                  AppBadge('Rata2: ${avg.toStringAsFixed(1)}', variant: AppBadgeVariant.primary),
                  const SizedBox(width: 6),
                  AppBadge('Maks: ${maxScore.toStringAsFixed(0)}', variant: AppBadgeVariant.neutral),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(color: tokens.borderSubtle, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (v, _) => Text(
                        v.toInt().toString(),
                        style: TextStyle(fontSize: 9.5, color: tokens.textMuted),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 20,
                      getTitlesWidget: (value, _) {
                        final index = value.toInt();
                        if (index < 0 || index >= chartData.length) return const SizedBox();
                        if (index % 7 != 0 && index != chartData.length - 1) return const SizedBox();
                        final dateStr = chartData[index]['tanggal'];
                        if (dateStr == null) return const SizedBox();
                        final date = DateTime.tryParse(dateStr.toString());
                        if (date == null) return const SizedBox();
                        return Text(DateFormat('d/M').format(date), style: TextStyle(fontSize: 9.5, color: tokens.textMuted));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: chartData
                        .asMap()
                        .entries
                        .map((e) => FlSpot(e.key.toDouble(), (e.value['skor'] as num).toDouble()))
                        .toList(),
                    isCurved: true,
                    color: tokens.primary,
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: true, color: tokens.primary.withOpacity(0.14)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTab(
    AppThemeTokens tokens,
    int hadirCount,
    int terlambatCount,
    int izinCount,
    int dinasCount,
  ) {
    final targetProgress = (_dashboardData!.targetSkorMinimal > 0
            ? (_dashboardData!.skorBulanIni / _dashboardData!.targetSkorMinimal)
            : 0.0)
        .clamp(0.0, 1.0);
    final announcement = _dashboardData!.announcement;
    final missed = _dashboardData!.missedDates;
    final vouchers = _dashboardData!.activeVouchers;
    final roleKey = _dashboardData!.roleKey;
    final roleSection = _dashboardData!.roleDashboard[roleKey] ??
        (_dashboardData!.roleDashboard['admin'] as Map<String, dynamic>?);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        if (announcement != null && announcement.isNotEmpty) ...[
          AppCard(
            color: tokens.bgSurface2,
            borderColor: tokens.borderColor,
            padding: const EdgeInsets.all(11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.campaign_outlined, size: 18, color: tokens.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    announcement,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: tokens.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (missed.isNotEmpty) ...[
          AppCard(
            color: tokens.warning.withOpacity(0.1),
            borderColor: tokens.warning.withOpacity(0.35),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            onTap: _openFormScreen,
            child: Row(
              children: [
                Icon(Icons.event_busy_outlined, size: 17, color: tokens.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${missed.length} tanggal habit belum diisi (${missed.take(2).join(', ')}${missed.length > 2 ? ', ...' : ''})',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: tokens.textPrimary),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: tokens.warning),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        AppCard(
          color: tokens.primarySoft,
          borderColor: tokens.borderColor,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Target Bulanan Instansi',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.primary)),
                  Text('${_dashboardData!.targetBulanan.toStringAsFixed(0)}%',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: tokens.primary)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${_dashboardData!.skorBulanIni} / ${_dashboardData!.targetSkorMinimal} poin tercapai (${(targetProgress * 100).toStringAsFixed(0)}%)',
                style: TextStyle(color: tokens.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: targetProgress,
                backgroundColor: tokens.bgSurface,
                valueColor: AlwaysStoppedAnimation<Color>(tokens.primary),
                minHeight: 7,
                borderRadius: BorderRadius.circular(10),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Detail Presensi Bulan Ini',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.textPrimary)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _MiniMetric(label: 'Hadir', value: '$hadirCount', color: tokens.primary)),
                  Expanded(child: _MiniMetric(label: 'Terlambat', value: '$terlambatCount', color: tokens.warning)),
                  Expanded(child: _MiniMetric(label: 'Izin/Sakit', value: '$izinCount', color: tokens.textSecondary)),
                  Expanded(child: _MiniMetric(label: 'Dinas', value: '$dinasCount', color: tokens.primary)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KpiScreen())),
                child: Row(
                  children: [
                    Icon(Icons.insights_rounded, size: 17, color: tokens.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Rapor KPI',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: tokens.textPrimary)),
                          Text(
                            _latestKpi != null
                                ? '${((_latestKpi!['final_score'] as num?)?.toDouble() ?? 0).toStringAsFixed(1)} · ${_latestKpi!['predicate'] ?? '-'}'
                                : 'Belum ada',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VouchersScreen())),
                child: Row(
                  children: [
                    Icon(Icons.confirmation_number_outlined, size: 17, color: tokens.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Voucher Aktif',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: tokens.textPrimary)),
                          Text(
                            '${vouchers.length} tersedia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (roleKey != 'user' && roleSection is Map<String, dynamic>) ...[
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                Icon(Icons.admin_panel_settings_outlined, size: 18, color: tokens.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ringkasan Role (${roleKey.toUpperCase()}): ${roleSection.keys.take(3).join(' · ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: tokens.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CompactStatTile extends StatelessWidget {
  const _CompactStatTile({
    required this.tokens,
    required this.label,
    required this.value,
    required this.subtext,
    required this.accent,
    this.progress,
    this.onTap,
  });

  final AppThemeTokens tokens;
  final String label;
  final String value;
  final String subtext;
  final Color accent;
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tokens.textMuted),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: accent),
          ),
          if (progress != null) ...[
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: tokens.bgSurface2,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
              minHeight: 4,
              borderRadius: BorderRadius.circular(8),
            ),
          ],
          const SizedBox(height: 3),
          Text(
            subtext,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: tokens.textSecondary)),
      ],
    );
  }
}
