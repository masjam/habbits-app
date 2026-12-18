class DashboardData {
  final int skorHariIni;
  final int skorMaksimalHariIni;
  final int skorBulanIni;
  final int skorMaksimalBulanIni;
  final double targetBulanan;
  final int targetSkorMinimal;
  final bool isSedangHaid;
  final List<dynamic> dailyChartData;
  final String userName;
  final int currentStreak;
  final String roleKey;
  final List<String> missedDates;
  final String? announcement;
  final Map<String, dynamic> personal;
  final Map<String, dynamic> roleDashboard;

  DashboardData({
    required this.skorHariIni,
    required this.skorMaksimalHariIni,
    required this.skorBulanIni,
    required this.skorMaksimalBulanIni,
    required this.targetBulanan,
    required this.targetSkorMinimal,
    required this.isSedangHaid,
    required this.dailyChartData,
    required this.userName,
    required this.currentStreak,
    this.roleKey = 'user',
    this.missedDates = const [],
    this.announcement,
    this.personal = const {},
    this.roleDashboard = const {},
  });

  List<Map<String, dynamic>> get activeVouchers =>
      ((personal['active_vouchers'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

  Map<String, dynamic>? get latestKpi =>
      personal['latest_kpi'] is Map<String, dynamic>
          ? personal['latest_kpi'] as Map<String, dynamic>
          : null;

  Map<String, dynamic> get monthlyAttendance =>
      personal['monthly_attendance'] is Map<String, dynamic>
          ? personal['monthly_attendance'] as Map<String, dynamic>
          : const {};

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final userMap = (json['user'] as Map<String, dynamic>?) ?? const {};
    final roleDash = (json['dashboard'] as Map<String, dynamic>?) ?? const {};
    final personalMap = (roleDash['personal'] as Map<String, dynamic>?) ?? const {};
    final missedRaw = (json['missedDates'] as List?) ?? const [];

    return DashboardData(
      skorHariIni: json['skorHariIni'] ?? 0,
      skorMaksimalHariIni: json['skorMaksimalHariIni'] ?? 0,
      skorBulanIni: json['skorBulanIni'] ?? 0,
      skorMaksimalBulanIni: json['skorMaksimalBulanIni'] ?? 0,
      targetBulanan: (json['targetBulanan'] ?? 80).toDouble(),
      targetSkorMinimal: json['targetSkorMinimal'] ?? 0,
      isSedangHaid: json['isSedangHaid'] ?? false,
      dailyChartData: json['dailyChartData'] ?? [],
      userName: userMap['name'] ?? '',
      currentStreak: userMap['current_streak'] ?? 0,
      roleKey: (json['roleKey'] ?? roleDash['roleKey'] ?? 'user').toString(),
      missedDates: missedRaw.map((e) => e.toString()).toList(),
      announcement: roleDash['announcement']?.toString(),
      personal: personalMap,
      roleDashboard: roleDash,
    );
  }
}
