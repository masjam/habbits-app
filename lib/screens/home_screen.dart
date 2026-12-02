import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/dashboard_data.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'form_habit_screen.dart';
import 'kpi_screen.dart';
import 'presensi_screen.dart';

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
        _errorMessage = 'Gagal mengambil data Dasbor. Pastikan koneksi internet aktif.';
      });
      return;
    }

    final formData = results[1] as Map<String, dynamic>?;
    final presensiRes = results[2] as Map<String, dynamic>?;
    final kpiRes = results[3] as Map<String, dynamic>?;
    final kpiList = (kpiRes?['data']?['evaluations'] as List?) ?? [];

    if (mounted) {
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
    final todayAtt = _presensiData?['todayAttendance'] as Map<String, dynamic>?;
    final attStats = (_presensiData?['stats'] as Map<String, dynamic>?) ?? {};
    final schedule = (_presensiData?['schedule'] as Map<String, dynamic>?) ?? {};

    final checkedIn = todayAtt?['time_in'] != null;
    final checkedOut = todayAtt?['time_out'] != null;
    final attBtnLabel = checkedIn && !checkedOut ? 'Check-Out' : (checkedIn ? 'Presensiku' : 'Check-In');
    final attValue = !checkedIn
        ? 'Belum masuk'
        : (checkedOut ? '${_shortTime(todayAtt!['time_in'])}–${_shortTime(todayAtt['time_out'])}' : 'Masuk ${_shortTime(todayAtt!['time_in'])}');

    final hadirCount = ((attStats['total_hadir'] as num?)?.toInt() ?? 0) +
        ((attStats['total_terlambat'] as num?)?.toInt() ?? 0) +
        ((attStats['total_dinas_luar'] as num?)?.toInt() ?? 0);
    final terlambatCount = (attStats['total_terlambat'] as num?)?.toInt() ?? 0;
    final izinCount = (attStats['total_izin_sakit'] as num?)?.toInt() ?? 0;

    return Scaffold(
      backgroundColor: tokens.bgBase,
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: tokens.primary))
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _fetchData, child: const Text('Coba Lagi')),
                      ],
                    ),
                  ),
                )
              : _dashboardData == null
                  ? const Center(child: Text('Gagal memuat data'))
                  : RefreshIndicator(
                      onRefresh: _fetchData,
                      color: tokens.primary,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
                        children: [
                          // PWA-style Header Greeting + Quick Presensi Action
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _presensiData?['serverDate']?.toString() ??
                                          DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now()),
                                      style: TextStyle(fontSize: 12, color: tokens.textMuted, fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Halo, ${_dashboardData!.userName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tokens.textPrimary),
                                    ),
                                    Text(
                                      'Jam kerja ${schedule['work_start'] ?? '07:00'}–${schedule['work_end'] ?? '15:00'}',
                                      style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _openPresensi,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: tokens.primary,
                                  backgroundColor: tokens.bgSurface,
                                  side: BorderSide(color: tokens.borderColor),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                ),
                                child: Text(attBtnLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              ),
                            ],
                          ),
                          if (_dashboardData!.isSedangHaid)
                            Container(
                              margin: const EdgeInsets.only(top: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.pink.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.pink.withOpacity(0.3)),
                              ),
                              child: const Text(
                                'Mode Haid Aktif — Habit pengganti haid ditampilkan',
                                style: TextStyle(color: Colors.pink, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          const SizedBox(height: 14),

                          // PWA-style 2x2 KPI StatCards
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.28,
                            children: [
                              _PwaStatCard(
                                tokens: tokens,
                                label: 'Presensi hari ini',
                                value: attValue,
                                subtext: checkedIn
                                    ? (todayAtt?['status'] == 'terlambat' ? 'Status: Terlambat' : 'Tercatat hadir')
                                    : 'Silakan presensi',
                                accent: !checkedIn || todayAtt?['status'] == 'terlambat'
                                    ? Colors.amber.shade700
                                    : tokens.primary,
                                onTap: _openPresensi,
                              ),
                              _PwaStatCard(
                                tokens: tokens,
                                label: 'Habit hari ini',
                                value: '${_dashboardData!.skorHariIni} / ${_dashboardData!.skorMaksimalHariIni}',
                                subtext: 'Streak ${_dashboardData!.currentStreak} hari',
                                accent: tokens.primary,
                                progress: _dashboardData!.skorMaksimalHariIni > 0
                                    ? (_dashboardData!.skorHariIni / _dashboardData!.skorMaksimalHariIni).clamp(0.0, 1.0)
                                    : 0.0,
                                onTap: _openFormScreen,
                              ),
                              _PwaStatCard(
                                tokens: tokens,
                                label: 'Kehadiran bulan ini',
                                value: '$hadirCount hari',
                                subtext: '$terlambatCount terlambat · $izinCount izin',
                                accent: terlambatCount > 2 ? Colors.amber.shade700 : tokens.primary,
                                onTap: _openPresensi,
                              ),
                              _PwaStatCard(
                                tokens: tokens,
                                label: 'Rapor KPI terbaru',
                                value: _latestKpi != null
                                    ? ((_latestKpi!['final_score'] as num?)?.toDouble() ?? 0).toStringAsFixed(1)
                                    : 'Belum ada',
                                subtext: _latestKpi != null
                                    ? '${_latestKpi!['predicate'] ?? '-'}'
                                    : 'Menunggu penilaian',
                                accent: _latestKpi != null ? tokens.primary : tokens.textMuted,
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KpiScreen())),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Progress Target Bulanan + Chart
                          _buildTargetCard(tokens),
                          const SizedBox(height: 14),
                          if (_dashboardData!.dailyChartData.isNotEmpty) ...[
                            _buildChartCard(tokens),
                            const SizedBox(height: 18),
                          ],

                          // Checklist Habit Hari Ini
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Status Habit Hari Ini',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tokens.textPrimary),
                              ),
                              TextButton.icon(
                                onPressed: _openFormScreen,
                                icon: const Icon(Icons.edit_document, size: 17),
                                label: const Text('Isi Form'),
                                style: TextButton.styleFrom(foregroundColor: tokens.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (_habits.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Center(
                                child: Text('Tidak ada habit aktif untuk hari ini.', style: TextStyle(color: tokens.textMuted)),
                              ),
                            )
                          else
                            ..._habits.map((habit) {
                              final log = _logs[habit.id];
                              final isDone = log != null && log.skorDiperoleh > 0;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: tokens.bgSurface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: tokens.borderSubtle),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: isDone ? tokens.primary : tokens.bgSurface2,
                                    child: Icon(
                                      isDone ? Icons.check : Icons.hourglass_empty,
                                      size: 20,
                                      color: isDone ? Colors.white : tokens.textMuted,
                                    ),
                                  ),
                                  title: Text(
                                    habit.title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: tokens.textPrimary,
                                      decoration: isDone ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                  subtitle: habit.isPenggantiHaid
                                      ? const Text('[Pengganti Haid]', style: TextStyle(color: Colors.pink, fontSize: 12))
                                      : null,
                                  trailing: isDone
                                      ? Text('+${log.skorDiperoleh} pts',
                                          style: TextStyle(color: tokens.primary, fontWeight: FontWeight.w700))
                                      : Text('Belum', style: TextStyle(color: tokens.textMuted)),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openFormScreen,
        backgroundColor: tokens.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task),
        label: const Text('Isi Habit'),
      ),
    );
  }

  Widget _buildTargetCard(AppThemeTokens tokens) {
    final progress = (_dashboardData!.targetSkorMinimal > 0
            ? (_dashboardData!.skorBulanIni / _dashboardData!.targetSkorMinimal)
            : 0.0)
        .clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.primarySoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Target Bulanan Instansi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: tokens.primary)),
              Text('${_dashboardData!.targetBulanan.toStringAsFixed(0)}%',
                  style: TextStyle(fontWeight: FontWeight.w800, color: tokens.primary)),
            ],
          ),
          const SizedBox(height: 6),
          Text('${_dashboardData!.skorBulanIni} / ${_dashboardData!.targetSkorMinimal} poin tercapai',
              style: TextStyle(color: tokens.textSecondary, fontSize: 13)),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: tokens.bgSurface,
            valueColor: AlwaysStoppedAnimation<Color>(tokens.primary),
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(AppThemeTokens tokens) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Skor Harian (30 Hari Terakhir)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: tokens.textPrimary)),
          const SizedBox(height: 18),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= _dashboardData!.dailyChartData.length) return const SizedBox();
                        if (index % 7 != 0 && index != _dashboardData!.dailyChartData.length - 1) return const SizedBox();
                        final dateStr = _dashboardData!.dailyChartData[index]['tanggal'];
                        if (dateStr == null) return const SizedBox();
                        final date = DateTime.tryParse(dateStr);
                        if (date == null) return const SizedBox();
                        return Text(DateFormat('d MMM').format(date), style: TextStyle(fontSize: 10, color: tokens.textMuted));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: _dashboardData!.dailyChartData
                        .asMap()
                        .entries
                        .map((e) => FlSpot(e.key.toDouble(), (e.value['skor'] as num).toDouble()))
                        .toList(),
                    isCurved: true,
                    color: tokens.primary,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: true, color: tokens.primary.withOpacity(0.16)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PwaStatCard extends StatelessWidget {
  const _PwaStatCard({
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tokens.textMuted)),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: accent),
            ),
            if (progress != null)
              LinearProgressIndicator(
                value: progress,
                backgroundColor: tokens.bgSurface2,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
                minHeight: 5,
                borderRadius: BorderRadius.circular(8),
              ),
            Text(
              subtext,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
