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
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      skorHariIni: json['skorHariIni'] ?? 0,
      skorMaksimalHariIni: json['skorMaksimalHariIni'] ?? 0,
      skorBulanIni: json['skorBulanIni'] ?? 0,
      skorMaksimalBulanIni: json['skorMaksimalBulanIni'] ?? 0,
      targetBulanan: (json['targetBulanan'] ?? 80).toDouble(),
      targetSkorMinimal: json['targetSkorMinimal'] ?? 0,
      isSedangHaid: json['isSedangHaid'] ?? false,
      dailyChartData: json['dailyChartData'] ?? [],
      userName: json['user']['name'] ?? '',
      currentStreak: json['user']['current_streak'] ?? 0,
    );
  }
}
