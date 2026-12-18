import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';
import '../widgets/app_toast.dart';

class HptScreen extends StatelessWidget {
  const HptScreen({super.key});

  static const String _hptUrl = 'https://hpt.muhammadiyah.or.id/';
  static const String _tarjihUrl = 'https://tarjih.or.id/';

  static const List<Map<String, String>> _topics = [
    {
      'title': 'Kitab Thaharah',
      'desc': 'Tuntunan bersuci, wudhu, tayamum, mandi wajib, dan adab thaharah sesuai putusan Tarjih.',
      'query': 'thaharah',
    },
    {
      'title': 'Kitab Shalat',
      'desc': 'Tuntunan kaifiyah shalat fardhu, shalat sunnah, sujud sahwi, dan shalat berjamaah.',
      'query': 'shalat',
    },
    {
      'title': 'Kitab Puasa & Zakat',
      'desc': 'Panduan ibadah puasa Ramadhan, fidyah, zakat fitrah, zakat mal, dan infaq.',
      'query': 'puasa',
    },
    {
      'title': 'Kitab Jenazah',
      'desc': 'Tata cara perawatan jenazah, memandikan, mengafani, menshalatkan, hingga pemakaman.',
      'query': 'jenazah',
    },
    {
      'title': 'Fatwa & Tanya Jawab Tarjih',
      'desc': 'Kumpulan fatwa kontemporer, hisab awal bulan hijriyah, dan persoalan muamalah.',
      'query': 'fatwa',
    },
    {
      'title': 'Tuntunan Ramadhan',
      'desc': 'Panduan qiyamul lail, iktikaf, tarawih 11 rakaat, dan takbiran idul fitri.',
      'query': 'ramadhan',
    },
  ];

  Future<void> _copyUrl(BuildContext context, String url, String label) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    AppToast.show(context, 'Link $label disalin: $url', isSuccess: true);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.bgBase,
      appBar: AppBar(title: const Text('HPT Online')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          AppCard(
            color: tokens.primarySoft,
            borderColor: tokens.borderColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppBadge('Majelis Tarjih PP Muhammadiyah', variant: AppBadgeVariant.primary),
                const SizedBox(height: 8),
                Text(
                  'Himpunan Putusan Tarjih (HPT)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tokens.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Referensi digital resmi putusan hukum syariat Islam, fatwa, dan tuntunan ibadah praktis warga Muhammadiyah.',
                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _copyUrl(context, _hptUrl, 'HPT Online'),
                      style: FilledButton.styleFrom(backgroundColor: tokens.primary),
                      icon: const Icon(Icons.copy_rounded, size: 15),
                      label: const Text('Salin Link HPT', style: TextStyle(fontSize: 12)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyUrl(context, _tarjihUrl, 'Tarjih.or.id'),
                      icon: const Icon(Icons.link_rounded, size: 15),
                      label: const Text('Salin Tarjih.or.id', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Topik Bahasan',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tokens.textSecondary),
          ),
          const SizedBox(height: 8),
          for (final topic in _topics) ...[
            AppCard(
              onTap: () => _copyUrl(
                context,
                '$_hptUrl?q=${Uri.encodeComponent(topic['query']!)}',
                topic['title']!,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.menu_book_outlined, size: 18, color: tokens.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          topic['title']!,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: tokens.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          topic['desc']!,
                          style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.copy_outlined, size: 16, color: tokens.textMuted),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
