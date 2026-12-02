class Habit {
  final int id;
  final String title;
  final String? description;
  final bool isCompleted; // Tetap digunakan jika ingin cek centang sederhana
  final String? template;
  final bool isPenggantiHaid;

  Habit({
    required this.id,
    required this.title,
    this.description,
    this.isCompleted = false,
    this.template,
    this.isPenggantiHaid = false,
  });

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      title: json['nama_habit'] ?? 'Tanpa Judul',
      description: json['deskripsi'],
      isCompleted: false, // Sementara diisi false
      template: json['template'],
      isPenggantiHaid: json['is_pengganti_haid'] == 1 || json['is_pengganti_haid'] == true,
    );
  }
}
