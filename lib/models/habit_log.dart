class HabitLog {
  final int id;
  final int habitId;
  final String tanggal;
  final int nilaiInput;
  final int skorDiperoleh;
  final Map<String, dynamic> details;

  HabitLog({
    required this.id,
    required this.habitId,
    required this.tanggal,
    required this.nilaiInput,
    required this.skorDiperoleh,
    required this.details,
  });

  factory HabitLog.fromJson(Map<String, dynamic> json) {
    return HabitLog(
      id: json['id'] ?? 0,
      habitId: json['habit_id'] ?? 0,
      tanggal: json['tanggal'] ?? '',
      nilaiInput: json['nilai_input'] ?? 0,
      skorDiperoleh: json['skor_diperoleh'] ?? 0,
      details: json['details'] is Map ? Map<String, dynamic>.from(json['details']) : {},
    );
  }
}
