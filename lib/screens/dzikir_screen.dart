import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import '../widgets/app_card.dart';

class _DzikirItem {
  const _DzikirItem({
    required this.id,
    required this.title,
    required this.note,
    required this.target,
    required this.arabic,
    required this.latin,
    required this.translation,
  });

  final String id;
  final String title;
  final String note;
  final int target;
  final String arabic;
  final String latin;
  final String translation;
}

const List<_DzikirItem> _dzikirPagi = [
  _DzikirItem(
    id: 'pagi-1',
    title: 'Ayat Kursi (QS. Al-Baqarah: 255)',
    note: 'Dibaca 1x di waktu pagi',
    target: 1,
    arabic:
        'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
    latin:
        "Allahu laa ilaaha illaa huwal hayyul qayyuum, laa ta'khudzuhuu sinatuw wa laa naum...",
    translation:
        'Allah, tidak ada ilah yang berhak disembah melainkan Dia Yang Hidup kekal lagi terus-menerus mengurus makhluk-Nya.',
  ),
  _DzikirItem(
    id: 'pagi-2',
    title: 'Al-Ikhlas, Al-Falaq, An-Naas',
    note: 'Masing-masing dibaca 3x',
    target: 3,
    arabic:
        'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
    latin:
        'Qul huwallaahu ahad. Allaahush-shamad. Lam yalid wa lam yuulad. Wa lam yakul-lahuu kufuwan ahad.',
    translation:
        'Membaca Al-Ikhlas, Al-Falaq, dan An-Naas 3x di waktu pagi mencukupi dari segala marabahaya.',
  ),
  _DzikirItem(
    id: 'pagi-3',
    title: 'Ashbahnaa wa Ashbahal Mulku Lillaah',
    note: 'Dibaca 1x',
    target: 1,
    arabic:
        'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
    latin:
        "Ash-bahnaa wa ash-bahal mulku lillaah, walhamdulillaah, laa ilaaha illallaahu wahdahu laa syariika lah...",
    translation:
        'Kami telah memasuki waktu pagi dan kerajaan hanya milik Allah, segala puji bagi Allah.',
  ),
  _DzikirItem(
    id: 'pagi-4',
    title: 'Sayyidul Istighfar',
    note: 'Dibaca 1x dengan penuh keyakinan',
    target: 1,
    arabic:
        'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ',
    latin:
        "Allaahumma Anta Rabbii laa ilaaha illaa Anta, khalaqtanii wa ana 'abduka...",
    translation:
        'Ya Allah, Engkau Rabbku, tidak ada ilah selain Engkau. Aku mengakui nikmat-Mu dan dosaku, maka ampunilah aku.',
  ),
  _DzikirItem(
    id: 'pagi-5',
    title: 'Tasbih, Tahmid, Tahlil & Istighfar',
    note: 'Dibaca 100x / secukupnya',
    target: 33,
    arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    latin: 'Subhaanallaahi wa bihamdih.',
    translation: 'Maha Suci Allah dan segala puji bagi-Nya.',
  ),
];

const List<_DzikirItem> _dzikirPetang = [
  _DzikirItem(
    id: 'petang-1',
    title: 'Ayat Kursi (QS. Al-Baqarah: 255)',
    note: 'Dibaca 1x di waktu petang',
    target: 1,
    arabic:
        'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ...',
    latin:
        "Allahu laa ilaaha illaa huwal hayyul qayyuum, laa ta'khudzuhuu sinatuw wa laa naum...",
    translation:
        'Siapa yang membacanya di waktu petang akan dilindungi dari gangguan jin hingga pagi hari.',
  ),
  _DzikirItem(
    id: 'petang-2',
    title: 'Al-Ikhlas, Al-Falaq, An-Naas',
    note: 'Masing-masing dibaca 3x',
    target: 3,
    arabic:
        'قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُن لَّهُ كُفُوًا أَحَدٌ',
    latin:
        'Qul huwallaahu ahad. Allaahush-shamad. Lam yalid wa lam yuulad. Wa lam yakul-lahuu kufuwan ahad.',
    translation:
        'Membaca Al-Ikhlas, Al-Falaq, dan An-Naas 3x di waktu petang mencukupi dari segala marabahaya.',
  ),
  _DzikirItem(
    id: 'petang-3',
    title: 'Amsaynaa wa Amsal Mulku Lillaah',
    note: 'Dibaca 1x',
    target: 1,
    arabic:
        'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    latin:
        "Amsaynaa wa amsal mulku lillaah, walhamdulillaah, laa ilaaha illallaahu wahdahu laa syariika lah...",
    translation:
        'Kami telah memasuki waktu petang dan kerajaan hanya milik Allah, segala puji bagi Allah.',
  ),
  _DzikirItem(
    id: 'petang-4',
    title: 'Sayyidul Istighfar',
    note: 'Dibaca 1x dengan penuh keyakinan',
    target: 1,
    arabic:
        'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ...',
    latin:
        "Allaahumma Anta Rabbii laa ilaaha illaa Anta, khalaqtanii wa ana 'abduka...",
    translation:
        'Barangsiapa mengucapkannya di waktu petang dengan penuh keyakinan lalu wafat malam itu, ia termasuk penghuni surga.',
  ),
  _DzikirItem(
    id: 'petang-5',
    title: 'Doa Perlindungan Malam',
    note: 'Dibaca 3x',
    target: 3,
    arabic: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
    latin: "A'uudzu bikalimaatillaahit-taammaati min syarri maa khalaq.",
    translation:
        'Aku berlindung dengan kalimat-kalimat Allah yang sempurna dari kejahatan makhluk yang diciptakan-Nya.',
  ),
];

class DzikirScreen extends StatefulWidget {
  const DzikirScreen({super.key});

  @override
  State<DzikirScreen> createState() => _DzikirScreenState();
}

class _DzikirScreenState extends State<DzikirScreen> {
  final Map<String, int> _counts = {};

  int get _initialIndex {
    final hour = DateTime.now().hour;
    return (hour >= 4 && hour < 15) ? 0 : 1;
  }

  void _increment(_DzikirItem item) {
    setState(() {
      final current = _counts[item.id] ?? 0;
      if (current < item.target) {
        _counts[item.id] = current + 1;
      }
    });
  }

  void _reset(_DzikirItem item) {
    setState(() => _counts[item.id] = 0);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return DefaultTabController(
      length: 2,
      initialIndex: _initialIndex,
      child: Scaffold(
        backgroundColor: tokens.bgBase,
        appBar: AppBar(
          title: const Text('Dzikir Pagi & Petang'),
          bottom: TabBar(
            labelColor: tokens.primary,
            unselectedLabelColor: tokens.textSecondary,
            indicatorColor: tokens.primary,
            tabs: const [
              Tab(text: 'Dzikir Pagi'),
              Tab(text: 'Dzikir Petang'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(tokens, _dzikirPagi),
            _buildList(tokens, _dzikirPetang),
          ],
        ),
      ),
    );
  }

  Widget _buildList(AppThemeTokens tokens, List<_DzikirItem> items) {
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final item = items[index];
        final count = _counts[item.id] ?? 0;
        final done = count >= item.target;

        return AppCard(
          borderColor: done ? tokens.primary : tokens.borderSubtle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: tokens.textPrimary),
                    ),
                  ),
                  AppBadge(
                    '$count/${item.target}',
                    variant: done ? AppBadgeVariant.success : AppBadgeVariant.primary,
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(item.note, style: TextStyle(fontSize: 11.5, color: tokens.textMuted)),
              const SizedBox(height: 10),
              Text(
                item.arabic,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: 19,
                  height: 1.75,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.latin,
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: tokens.primary),
              ),
              const SizedBox(height: 6),
              Text(
                item.translation,
                style: TextStyle(fontSize: 12, color: tokens.textSecondary),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (count > 0)
                    TextButton(
                      onPressed: () => _reset(item),
                      child: const Text('Reset', style: TextStyle(fontSize: 12)),
                    ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: done ? null : () => _increment(item),
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(done ? Icons.check_rounded : Icons.touch_app_outlined, size: 15),
                    label: Text(
                      done ? 'Selesai' : 'Hitung ($count/${item.target})',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
