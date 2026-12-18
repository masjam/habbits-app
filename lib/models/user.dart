class User {
  final int id;
  final String name;
  final String email;
  final String gender;
  final String? phone;
  final String? personalTarget;
  final String? avatar;
  final String? nip;
  final String? divisi;
  final int currentStreak;
  final int longestStreak;
  final bool canMultiLogin;
  final List<String> roles;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.gender,
    this.phone,
    this.personalTarget,
    this.avatar,
    this.nip,
    this.divisi,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.canMultiLogin = false,
    this.roles = const [],
  });

  bool hasAnyRole(List<String> targets) => roles.any((r) => targets.contains(r));

  String get primaryRoleLabel {
    if (roles.contains('superadmin')) return 'Superadmin';
    if (roles.contains('admin')) return 'Admin';
    if (roles.contains('kepala_sekolah')) return 'Kepala Sekolah';
    if (roles.contains('kurikulum')) return 'Kurikulum';
    if (roles.contains('tata_usaha')) return 'Tata Usaha';
    if (roles.contains('koperasi')) return 'Koperasi';
    return 'Pegawai';
  }

  factory User.fromJson(Map<String, dynamic> raw) {
    final json = raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
    final rawRoles = json['roles'];
    final parsedRoles = rawRoles is List ? rawRoles.map((e) => e.toString()).toList() : <String>[];

    return User(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      gender: json['gender'] ?? 'L',
      phone: json['phone']?.toString(),
      personalTarget: json['personal_target']?.toString(),
      avatar: json['avatar']?.toString(),
      nip: json['nip']?.toString(),
      divisi: json['divisi']?.toString(),
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      canMultiLogin: json['can_multi_login'] == true,
      roles: parsedRoles,
    );
  }
}
