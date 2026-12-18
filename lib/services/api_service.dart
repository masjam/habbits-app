import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/habit.dart';
import '../models/dashboard_data.dart';

enum SessionStatus { unauthenticated, valid, unauthorized, offline }

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://habit.test/api',
  );
  static const String _tokenKey = 'auth_token';
  static const String _accountsKey = 'saved_accounts';

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> removeToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<List<Map<String, dynamic>>> getSavedAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _upsertSavedAccount(Map<String, dynamic> userJson, String token) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await getSavedAccounts();
    final email = (userJson['email'] ?? '').toString();
    final entry = {
      'id': userJson['id'],
      'name': userJson['name'] ?? '',
      'email': email,
      'divisi': userJson['divisi'] ?? '',
      'token': token,
    };
    accounts.removeWhere((a) => (a['email'] ?? '').toString() == email && email.isNotEmpty);
    accounts.insert(0, entry);
    await prefs.setString(_accountsKey, jsonEncode(accounts));
  }

  Future<void> switchAccount(String token) async {
    await saveToken(token);
  }

  Future<void> _removeSavedAccountByToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await getSavedAccounts();
    accounts.removeWhere((a) => a['token'] == token);
    await prefs.setString(_accountsKey, jsonEncode(accounts));
  }

  Future<SessionStatus> verifySession() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return SessionStatus.unauthenticated;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final userMap = data is Map<String, dynamic> && data['data'] is Map<String, dynamic>
            ? data['data'] as Map<String, dynamic>
            : (data is Map<String, dynamic> ? data : null);
        if (userMap != null) {
          await _upsertSavedAccount(userMap, token);
        }
        return SessionStatus.valid;
      }
      if (response.statusCode == 401 || response.statusCode == 403) {
        await _removeSavedAccountByToken(token);
        await removeToken();
        return SessionStatus.unauthorized;
      }
      return SessionStatus.offline;
    } catch (_) {
      return SessionStatus.offline;
    }
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        if (data['data'] != null && data['data']['token'] != null) {
          final token = data['data']['token'].toString();
          await saveToken(token);
          if (data['data']['user'] is Map<String, dynamic>) {
            await _upsertSavedAccount(data['data']['user'] as Map<String, dynamic>, token);
          }
          return {'success': true, 'message': data['message'] ?? 'Login successful'};
        }
      }
      
      return {
        'success': false, 
        'message': data['message'] ?? 'Login failed. Please check your credentials.'
      };
    } catch (e) {
      return {'success': false, 'message': 'An error occurred: $e'};
    }
  }

  Future<User?> getUserProfile() async {
    final token = await getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return User.fromJson(data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> logout() async {
    final token = await getToken();
    if (token == null) return true;

    try {
      await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    } catch (_) {
      // Tetap hapus token lokal meskipun server tidak terjangkau.
    } finally {
      await _removeSavedAccountByToken(token);
      await removeToken();
    }
    return true;
  }

  Future<List<Habit>> getHabits() async {
    final token = await getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/habits'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<dynamic> habitsList = [];
        if (data is List) {
          habitsList = data;
        } else if (data is Map && data.containsKey('data')) {
          habitsList = data['data'];
        }
        
        return habitsList.map((item) => Habit.fromJson(item)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching habits: $e');
      return [];
    }
  }

  Future<DashboardData?> getDashboardData() async {
    final token = await getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/dashboard'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res['success'] == true && res['data'] != null) {
          return DashboardData.fromJson(res['data']);
        }
      }
      return null;
    } catch (e) {
      print('Error fetching dashboard: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getHabitForm(String date) async {
    final token = await getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/form-habit?date=$date'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res['success'] == true) {
          return res['data'];
        }
      }
      return null;
    } catch (e) {
      print('Error fetching form habit: $e');
      return null;
    }
  }

  Future<bool> submitHabitForm(String date, List<Map<String, dynamic>> logs) async {
    final token = await getToken();
    if (token == null) return false;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/form-habit'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'tanggal': date,
          'logs': logs,
        }),
      );

      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        return res['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error submitting form: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> toggleHaid() async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/haid/toggle'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final res = jsonDecode(response.body);
      if (response.statusCode == 200 && res['success'] == true) {
        return {
          'success': true,
          'message': res['message'],
          'is_active': res['data']['is_active'] ?? false,
        };
      }
      return {'success': false, 'message': res['message'] ?? 'Gagal mengubah status haid'};
    } catch (e) {
      print('Error toggling haid: $e');
      return {'success': false, 'message': 'Terjadi kesalahan: $e'};
    }
  }

  Future<List<dynamic>> getHaidHistory() async {
    final token = await getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/haid/history'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        return res['data'] ?? [];
      }
      return [];
    } catch (e) {
      print('Error getting haid history: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> updateHaidLog(int id, String waktuMulai, String? waktuSelesai) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/haid/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'waktu_mulai': waktuMulai,
          'waktu_selesai': waktuSelesai,
        }),
      );
      final res = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 && res['success'] == true,
        'message': res['message'] ?? 'Gagal memperbarui riwayat',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateProfile(String name, String? phone, String? personalTarget) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/profile/update'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': name,
          'phone': phone,
          'personal_target': personalTarget,
        }),
      );
      final res = jsonDecode(response.body);
      return {
        'success': response.statusCode == 200 && res['success'] == true,
        'message': res['message'] ?? 'Gagal memperbarui profil',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<List<dynamic>> getHistory({String? month}) async {
    final token = await getToken();
    if (token == null) return [];

    try {
      final query = month != null && month.isNotEmpty ? '?month=$month' : '';
      final response = await http.get(
        Uri.parse('$baseUrl/history$query'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        return res['data'] ?? [];
      }
      return [];
    } catch (e) {
      print('Error getting history: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getHistoryDetail(String date) async {
    final token = await getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/history/$date'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res['success'] == true) {
          return res['data'];
        }
      }
      return null;
    } catch (e) {
      print('Error getting history detail: $e');
      return null;
    }
  }

  Future<int> getUnreadNotificationCount() async {
    final token = await getToken();
    if (token == null) return 0;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notifications?per_page=1'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        return (res['data']?['unread_count'] as num?)?.toInt() ?? 0;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  Future<Map<String, dynamic>> updatePassword(
    String currentPassword,
    String password,
    String passwordConfirmation,
  ) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/profile/password'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'current_password': currentPassword,
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      );
      final res = jsonDecode(response.body);
      if (response.statusCode == 200 && res['success'] == true) {
        return {'success': true, 'message': res['message'] ?? 'Password berhasil diperbarui.'};
      }
      String msg = res['message'] ?? 'Gagal memperbarui password.';
      if (res['errors'] is Map && (res['errors'] as Map).isNotEmpty) {
        final first = (res['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) msg = first.first.toString();
      }
      return {'success': false, 'message': msg};
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>?> _getJson(String path) async {
    final token = await getToken();
    if (token == null) return null;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl$path'),
        headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) return jsonDecode(response.body) as Map<String, dynamic>;
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _postJson(String path, [Map<String, dynamic>? body]) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};
    try {
      final response = await http.post(
        Uri.parse('$baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: body != null ? jsonEncode(body) : null,
      );
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300 && res['success'] == true,
        'message': res['message'] ?? 'Terjadi kesalahan.',
        'data': res['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>?> getNotifications({int page = 1}) => _getJson('/notifications?page=$page');
  Future<Map<String, dynamic>> markNotificationRead(String id) => _postJson('/notifications/$id/read');
  Future<Map<String, dynamic>> markAllNotificationsRead() => _postJson('/notifications/read-all');

  Future<Map<String, dynamic>?> getVouchers({String? period}) =>
      _getJson(period != null ? '/habit/vouchers?period=$period' : '/habit/vouchers');
  Future<Map<String, dynamic>> claimVoucher(int id) => _postJson('/habit/vouchers/$id/claim');
  Future<Map<String, dynamic>> convertVoucherToRfid(int id) => _postJson('/habit/vouchers/$id/convert-to-rfid');

  Future<Map<String, dynamic>?> getQuranRecap({String periode = 'bulan', int? bulan, int? tahun, int? semester}) {
    final params = <String>['periode=$periode'];
    if (bulan != null) params.add('bulan=$bulan');
    if (tahun != null) params.add('tahun=$tahun');
    if (semester != null) params.add('semester=$semester');
    return _getJson('/rekap-quran?${params.join('&')}');
  }

  Future<Map<String, dynamic>?> getKajian({String? month, int? year}) {
    final params = <String>[];
    if (month != null) params.add('month=$month');
    if (year != null) params.add('year=$year');
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    return _getJson('/kajian$qs');
  }

  // Presensi Pegawai
  Future<Map<String, dynamic>?> getPresensi({String? month}) =>
      _getJson(month != null ? '/presensi?month=$month' : '/presensi');

  Future<Map<String, dynamic>> checkInPresensi({
    required double latitude,
    required double longitude,
    required String photoBase64,
    String? notes,
    String? lateReason,
  }) =>
      _postJson('/presensi/check-in', {
        'latitude': latitude,
        'longitude': longitude,
        'photo': photoBase64,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (lateReason != null && lateReason.isNotEmpty) 'late_reason': lateReason,
      });

  Future<Map<String, dynamic>> checkOutPresensi({
    required double latitude,
    required double longitude,
    required String photoBase64,
    String? earlyDepartureReason,
    bool isOvertime = false,
    String? overtimeActivity,
  }) =>
      _postJson('/presensi/check-out', {
        'latitude': latitude,
        'longitude': longitude,
        'photo': photoBase64,
        if (earlyDepartureReason != null && earlyDepartureReason.isNotEmpty)
          'early_departure_reason': earlyDepartureReason,
        'is_overtime': isOvertime,
        if (overtimeActivity != null && overtimeActivity.isNotEmpty) 'overtime_activity': overtimeActivity,
      });

  Future<Map<String, dynamic>> submitPermit({
    required String date,
    required String status,
    required String notes,
    String? timeOut,
  }) =>
      _postJson('/presensi/izin', {
        'date': date,
        'status': status,
        'notes': notes,
        if (timeOut != null && timeOut.isNotEmpty) 'time_out': timeOut,
      });

  // Chat Pegawai
  Future<Map<String, dynamic>?> getChatConversations() => _getJson('/chat/conversations');
  Future<Map<String, dynamic>?> getChatContacts() => _getJson('/chat/contacts');
  Future<Map<String, dynamic>?> getChatMessages(int conversationId, {int? afterId}) =>
      _getJson('/chat/$conversationId/messages${afterId != null ? '?after_id=$afterId' : ''}');

  Future<Map<String, dynamic>> startDirectChat(int targetUserId) => _postJson('/chat/direct/$targetUserId');
  Future<Map<String, dynamic>> markChatRead(int conversationId) => _postJson('/chat/$conversationId/read');
  Future<Map<String, dynamic>> sendBroadcastAnnouncement(String title, String body) =>
      _postJson('/push-subscriptions/broadcast', {'title': title, 'body': body});

  Future<Map<String, dynamic>> sendChatMessage(int conversationId, String message) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/chat/$conversationId/messages'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'message': message}),
      );
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'data': res['message'],
        'message': res['error'] ?? 'Pesan terkirim',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // Disposisi Pegawai
  Future<Map<String, dynamic>?> getDisposisi({String? status}) =>
      _getJson(status != null && status.isNotEmpty ? '/disposisi?status=$status' : '/disposisi');

  Future<Map<String, dynamic>> updateDisposisiStatus(int id, String status, {String? catatan}) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/disposisi/$id/status'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'status': status,
          if (catatan != null && catatan.isNotEmpty) 'catatan_penyelesaian': catatan,
        }),
      );
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': response.statusCode == 200 && res['success'] == true,
        'message': res['message'] ?? 'Status diperbarui',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> _deleteJson(String path) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl$path'),
        headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
      );
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300 && res['success'] == true,
        'message': res['message'] ?? 'Operasi selesai',
        'data': res['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // Jurnal Harian Guru & KPI
  Future<Map<String, dynamic>?> getTeacherJournals({int page = 1}) => _getJson('/teacher-journals?page=$page');
  Future<Map<String, dynamic>> createTeacherJournal(Map<String, dynamic> payload) =>
      _postJson('/teacher-journals', payload);
  Future<Map<String, dynamic>> deleteTeacherJournal(int id) => _deleteJson('/teacher-journals/$id');

  Future<Map<String, dynamic>?> getMyKpi() => _getJson('/performance-evaluations');
  Future<Map<String, dynamic>?> getAssignedKpi() => _getJson('/performance-evaluations/assigned');

  // E-Filing (Arsip Kepegawaian)
  Future<Map<String, dynamic>?> getEmployeeDocuments() => _getJson('/employee-documents');
  Future<Map<String, dynamic>> deleteEmployeeDocument(int id) => _deleteJson('/employee-documents/$id');

  // Administrasi Guru
  Future<Map<String, dynamic>?> getTeacherAdministrations() => _getJson('/administrasi-guru');
  Future<Map<String, dynamic>> deleteTeacherAdministration(int id) => _deleteJson('/administrasi-guru/$id');

  // Notulen Rapat
  Future<Map<String, dynamic>?> getNotulen({String? search}) =>
      _getJson(search != null && search.isNotEmpty ? '/notulen?search=$search' : '/notulen');
  Future<Map<String, dynamic>?> getNotulenDetail(int id) => _getJson('/notulen/$id');
  Future<Map<String, dynamic>> markNotulenHadir(int id) => _postJson('/notulen/$id/hadir');

  // Al-Qur'an Sesi Hari Ini
  Future<Map<String, dynamic>?> getQuranTodaySessions() => _getJson('/quran/sesi-hari-ini');
  Future<Map<String, dynamic>> tandaiBacaQuran({
    required String action,
    required int surahNomor,
    required String surahNama,
    required int ayatNomor,
    bool modeBaru = false,
  }) =>
      _postJson('/quran/tandai-baca', {
        'action': action,
        'surah_nomor': surahNomor,
        'surah_nama': surahNama,
        'ayat_nomor': ayatNomor,
        'mode_baru': modeBaru,
      });

  Future<Map<String, dynamic>> hapusSesiQuran(String sesiId) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/quran/hapus-sesi/$sesiId'),
        headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
      );
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': response.statusCode == 200 && res['success'] == true,
        'message': res['message'] ?? 'Sesi dihapus',
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // Unit & Manajemen (Tata Usaha, Koperasi, Review Adm., Admin)
  Future<Map<String, dynamic>?> getTuSuratMasuk() => _getJson('/tata-usaha/surat-masuk');
  Future<Map<String, dynamic>?> getTuSuratKeluar() => _getJson('/tata-usaha/surat-keluar');
  Future<Map<String, dynamic>> approveTuSuratKeluar(int id) => _postJson('/tata-usaha/surat-keluar/$id/approve');
  Future<Map<String, dynamic>> deleteTuSuratMasuk(int id) => _deleteJson('/tata-usaha/surat-masuk/$id');
  Future<Map<String, dynamic>> deleteTuSuratKeluar(int id) => _deleteJson('/tata-usaha/surat-keluar/$id');
  Future<Map<String, dynamic>?> getTuDisposisi() => _getJson('/tata-usaha/disposisi');
  Future<Map<String, dynamic>?> getKoperasiDashboard() => _getJson('/koperasi/dashboard');
  Future<Map<String, dynamic>?> getKoperasiPos() => _getJson('/koperasi/pos');
  Future<Map<String, dynamic>?> getKoperasiBon() => _getJson('/koperasi/bon');
  Future<Map<String, dynamic>?> getKoperasiProducts() => _getJson('/koperasi/products');
  Future<Map<String, dynamic>?> getKoperasiMembers() => _getJson('/koperasi/members');
  Future<Map<String, dynamic>> redeemKoperasiVoucher(String code) =>
      _postJson('/koperasi/pos/redeem', {'voucher_code': code});
  Future<Map<String, dynamic>> payKoperasiBon(int transactionId) => _postJson('/koperasi/bon/$transactionId/pay');
  Future<Map<String, dynamic>?> getAdminTeacherAdministrations() => _getJson('/admin/teacher-administrations');
  Future<Map<String, dynamic>> verifyTeacherAdministration(int id, String status, {String? notes}) =>
      _postJson('/admin/teacher-administrations/$id/verify', {
        'status': status,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      });
  Future<Map<String, dynamic>?> getAdminLaporan() => _getJson('/admin/laporan');
  Future<Map<String, dynamic>?> getAdminPresensi() => _getJson('/admin/presensi');
  Future<Map<String, dynamic>?> getMenu() => _getJson('/menu');

  Future<Map<String, dynamic>?> getAdminUsers() => _getJson('/admin/users');

  // Helper generik untuk modul-modul lanjutan
  Future<Map<String, dynamic>?> getJson(String path) => _getJson(path);
  Future<Map<String, dynamic>> postJson(String path, [Map<String, dynamic>? body]) => _postJson(path, body);
  Future<Map<String, dynamic>> deleteJson(String path) => _deleteJson(path);
  Future<Map<String, dynamic>> revertVoucherFromRfid(int voucherId) =>
      _postJson('/habit/vouchers/$voucherId/revert-rfid');

  Future<Map<String, dynamic>> putJson(String path, [Map<String, dynamic>? body]) =>
      _sendJson('PUT', path, body);

  Future<Map<String, dynamic>> patchJson(String path, [Map<String, dynamic>? body]) =>
      _sendJson('PATCH', path, body);

  Future<Map<String, dynamic>> _sendJson(String method, String path, [Map<String, dynamic>? body]) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};
    try {
      final uri = Uri.parse('$baseUrl$path');
      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };
      final encoded = body != null ? jsonEncode(body) : null;
      final response = method == 'PUT'
          ? await http.put(uri, headers: headers, body: encoded)
          : await http.patch(uri, headers: headers, body: encoded);
      final res = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300 && (res['success'] ?? true) == true,
        'message': res['message'] ?? 'Operasi selesai.',
        'data': res['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    String? fileField,
    String? filePath,
  }) async {
    final token = await getToken();
    if (token == null) return {'success': false, 'message': 'Belum login'};
    try {
      final req = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
      req.headers.addAll({'Accept': 'application/json', 'Authorization': 'Bearer $token'});
      req.fields.addAll(fields);
      if (fileField != null && filePath != null && filePath.isNotEmpty) {
        req.files.add(await http.MultipartFile.fromPath(fileField, filePath));
      }
      final streamed = await req.send();
      final body = await streamed.stream.bytesToString();
      final res = jsonDecode(body) as Map<String, dynamic>;
      return {
        'success': streamed.statusCode >= 200 && streamed.statusCode < 300 && (res['success'] ?? true) == true,
        'message': res['message'] ?? 'Operasi selesai.',
        'data': res['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}
