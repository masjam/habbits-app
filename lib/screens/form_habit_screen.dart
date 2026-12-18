import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';

class FormHabitScreen extends StatefulWidget {
  const FormHabitScreen({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  State<FormHabitScreen> createState() => _FormHabitScreenState();
}

class _FormHabitScreenState extends State<FormHabitScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  bool _isSubmitting = false;

  late DateTime _selectedDate;
  
  List<Habit> _habits = [];
  Map<int, HabitLog> _existingLogs = {};
  
  // Data input form
  // habitId -> { 'nilai_input': int, 'details': Map }
  final Map<int, Map<String, dynamic>> _formData = {};
  int _selectedHabitIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _fetchForm();
  }

  Future<void> _fetchForm() async {
    setState(() => _isLoading = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final data = await _apiService.getHabitForm(dateStr);
    
    if (data != null && mounted) {
      setState(() {
        _habits = (data['habits'] as List).map((e) => Habit.fromJson(e)).toList();
        
        dynamic logsRaw = data['logs'];
        _existingLogs = {};
        if (logsRaw is Map) {
          logsRaw.forEach((key, value) {
            _existingLogs[int.parse(key.toString())] = HabitLog.fromJson(value);
          });
        } else if (logsRaw is List) {
          for (var value in logsRaw) {
            final log = HabitLog.fromJson(value);
            _existingLogs[log.habitId] = log;
          }
        }
        
        // Inisialisasi state form
        _formData.clear();
        for (var habit in _habits) {
          final log = _existingLogs[habit.id];
          _formData[habit.id] = {
            'nilai_input': log?.nilaiInput ?? 0,
            'details': log != null ? Map<String, dynamic>.from(log.details) : {},
          };

          // Default fallback untuk form yang butuh struktur details awal
          if (_formData[habit.id]!['details'].isEmpty) {
            if (habit.template == 'sholat_wajib') {
              _formData[habit.id]!['details'] = {
                'subuh': 'T',
                'dhuhur': 'T', // backend expects dhuhur
                'asar': 'T',   // backend expects asar
                'maghrib': 'T',
                'isya': 'T',
              };
            } else if (habit.template == 'sholat_rawatib') {
              _formData[habit.id]!['details'] = {
                'qobliyah_subuh': false,
                'qobliyah_dzuhur': false,
                'badiyah_dzuhur': false,
                'badiyah_maghrib': false,
                'badiyah_isya': false,
              };
            } else if (habit.template == 'quran') {
              _formData[habit.id]!['details'] = {
                'surat_awal': '',
                'ayat_awal': '',
                'surat_akhir': '',
                'ayat_akhir': '',
              };
            }
          }
        }
        _isLoading = false;
      });
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengambil form habit')),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final tokens = AppThemeTokens.of(context);
    final now = DateTime.now();
    final minDate = now.day < 6
        ? DateTime(now.year, now.month - 1, 1)
        : DateTime(now.year, now.month, 1);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(minDate) ? now : _selectedDate,
      firstDate: minDate,
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(primary: tokens.primary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _fetchForm();
    }
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    
    // Siapkan payload list logs
    List<Map<String, dynamic>> logsToSubmit = [];
    _formData.forEach((habitId, data) {
      logsToSubmit.add({
        'habit_id': habitId,
        'nilai_input': data['nilai_input'],
        'details': data['details'],
      });
    });

    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final success = await _apiService.submitHabitForm(dateStr, logsToSubmit);
    
    if (mounted) {
      setState(() => _isSubmitting = false);
      if (success) {
        AppToast.show(context, 'Berhasil menyimpan catatan habit!', isSuccess: true);
        Navigator.pop(context, true); // Kembali dan beri sinyal refresh
      } else {
        AppToast.show(context, 'Gagal menyimpan catatan', isError: true);
      }
    }
  }

  InputDecoration _customInputDecoration(String label, {String? suffix}) {
    final tokens = AppThemeTokens.of(context);
    return InputDecoration(
      labelText: label,
      suffixText: suffix,
      filled: true,
      fillColor: tokens.bgCardSubtle,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.primary, width: 2),
      ),
    );
  }

  // WIDGETS UNTUK TIAP TEMPLATE
  Widget _buildFieldSholatWajib(int habitId) {
    final Map<String, String> waktuMap = {
      'subuh': 'Subuh',
      'dhuhur': 'Dzuhur',
      'asar': 'Ashar',
      'maghrib': 'Maghrib',
      'isya': 'Isya',
    };
    
    final Map<String, String> statusMap = {
      'JM': 'Jamaah Masjid',
      'JD': 'Jamaah Rumah',
      'S': 'Sendiri',
      'T': 'Tidak',
    };

    return Column(
      children: waktuMap.entries.map((waktu) {
        final key = waktu.key;
        final label = waktu.value;
        final currentVal = _formData[habitId]!['details'][key] ?? 'T';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Row(
            children: [
              SizedBox(
                width: 90, 
                child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF4A5568)))
              ),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: statusMap.containsKey(currentVal) ? currentVal : 'T',
                  decoration: _customInputDecoration(''),
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.teal),
                  items: statusMap.entries.map((status) {
                    return DropdownMenuItem(
                      value: status.key,
                      child: Text(status.value),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _formData[habitId]!['details'][key] = val;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFieldRawatib(int habitId) {
    final List<Map<String, dynamic>> rawatibRows = [
      {'waktu': 'SUBUH', 'q': 'qobliyah_subuh', 'b': null, 'qDark': false, 'bDark': true},
      {'waktu': 'DHUHUR', 'q': 'qobliyah_dzuhur', 'b': 'badiyah_dzuhur', 'qDark': false, 'bDark': false},
      {'waktu': 'ASAR', 'q': null, 'b': null, 'qDark': false, 'bDark': true},
      {'waktu': 'MAGHRIB', 'q': null, 'b': 'badiyah_maghrib', 'qDark': false, 'bDark': false},
      {'waktu': 'ISYA\'', 'q': null, 'b': 'badiyah_isya', 'qDark': false, 'bDark': false},
    ];

    Widget buildCheckbox(String? key, bool isDarkDisabled) {
      if (key == null) {
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: isDarkDisabled ? const Color(0xFF1E293B) : Colors.grey.shade300,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }
      
      final bool isChecked = _formData[habitId]!['details'][key] == true;
      return SizedBox(
        width: 24,
        height: 24,
        child: Checkbox(
          value: isChecked,
          activeColor: Colors.teal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          side: BorderSide(color: Colors.grey.shade400, width: 1.5),
          onChanged: (val) {
            setState(() {
              _formData[habitId]!['details'][key] = val ?? false;
            });
          },
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.shade200, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header
          Container(
            color: Colors.grey.shade50,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('WAKTU', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade600))),
                Expanded(flex: 1, child: Center(child: Text('QOBLIYAH', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade600)))),
                Expanded(flex: 1, child: Center(child: Text('BA\'DIYAH', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade600)))),
              ],
            ),
          ),
          // Rows
          ...rawatibRows.map((row) {
            return Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey.shade100)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(flex: 2, child: Text(row['waktu'], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B)))),
                  Expanded(flex: 1, child: Center(child: buildCheckbox(row['q'], row['qDark']))),
                  Expanded(flex: 1, child: Center(child: buildCheckbox(row['b'], row['bDark']))),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildFieldQuran(int habitId) {
    final details = _formData[habitId]!['details'];
    
    return Column(
      children: [
        const SizedBox(height: 8),
        TextFormField(
          initialValue: details['durasi']?.toString(),
          decoration: _customInputDecoration('Durasi (Menit)', suffix: 'menit'),
          keyboardType: TextInputType.number,
          onChanged: (val) => _formData[habitId]!['details']['durasi'] = val,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                initialValue: details['surat_awal']?.toString(),
                decoration: _customInputDecoration('Surah Awal'),
                onChanged: (val) => _formData[habitId]!['details']['surat_awal'] = val,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextFormField(
                initialValue: details['ayat_awal']?.toString(),
                decoration: _customInputDecoration('Ayat'),
                keyboardType: TextInputType.number,
                onChanged: (val) => _formData[habitId]!['details']['ayat_awal'] = val,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: TextFormField(
                initialValue: details['surat_akhir']?.toString(),
                decoration: _customInputDecoration('Surah Akhir'),
                onChanged: (val) => _formData[habitId]!['details']['surat_akhir'] = val,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextFormField(
                initialValue: details['ayat_akhir']?.toString(),
                decoration: _customInputDecoration('Ayat'),
                keyboardType: TextInputType.number,
                onChanged: (val) => _formData[habitId]!['details']['ayat_akhir'] = val,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFieldCounter(int habitId, String label, {int max = 999}) {
    int val = _formData[habitId]!['nilai_input'] ?? 0;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF4A5568), fontWeight: FontWeight.w600)),
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.remove_circle, color: val > 0 ? Colors.grey.shade400 : Colors.grey.shade300, size: 28),
                onPressed: val > 0 ? () => setState(() => _formData[habitId]!['nilai_input'] = val - 1) : null,
              ),
              SizedBox(
                width: 50,
                child: TextFormField(
                  key: ValueKey(val),
                  initialValue: val.toString(),
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) {
                    final newVal = int.tryParse(v) ?? 0;
                    if (newVal >= 0 && newVal <= max) {
                      _formData[habitId]!['nilai_input'] = newVal;
                    }
                  },
                ),
              ),
              IconButton(
                icon: Icon(Icons.add_circle, color: val < max ? Colors.teal : Colors.grey.shade300, size: 28),
                onPressed: val < max ? () => setState(() => _formData[habitId]!['nilai_input'] = val + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFieldTahajud(int habitId) {
    final details = _formData[habitId]!['details'];
    final currentKet = details['keterangan'] ?? '';

    return Column(
      children: [
        _buildFieldCounter(habitId, 'Jumlah Rakaat'),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: currentKet.isEmpty ? null : currentKet,
          hint: const Text('Pilih Keterangan Waktu'),
          decoration: _customInputDecoration('Keterangan Waktu'),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.teal),
          items: const [
            DropdownMenuItem(value: 'Sebelum Tidur', child: Text('Sebelum Tidur')),
            DropdownMenuItem(value: 'Sesudah Tidur', child: Text('Sesudah Tidur')),
          ],
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _formData[habitId]!['details']['keterangan'] = val;
              });
            }
          },
        ),
      ],
    );
  }

  Widget _buildFieldBoolean(int habitId) {
    final int val = _formData[habitId]!['nilai_input'] ?? 0;
    final bool isChecked = val == 1;
    
    return Container(
      decoration: BoxDecoration(
        color: isChecked ? Colors.teal.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isChecked ? Colors.teal.shade200 : Colors.grey.shade200),
      ),
      child: SwitchListTile(
        title: Text(isChecked ? 'Sudah Selesai' : 'Belum Selesai', 
          style: TextStyle(
            color: isChecked ? Colors.teal.shade800 : Colors.grey.shade600,
            fontWeight: FontWeight.w600
          )
        ),
        value: isChecked,
        activeColor: Colors.teal,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onChanged: (bool value) {
          setState(() {
            _formData[habitId]!['nilai_input'] = value ? 1 : 0;
          });
        },
      ),
    );
  }

  Widget _buildFieldHadistOrBuku(Habit habit) {
    final tokens = AppThemeTokens.of(context);
    final habitId = habit.id;
    final details = _formData[habitId]!['details'] as Map<String, dynamic>;
    final isBuku = habit.template == 'buku';
    final int val = _formData[habitId]!['nilai_input'] ?? 0;
    final bool isChecked = val == 1 || (int.tryParse((details['durasi'] ?? '0').toString()) ?? 0) > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: isChecked ? tokens.primarySoft : tokens.bgCardSubtle,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isChecked ? tokens.primary : tokens.borderSubtle),
          ),
          child: SwitchListTile(
            title: Text(
              isChecked ? 'Sudah Membaca' : 'Belum Membaca',
              style: TextStyle(
                color: isChecked ? tokens.primary : tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            value: isChecked,
            activeColor: tokens.primary,
            onChanged: (value) {
              setState(() {
                _formData[habitId]!['nilai_input'] = value ? 1 : 0;
              });
            },
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: (details[isBuku ? 'judul' : 'keterangan'] ?? '').toString(),
          decoration: _customInputDecoration(
            isBuku ? 'Judul Buku' : 'Kitab / Hadits yang Dibaca',
          ),
          onChanged: (text) {
            details[isBuku ? 'judul' : 'keterangan'] = text;
            if (text.trim().isNotEmpty && (_formData[habitId]!['nilai_input'] ?? 0) == 0) {
              _formData[habitId]!['nilai_input'] = 1;
            }
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: (details['durasi'] ?? '').toString(),
          keyboardType: TextInputType.number,
          decoration: _customInputDecoration('Durasi Baca (opsional)', suffix: 'menit'),
          onChanged: (text) {
            final numVal = int.tryParse(text) ?? 0;
            details['durasi'] = numVal;
            if (numVal > 0) {
              _formData[habitId]!['nilai_input'] = 1;
            }
          },
        ),
      ],
    );
  }

  IconData _getIconForTemplate(String? template) {
    switch (template) {
      case 'sholat_wajib': return Icons.mosque;
      case 'sholat_rawatib': return Icons.access_time_filled;
      case 'quran': return Icons.menu_book;
      case 'tahajud': return Icons.nights_stay;
      case 'dhuha': return Icons.wb_sunny;
      case 'hadist': return Icons.auto_stories_outlined;
      case 'buku': return Icons.menu_book_outlined;
      default: return Icons.task_alt;
    }
  }

  Widget _buildHabitInput(Habit habit) {
    Widget inputWidget;
    switch (habit.template) {
      case 'sholat_wajib':
        inputWidget = _buildFieldSholatWajib(habit.id);
        break;
      case 'sholat_rawatib':
        inputWidget = _buildFieldRawatib(habit.id);
        break;
      case 'quran':
        inputWidget = _buildFieldQuran(habit.id);
        break;
      case 'tahajud':
        inputWidget = _buildFieldTahajud(habit.id);
        break;
      case 'dhuha':
      case 'integer':
        inputWidget = _buildFieldCounter(habit.id, 'Jumlah/Sesi');
        break;
      case 'hadist':
      case 'buku':
        inputWidget = _buildFieldHadistOrBuku(habit);
        break;
      default:
        inputWidget = _buildFieldBoolean(habit.id);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_getIconForTemplate(habit.template), color: Colors.teal, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF2C3E50)),
                      ),
                      if (habit.description != null && habit.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(habit.description!, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                      ],
                    ],
                  ),
                ),
                if (habit.isPenggantiHaid)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.pink.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.pink.shade200),
                    ),
                    child: const Text('Haid', style: TextStyle(color: Colors.pink, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Divider(height: 1, thickness: 1),
            ),
            inputWidget,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final dateStr = DateFormat('dd MMMM yyyy').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Isi Habit Harian', style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Header Date Picker
          Container(
            width: double.infinity,
            color: tokens.bgSurface,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: tokens.bgCardSubtle,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: tokens.primarySoft, borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.calendar_month, color: tokens.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tanggal', style: TextStyle(fontSize: 12, color: tokens.textSecondary)),
                          const SizedBox(height: 2),
                          Text(dateStr, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: tokens.textPrimary)),
                        ],
                      ),
                    ],
                  ),
                  OutlinedButton(
                    onPressed: () => _selectDate(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primary,
                      side: BorderSide(color: tokens.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: Size.zero,
                    ),
                    child: const Text('Ubah', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ),
          
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: tokens.primary))
                : _habits.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_busy, size: 64, color: tokens.textMuted),
                            const SizedBox(height: 16),
                            Text('Tidak ada form habit untuk tanggal ini', style: TextStyle(color: tokens.textSecondary, fontSize: 16)),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.start,
                              children: List.generate(_habits.length, (index) {
                                final habit = _habits[index];
                                final isSelected = index == _selectedHabitIndex;
                                return GestureDetector(
                                  onTap: () => setState(() => _selectedHabitIndex = index),
                                  child: Container(
                                    width: (MediaQuery.of(context).size.width - 32 - 24) / 4, // 4 columns approx
                                    constraints: const BoxConstraints(minWidth: 70, minHeight: 85),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isSelected ? tokens.primarySoft : tokens.bgSurface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: isSelected ? tokens.primary : tokens.borderSubtle, width: isSelected ? 1.5 : 1),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(_getIconForTemplate(habit.template), color: isSelected ? tokens.primary : tokens.textMuted, size: 24),
                                        const SizedBox(height: 6),
                                        Text(
                                          habit.title, 
                                          textAlign: TextAlign.center, 
                                          maxLines: 2, 
                                          overflow: TextOverflow.ellipsis, 
                                          style: TextStyle(
                                            fontSize: 10, 
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, 
                                            color: isSelected ? tokens.primary : tokens.textSecondary
                                          )
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          const Divider(height: 1),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                              child: _buildHabitInput(_habits[_selectedHabitIndex]),
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: _isLoading || _habits.isEmpty
          ? null
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                border: Border(top: BorderSide(color: tokens.borderSubtle)),
              ),
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : const Text('Simpan Catatan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
    );
  }
}
