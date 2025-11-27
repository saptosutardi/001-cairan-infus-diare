import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AppLocale locale = AppLocale();
    return MaterialApp(
      title: locale.t('app_name'),
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: FluidHome(locale: locale),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AppLocale {
  String t(String key) {
    // Minimal internal localization map (expandable)
    const Map<String, String> _t = {
      'app_name': 'Cairan Diare Pediatri',
      'weight': 'Berat Badan (kg)',
      'age': 'Usia',
      'age_year': 'Usia (tahun)',
      'dehydration': 'Dehidrasi',
      'drop_factor': 'Faktor tetes',
      'calculate': 'Hitung Cairan',
      'hada': 'Hasil',
      'tab_result': 'Hasil',
      'language': 'Bahasa',
      'about': 'Tentang',
      'glossary': 'Bahan Bacaan',
      'empty_weight': 'Berat badan belum diisi!',
      'invalid_weight': 'Berat badan harus antara 1 dan 200 kg.',
      'no_data': 'Tidak ada data',
      'recommendation': 'Rekomendasi',
      'reference_materials': 'Bahan Bacaan',
      'calculation_result': 'Hasil Perhitungan',
    };

    return _t[key] ?? key;
  }
}

class FluidHome extends StatefulWidget {
  final AppLocale locale;
  const FluidHome({Key? key, required this.locale}) : super(key: key);

  @override
  State<FluidHome> createState() => _FluidHomeState();
}

class _FluidHomeState extends State<FluidHome>
    with SingleTickerProviderStateMixin {
  final TextEditingController weightController = TextEditingController();
  int? ageGroup; // 0=<12m,1=>12m,2=>>2y
  int? dehydration; // 0 none,1 mild-mod,2 severe
  int? dropFactor;
  bool _isCalculateButtonEnabled = false;

  // Results
  String formulaIDAI = '';
  String resultIDAI = '';
  String formulaWHO = '';
  String resultWHO = '';

  double get wg =>
      double.tryParse(weightController.text.replaceAll(',', '.')) ?? 0;

  @override
  void initState() {
    super.initState();
    weightController.addListener(_validateInputs);
  }

  @override
  void dispose() {
    weightController.removeListener(_validateInputs);
    weightController.dispose();
    super.dispose();
  }

  void _validateInputs() {
    final weightText = weightController.text.replaceAll(',', '.');
    final weight = double.tryParse(weightText) ?? 0;

    final isWeightValid = weight > 0 && weight < 200;
    final isAgeValid = ageGroup != null;
    final isDehydrationValid = dehydration != null;

    bool isDropFactorValid = true; // Assume true for no dehydration
    if (dehydration != null && dehydration != 0) {
      isDropFactorValid = dropFactor != null;
    }

    setState(() {
      _isCalculateButtonEnabled =
          isWeightValid &&
          isAgeValid &&
          isDehydrationValid &&
          isDropFactorValid;
    });
  }

  final numberFormat = NumberFormat("#,###", "id_ID");

  String formatNumber(num number) {
    return numberFormat.format(number);
  }

  int getDPM(double volume, int factor, double hours) {
    return ((volume * factor) / (hours * 60)).round();
  }

  double calcMaint(double w) {
    double A4 = 100, A5 = 50, A6 = 25;
    double B4 = 0, B5 = 0, B6 = 0;

    if (w < 10)
      B4 = w;
    else
      B4 = 10;
    if (w < 10)
      B5 = 0;
    else if (w < 20)
      B5 = w - 10;
    else
      B5 = 10;
    if (w < 20)
      B6 = 0;
    else
      B6 = w - 20;

    return (B4 * A4) + (B5 * A5) + (B6 * A6);
  }

  void calculate() {
    if (wg <= 1 || wg >= 200) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          content: Text(widget.locale.t('invalid_weight')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    String fIDAI = '';
    String vIDAI_oral = '';
    String vIDAI_iv = '';
    String addIDAI = '';

    String fWHO = '';
    String vWHO_oral = '';
    String vWHO_iv = '';

    if (dehydration == 0) {
      // No dehydration
      // No dehydration
      fIDAI =
          'New Oralit: 5–10 ml/kg BB setiap diare cair. Dapat diberikan cairan rumah tangga sesuai kemauan anak';
      vIDAI_oral =
          'New Oralit: ${formatNumber((5 * wg).round())}-${formatNumber((10 * wg).round())} ml setiap diare cair';
      addIDAI = '';

      if (ageGroup == 0 || ageGroup == 1) {
        fWHO = 'Rencana A (WHO) - Usia < 2 tahun';
        vWHO_oral = 'ORS sesuai kebutuhan (contoh: 50–100 ml per episode)';
      } else {
        fWHO = 'Rencana A (WHO) - Usia > 2 tahun';
        vWHO_oral = 'ORS sesuai kebutuhan (contoh: 100–200 ml per episode)';
      }
    } else if (dehydration == 1) {
      // Mild-moderate
      // Mild-moderate
      fIDAI =
          'Oral: 75 ml/kg BB dalam 3 jam. Tambahkan 5-10 ml/kg BB setiap diare';

      if (wg >= 3 && wg <= 10) {
        vIDAI_oral =
            '${formatNumber((75 * wg).round())} ml/3 jam + ${formatNumber((5 * wg).round())}-${formatNumber((10 * wg).round())} ml/diare';
        vIDAI_iv =
            '${formatNumber((200 * wg).round())}/hari (${getDPM(200 * wg, dropFactor!, 24)} tpm)';
      } else if (wg > 10 && wg <= 15) {
        vIDAI_oral =
            '${formatNumber((75 * wg).round())} ml/3 jam + ${formatNumber((5 * wg).round())}-${formatNumber((10 * wg).round())} ml/diare';
        vIDAI_iv =
            '${formatNumber((175 * wg).round())}/hari (${getDPM(175 * wg, dropFactor!, 24)} tpm)';
      } else if (wg > 15) {
        vIDAI_oral =
            '${formatNumber((75 * wg).round())} ml/3 jam + ${formatNumber((5 * wg).round())}-${formatNumber((10 * wg).round())} ml/diare';
        vIDAI_iv =
            '${formatNumber((135 * wg).round())}/hari (${getDPM(135 * wg, dropFactor!, 24)} tpm)';
      } else {
        vIDAI_oral =
            'BB < 3 kg, dehirasi ringan-sedang: Tidak ada keterangan IDAI';
      }

      double timeMM = ageGroup == 0 ? 5 : 2.5;
      fWHO = 'Rencana B (WHO)';
      vWHO_oral = '${formatNumber((75 * wg).round())} ml/3 jam';
      vWHO_iv =
          '${formatNumber((70 * wg).round())} ml/${timeMM} jam (${getDPM(70 * wg, dropFactor!, timeMM)} tpm)';
    } else {
      // Severe
      // Severe
      if (ageGroup == 0) {
        fIDAI =
            'Dehidrasi Berat (<12 bulan):\nRL/RA 100 mL/kgBB\n- 30 mL/kgBB dalam 1 jam pertama,\n Lanjut 70 mL/kgBB dalam 5 jam';
        vIDAI_iv =
            'IV: ${formatNumber((30 * wg).round())} ml/jam (${getDPM(30 * wg, dropFactor!, 1)} tpm) ➡ ${formatNumber((70 * wg).round())} ml/5 jam (${getDPM(70 * wg, dropFactor!, 5)} tpm)'; // <12 bulan
      } else {
        fIDAI =
            'Dehidrasi Berat (>12 bulan):\nRL/RA 100 mL/kgBB\n- 30 mL/kgBB dalam 30 menit pertama,\n- Lanjut 70 mL/kgBB dalam 2,5 jam';
        vIDAI_iv =
            'IV: ${formatNumber((30 * wg).round())} ml/30 menit (${getDPM(30 * wg, dropFactor!, 0.5)} tpm) ➡ ${formatNumber((70 * wg).round())} ml/2.5 jam (${getDPM(70 * wg, dropFactor!, 2.5)} tpm)'; // >12 bulan
      }

      //fIDAI =
      //    'Cairan rehidrasi parenteral (RL/RA) 100 mL/kgBB:\n• 30 mL/kgBB dalam 30 menit pertama\n• Dilanjutkan 70 mL/kgBB dalam 2,5 jam berikutnya';
      //vIDAI_iv =
      //    'IV: ${formatNumber((30 * wg).round())} ml/30 menit (${getDPM(30 * wg, dropFactor!, 0.5)} tpm) ➡ ${formatNumber((70 * wg).round())} ml/2.5 jam (${getDPM(70 * wg, dropFactor!, 2.5)} tpm)';

      //fWHO = fIDAI;
      //vWHO_iv = vIDAI_iv;

      fWHO = fIDAI;
      vWHO_iv = vIDAI_iv;
    }

    String ivDoseInfo = '';
    if (dehydration == 1) {
      if (wg >= 3 && wg <= 10) {
        ivDoseInfo = 'BB 3-10 kg: 200 ml/kgBB/hari';
      } else if (wg > 10 && wg <= 15) {
        ivDoseInfo = 'BB 10-15 kg: 175 ml/kgBB/hari';
      } else if (wg > 15) {
        ivDoseInfo = 'BB >15 kg: 135 ml/kgBB/hari';
      }
    }

    String followUpResult = '';
    String maintenanceResult = '';
    if (dehydration == 1) {
      // Mild-moderate dehydration gets Holliday-Segar
      maintenanceResult =
          '${formatNumber(calcMaint(wg).round())} ml/24 jam (${getDPM(calcMaint(wg), dropFactor!, 24)} tpm)';
    } else if (dehydration == 2) {
      // Severe dehydration gets the 5ml/kg follow up
      followUpResult =
          '${formatNumber((5 * wg).round())} ml setiap kali minum bila memungkinkan';
    }

    final loc = widget.locale;
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Flexible(
                child: ResultTabs(
                  vIDAI_oral: vIDAI_oral,
                  addIDAI: addIDAI,
                  fIDAI: fIDAI,
                  loc: loc,
                  vIDAI_iv: vIDAI_iv,
                  ivDoseInfo: ivDoseInfo,
                  vWHO_oral: vWHO_oral,
                  fWHO: fWHO,
                  vWHO_iv: vWHO_iv,
                  maintenanceResult: maintenanceResult,
                  dehydration: dehydration,
                  followUpResult: followUpResult,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void openAbout() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AboutScreen(locale: widget.locale)),
    );
  }

  void openGlossary() {
    Navigator.push(
      // Renamed from openGlossary
      context,
      MaterialPageRoute(
        builder: (_) => ReferenceScreen(locale: widget.locale),
      ), // Renamed to ReferenceScreen
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = widget.locale;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.t('app_name')),
        actions: [
          IconButton(onPressed: openGlossary, icon: const Icon(Icons.book)),
          IconButton(
            onPressed: openAbout,
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: ListView(
          children: [
            TextField(
              controller: weightController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: loc.t('weight'),
                border: const OutlineInputBorder(),
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*[,.]?\d{0,2}')),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(width: 110, child: Text(loc.t('age_year'))),
                const SizedBox(width: 8),
                Expanded(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment<int>(value: 0, label: Text('<1')),
                      ButtonSegment<int>(value: 1, label: Text('1-2')),
                      ButtonSegment<int>(value: 2, label: Text('>2')),
                    ],
                    selected: ageGroup == null ? {} : {ageGroup!},
                    onSelectionChanged: (Set<int> newSelection) {
                      if (newSelection.isNotEmpty) {
                        setState(() {
                          ageGroup = newSelection.first;
                          _validateInputs();
                        });
                      }
                    },
                    multiSelectionEnabled: false,
                    showSelectedIcon: false,
                    emptySelectionAllowed: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Penilaian Tingkat Dehidrasi'),
                        content: SingleChildScrollView(
                          child: ListBody(
                            children: <Widget>[
                              Text(
                                '1. Tanpa Dehidrasi',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const Text(
                                '• Keadaan umum baik, sadar\n• Mata tidak cekung, air mata ada\n• Mukosa mulut dan bibir basah',
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '2. Dehidrasi Ringan-Sedang',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const Text(
                                '• Gelisah atau cengeng\n• Mata sedikit cekung, air mata kurang\n• Mukosa mulut dan bibir sedikit kering',
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '3. Dehidrasi Berat',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const Text(
                                '• KU lemah, letargi, atau koma\n• Mata & ubun-ubun sangat cekung\n• Air mata tidak ada, mukosa sangat kering\n• Turgor sangat kurang, akral dingin',
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    );
                  },
                  child: SizedBox(
                    width: 110,
                    child: Row(
                      children: [
                        Text(loc.t('dehydration')),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.help_outline,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8), // Jarak antara label dan tombol
                Expanded(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment<int>(value: 0, label: Text('Tanpa')),
                      ButtonSegment<int>(
                        value: 1,
                        label: Text(
                          'Ringan-\nSedang',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      ButtonSegment<int>(value: 2, label: Text('Berat')),
                    ],
                    selected: dehydration == null ? {} : {dehydration!},
                    onSelectionChanged: (newSelection) {
                      if (newSelection.isNotEmpty) {
                        setState(() {
                          dehydration = newSelection.first;
                          if (dehydration == 0) {
                            dropFactor = null;
                          }
                          _validateInputs();
                        });
                      }
                    },
                    multiSelectionEnabled: false,
                    showSelectedIcon: false,
                    emptySelectionAllowed: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Informasi Faktor Tetes'),
                        content: SingleChildScrollView(
                          child: ListBody(
                            children: <Widget>[
                              const Text(
                                'Faktor tetes (gtt/mL) dapat ditemukan pada kemasan luar set infus (infusion set/IV tubing set).',
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Secara umum:',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              RichText(
                                text: TextSpan(
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  children: const [
                                    TextSpan(
                                      text: '1. Set Makro (Macro-drip): ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          'Biasanya memiliki faktor tetes 10, 15, atau 20 gtt/ml.',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              RichText(
                                text: TextSpan(
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  children: const [
                                    TextSpan(
                                      text: '2. Set Mikro (Micro-drip): ',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          'Umumnya memiliki faktor tetes tetap 60 gtt/ml.',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    );
                  },
                  child: SizedBox(
                    width: 110,
                    child: Row(
                      // Row to keep icon and text together
                      children: [
                        Text(loc.t('drop_factor')),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.help_outline,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment<int>(value: 10, label: Text('10')),
                      ButtonSegment<int>(value: 15, label: Text('15')),
                      ButtonSegment<int>(value: 20, label: Text('20')),
                      ButtonSegment<int>(value: 60, label: Text('60')),
                    ],
                    selected: dropFactor == null ? {} : {dropFactor!},
                    multiSelectionEnabled: false,
                    emptySelectionAllowed: true,
                    showSelectedIcon: false,
                    onSelectionChanged:
                        (dehydration == null || dehydration == 0)
                        ? null // Non-aktif jika dehidrasi null atau "Tanpa"
                        : (newSelection) {
                            setState(() {
                              dropFactor = newSelection.isEmpty
                                  ? null
                                  : newSelection.first;
                              _validateInputs();
                            });
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isCalculateButtonEnabled ? calculate : null,
              icon: const Icon(Icons.calculate_outlined),
              label: Text(loc.t('calculate')),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class ResultTabs extends StatefulWidget {
  const ResultTabs({
    super.key,
    required this.vIDAI_oral,
    required this.addIDAI,
    required this.fIDAI,
    required this.loc,
    required this.vIDAI_iv,
    required this.ivDoseInfo,
    required this.vWHO_oral,
    required this.fWHO,
    required this.vWHO_iv,
    required this.maintenanceResult,
    required this.dehydration,
    required this.followUpResult,
  });

  final String vIDAI_oral;
  final String addIDAI;
  final String fIDAI;
  final AppLocale loc;
  final String vIDAI_iv;
  final String ivDoseInfo;
  final String vWHO_oral;
  final String fWHO;
  final String vWHO_iv;
  final String maintenanceResult;
  final int? dehydration;
  final String followUpResult;

  @override
  State<ResultTabs> createState() => _ResultTabsState();
}

class _ResultTabsState extends State<ResultTabs> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Memberi batasan tinggi agar tidak full screen
      height: MediaQuery.of(context).size.height * 0.6,
      child: Column(
        children: [
          Flexible(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                if (widget.vIDAI_oral.isNotEmpty)
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.local_drink_outlined,
                                color: Color(0xFF008C4F),
                                size: 20, // Adjusted size
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Opsi: Cairan Rehidrasi Oralit',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.fIDAI.isEmpty
                                ? widget.loc.t('no_data')
                                : widget.fIDAI,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const Divider(height: 20),
                          Text(
                            widget.loc.t('calculation_result'),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${widget.vIDAI_oral.trim()}\n${widget.addIDAI.trim()}'
                                  .trim(),
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade800,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (widget.vIDAI_iv.isNotEmpty)
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.bloodtype_outlined,
                                color: Colors.orange,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Opsi: Terapi Intravena (IV)',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (widget.dehydration == 1)
                            Text.rich(
                              TextSpan(
                                style: Theme.of(context).textTheme.bodySmall,
                                children: [
                                  const TextSpan(
                                    text:
                                        'Diberikan jika anak muntah setiap diberi minum. Kebutuhan cairan harian dihitung berdasarkan: ',
                                  ),
                                  if (widget.ivDoseInfo.isNotEmpty)
                                    TextSpan(
                                      text: widget.ivDoseInfo,
                                      style: const TextStyle(
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          if (widget.dehydration == 2)
                            Text(
                              widget.fIDAI,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          const Divider(height: 20),
                          Text(
                            widget.loc.t('calculation_result'),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(8.0),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.vIDAI_iv.trim(),
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange.shade800,
                                  ),
                            ),
                          ),
                          if (widget.followUpResult.isNotEmpty) ...[
                            const Divider(height: 20),
                            Row(
                              children: [
                                const Icon(
                                  Icons.water_drop_outlined,
                                  color: Colors.blue,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Tambahan',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '1. Cairan oral boleh diberikan bila pasien sudah bisa minum.\n2. Mulai dari 5 mL/kgBB selama proses rehidrasi.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const Divider(height: 20),
                            Text(
                              widget.loc.t('calculation_result'),
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8.0),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: widget.followUpResult.isNotEmpty
                                  ? Text(
                                      widget.followUpResult,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue.shade800,
                                          ),
                                    )
                                  : const SizedBox.shrink(), // Should not happen if logic is correct
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // You can add a title here if needed, e.g., Text('Rekomendasi IDAI', style: Theme.of(context).textTheme.titleLarge)
        ],
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  final AppLocale locale;
  const AboutScreen({Key? key, required this.locale}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(locale.t('about'))),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          // Menggunakan ListView untuk konten yang bisa di-scroll
          children: [
            // Card untuk informasi utama aplikasi
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.medical_services_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Aplikasi Cairan Diare',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Aplikasi ini adalah alat bantu untuk membantu tenaga medis dalam menentukan terapi cairan pada kasus diare akut sesuai panduan klinis.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ListTile untuk sumber rekomendasi
            ListTile(
              leading: const Icon(Icons.source_outlined),
              title: const Text('Sumber Rekomendasi'),
              subtitle: const Text(
                'Buku Pedoman Pelayanan Medis (PPM) Jilid 1 - 2009. Ikatan Dokter Anak Indonesia (IDAI)',
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            ),

            // ListTile untuk disclaimer
            ListTile(
              leading: const Icon(Icons.gavel_outlined),
              title: const Text('Disclaimer'),
              subtitle: const Text(
                'Pemilihan rekomendasi akhir diserahkan kepada pertimbangan klinis dan SOP masing-masing fasilitas kesehatan.',
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 16),

            // Bagian "tanda tangan"
            Center(
              child: Column(
                children: [
                  Text(
                    'Hormat kami,',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'dr. Sapto Sutardi',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Dr Sapto Lab | Lombok, Indonesia',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReferenceScreen extends StatelessWidget {
  final AppLocale locale;
  const ReferenceScreen({super.key, required this.locale});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(locale.t('reference_materials'))),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: ListView(
          children: [
            Text(
              'TATALAKSANA DIARE AKUT – PPK IDAI Jilid 1',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: 24),

            // Section 1: TANPA DEHIDRASI
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start, // Align text to start
                  children: [
                    Text(
                      '1. TANPA DEHIDRASI',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Section title
                    const SizedBox(height: 8),
                    Text(
                      '• NEW ORALIT 5–10 mL/kgBB setiap diare cair',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    const SizedBox(height: 4),
                    Text(
                      '• Atau berdasarkan usia:',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Sub-item
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16.0,
                      ), // Indent for sub-list
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '  <1 tahun: 50–100 mL',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '  1–5 tahun: 100–200 mL',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '  >5 tahun: sesuai kebutuhan',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• ASI tetap diberikan',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    const SizedBox(height: 4),
                    Text(
                      '• Rawat rumah kecuali: tidak mau minum, muntah terus, diare sangat sering',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                  ],
                ),
              ),
            ),

            // Section 2: DEHIDRASI RINGAN – SEDANG
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start, // Align text to start
                  children: [
                    Text(
                      '2. DEHIDRASI RINGAN – SEDANG',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Section title
                    const SizedBox(height: 12),
                    Text(
                      'A. Rehidrasi utama (ORAL)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Sub-section title
                    const SizedBox(height: 4),
                    Text(
                      '• CRO hipoosmolar 75 mL/kgBB dalam 3 jam pertama',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    Text(
                      '• Tambahan 5–10 mL/kgBB setiap diare cair',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    const SizedBox(height: 12),
                    Text(
                      'B. Rehidrasi intravena (bila ORAL gagal)',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Sub-section title
                    const SizedBox(height: 4),
                    Text(
                      '• Diberikan bila: Anak muntah setiap diberi minum, sudah dicoba minum sedikit demi sedikit atau NGT tetapi tetap gagal.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    const SizedBox(height: 4),
                    Text(
                      '• Jenis cairan: Ringer Laktat / KaEN 3B / NaCl',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    const SizedBox(height: 4),
                    Text(
                      '• Kebutuhan cairan intravena harian:',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16.0,
                      ), // Indent for sub-list
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '  BB 3–10 kg: 200 mL/kgBB/hari',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '  BB 10–15 kg: 175 mL/kgBB/hari',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '  >15 kg: 135 mL/kgBB/hari',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Anak dipantau selama proses rehidrasi dan keluarga diberi edukasi.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                  ],
                ),
              ),
            ),

            // Section 3: DEHIDRASI BERAT
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start, // Align text to start
                  children: [
                    Text(
                      '3. DEHIDRASI BERAT',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Section title
                    const SizedBox(height: 8),
                    Text(
                      '• Menggunakan Rehidrasi cepat 100 mL/kgBB dengan RL atau Ringer Asetat.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    const SizedBox(height: 12),
                    Text(
                      'A. Usia < 12 bulan',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Sub-section title
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16.0,
                      ), // Indent for sub-list
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '  30 mL/kgBB dalam 1 jam pertama',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            '  70 mL/kgBB dalam 5 jam berikutnya',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'B. Usia ≥ 12 bulan',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Sub-section title
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16.0,
                      ), // Indent for sub-list
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '  30 mL/kgBB dalam 30 menit pertama',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            '  70 mL/kgBB dalam 2,5 jam berikutnya',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tambahan',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ), // Sub-section title
                    const SizedBox(height: 4),
                    Text(
                      '• Cairan oral diberikan bila anak sudah mampu minum',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                    Text(
                      '• Dimulai dari 5 mL/kgBB selama proses rehidrasi',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ), // Bullet point
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
