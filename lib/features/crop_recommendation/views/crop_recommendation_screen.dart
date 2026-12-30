import 'package:flutter/material.dart';
import '../../../core/services/krishi_ai_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';
import '../data/crop_recommendation_engine.dart';
import '../models/crop_recommendation_model.dart';

class CropRecommendationScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const CropRecommendationScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<CropRecommendationScreen> createState() =>
      _CropRecommendationScreenState();
}

class _CropRecommendationScreenState extends State<CropRecommendationScreen> {
  static const Map<String, List<String>> _zillaUpazilaMap = {
    'Dhaka': ['Keraniganj', 'Savar', 'Dhamrai', 'Dohar', 'Nawabganj'],
    'Mymensingh': [
      'Sadar',
      'Bhaluka',
      'Trishal',
      'Gaffargaon',
      'Muktagachha',
      'Phulpur',
    ],
    'Rajshahi': ['Sadar', 'Paba', 'Godagari', 'Tanore', 'Baghmara', 'Charghat'],
    'Bogura': [
      'Sadar',
      'Sherpur',
      'Shibganj',
      'Shajahanpur',
      'Gabtali',
      'Sariakandi',
    ],
    'Rangpur': ['Sadar', 'Mithapukur', 'Pirganj', 'Badarganj', 'Gangachara'],
    'Dinajpur': ['Sadar', 'Birganj', 'Parbatipur', 'Chirirbandar', 'Phulbari'],
    'Sylhet': ['Sadar', 'Beanibazar', 'Golapganj', 'Bishwanath', 'Zakiganj'],
    'Chattogram': [
      'Sadar',
      'Raozan',
      'Hathazari',
      'Patiya',
      'Sitakunda',
      'Mirsharai',
    ],
    'Cumilla': [
      'Sadar',
      'Daudkandi',
      'Chandina',
      'Laksam',
      'Muradnagar',
      'Debidwar',
    ],
    'Noakhali': ['Sadar', 'Begumganj', 'Chatkhil', 'Hatiya', 'Subarnachar'],
    'Khulna': ['Sadar', 'Dumuria', 'Batiaghata', 'Paikgachha', 'Koyra'],
    'Jashore': ['Sadar', 'Jhikargachha', 'Sharsha', 'Manirampur', 'Keshabpur'],
    'Barishal': ['Sadar', 'Babuganj', 'Bakerganj', 'Banaripara', 'Uzirpur'],
    'Patuakhali': ['Sadar', 'Kalapara', 'Galachipa', 'Bauphal', 'Dashmina'],
    'Faridpur': ['Sadar', 'Bhanga', 'Boalmari', 'Madhukhali', 'Nagarkanda'],
    'Tangail': [
      'Sadar',
      'Kalihati',
      'Ghatail',
      'Mirzapur',
      'Sakhipur',
      'Madhupur',
    ],
    'Gazipur': ['Sadar', 'Kaliakair', 'Kaliganj', 'Kapasia', 'Sreepur'],
    'Narsingdi': [
      'Sadar',
      'Belabo',
      'Monohardi',
      'Palash',
      'Raipura',
      'Shibpur',
    ],
    'Pabna': ['Sadar', 'Ishwardi', 'Bera', 'Sujanagar', 'Santhia', 'Atghoria'],
    'Sirajganj': ['Sadar', 'Ullahpara', 'Shahjadpur', 'Kazipur', 'Belkuchi'],
    'Naogaon': ['Sadar', 'Mohadevpur', 'Patnitala', 'Sapahar', 'Atrai'],
    'Natore': ['Sadar', 'Singra', 'Baraigram', 'Gurudaspur', 'Lalpur'],
    'Kurigram': ['Sadar', 'Ulipur', 'Nageshwari', 'Bhurungamari', 'Chilmari'],
    'Kishoreganj': ['Sadar', 'Bhairab', 'Bajitpur', 'Pakundia', 'Karimganj'],
    'Netrokona': ['Sadar', 'Kendua', 'Madan', 'Mohanganj', 'Durgapur'],
    'Jamalpur': ['Sadar', 'Sarishabari', 'Melandaha', 'Islampur', 'Dewanganj'],
    'Sherpur': ['Sadar', 'Nalitabari', 'Nakla', 'Sreebardi', 'Jhenaigati'],
    'Satkhira': ['Sadar', 'Shyamnagar', 'Assasuni', 'Kaliganj', 'Tala'],
    'Kushtia': ['Sadar', 'Kumarkhali', 'Khoksa', 'Bheramara', 'Daulatpur'],
  };

  late String _selectedZilla;
  late String _selectedUpazila;
  String _selectedSoil = 'loamy';
  String _selectedSeason = 'rabi';
  String _selectedWater = 'medium';

  List<CropRecommendationItem> _results = [];
  bool _isAiLoading = false;
  String? _aiAdviceText;
  bool _aiIsOffline = false;

  @override
  void initState() {
    super.initState();
    _selectedZilla = _zillaUpazilaMap.containsKey(widget.user.zilla)
        ? widget.user.zilla
        : 'Dhaka';
    final upazilas = _zillaUpazilaMap[_selectedZilla]!;
    _selectedUpazila = upazilas.contains(widget.user.upazila)
        ? widget.user.upazila
        : upazilas.first;
    _runRecommendation();
  }

  void _runRecommendation() {
    setState(() {
      _results = CropRecommendationEngine.recommend(
        soilKey: _selectedSoil,
        seasonKey: _selectedSeason,
        waterKey: _selectedWater,
        moisturePercent: 55.0,
        ph: 6.5,
      );
    });
  }

  void _showIotComingSoonSnack(bool isBn) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF0F766E),
          content: Text(
            isBn
                ? 'শীঘ্রই আসছে: IoT ডিভাইস যুক্ত হলে মাটির আর্দ্রতা ও pH স্বয়ংক্রিয়ভাবে দেখা যাবে।'
                : 'Coming Soon: Soil moisture & pH will update automatically once IoT device is connected.',
          ),
        ),
      );
  }

  String _labelFromList(List<OptionMap> list, String key, bool isBn) {
    final found = list.firstWhere(
      (item) => item['key'] == key,
      orElse: () => {'bn': key, 'en': key},
    );
    return isBn ? found['bn']! : found['en']!;
  }

  Future<void> _fetchAiFarmerAdvice(bool isBn) async {
    if (_isAiLoading) return;
    setState(() {
      _isAiLoading = true;
      _aiAdviceText = null;
      _aiIsOffline = false;
    });

    final result = await KrishiAiService().getSmartCropRecommendationAdvice(
      zilla: _selectedZilla,
      upazila: _selectedUpazila,
      soilType: _labelFromList(
        CropRecommendationEngine.soilTypes,
        _selectedSoil,
        isBn,
      ),
      season: _labelFromList(
        CropRecommendationEngine.seasons,
        _selectedSeason,
        isBn,
      ),
      waterSupply: _labelFromList(
        CropRecommendationEngine.waterLevels,
        _selectedWater,
        isBn,
      ),
      isBangla: isBn,
    );

    if (!mounted) return;
    setState(() {
      _isAiLoading = false;
      _aiIsOffline = result.isOffline;
      _aiAdviceText = result.text;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUpazilas = _zillaUpazilaMap[_selectedZilla] ?? ['Sadar'];

    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        return Scaffold(
          backgroundColor: AppColors.cardOffWhite,
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'স্মার্ট ফসল পরামর্শ' : 'Smart Crop Recommendation',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isBn
                            ? 'এলাকা, জমি ও মৌসুমের তথ্য দিন'
                            : 'Location, Soil & Season Info',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 14),
                      // জেলা ও উপজেলা ড্রপডাউন
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedZilla,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: isBn ? 'জেলা' : 'District',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _zillaUpazilaMap.keys
                                  .map(
                                    (z) => DropdownMenuItem(
                                      value: z,
                                      child: Text(
                                        z,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  final list = _zillaUpazilaMap[v] ?? ['Sadar'];
                                  setState(() {
                                    _selectedZilla = v;
                                    _selectedUpazila = list.first;
                                    _aiAdviceText = null;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('upazila_$_selectedZilla'),
                              initialValue:
                                  currentUpazilas.contains(_selectedUpazila)
                                  ? _selectedUpazila
                                  : currentUpazilas.first,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: isBn ? 'উপজেলা' : 'Upazila',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: currentUpazilas
                                  .map(
                                    (u) => DropdownMenuItem(
                                      value: u,
                                      child: Text(
                                        u,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() {
                                    _selectedUpazila = v;
                                    _aiAdviceText = null;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSoil,
                        decoration: InputDecoration(
                          labelText: isBn ? 'মাটির ধরন' : 'Soil Type',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: CropRecommendationEngine.soilTypes
                            .map(
                              (s) => DropdownMenuItem(
                                value: s['key'],
                                child: Text(isBn ? s['bn']! : s['en']!),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            _selectedSoil = v;
                            _aiAdviceText = null;
                            _runRecommendation();
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSeason,
                        decoration: InputDecoration(
                          labelText: isBn ? 'চাষের মৌসুম' : 'Season',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: CropRecommendationEngine.seasons
                            .map(
                              (s) => DropdownMenuItem(
                                value: s['key'],
                                child: Text(isBn ? s['bn']! : s['en']!),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            _selectedSeason = v;
                            _aiAdviceText = null;
                            _runRecommendation();
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedWater,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'সেচ / পানির সুবিধা'
                              : 'Water Supply',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: CropRecommendationEngine.waterLevels
                            .map(
                              (s) => DropdownMenuItem(
                                value: s['key'],
                                child: Text(isBn ? s['bn']! : s['en']!),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            _selectedWater = v;
                            _aiAdviceText = null;
                            _runRecommendation();
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      // লকড IoT সেন্সর বক্স (মাটির আর্দ্রতা ও pH)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _showIotComingSoonSnack(isBn),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _lockedSensorTile(
                                  icon: Icons.water_drop_outlined,
                                  title: isBn
                                      ? 'মাটির আর্দ্রতা'
                                      : 'Soil Moisture',
                                  status: isBn ? 'শীঘ্রই আসছে' : 'Coming Soon',
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 36,
                                color: Colors.grey.shade300,
                              ),
                              Expanded(
                                child: _lockedSensorTile(
                                  icon: Icons.science_outlined,
                                  title: isBn ? 'মাটির pH' : 'Soil pH',
                                  status: isBn ? 'শীঘ্রই আসছে' : 'Coming Soon',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // AI কৃষক পরামর্শ নিন বাটন
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F766E),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _isAiLoading
                              ? null
                              : () => _fetchAiFarmerAdvice(isBn),
                          icon: _isAiLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome),
                          label: Text(
                            _isAiLoading
                                ? (isBn
                                      ? 'AI বিশ্লেষণ করছে...'
                                      : 'Analyzing...')
                                : (isBn
                                      ? 'AI কৃষক পরামর্শ নিন'
                                      : 'Get AI Farmer Advice'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_aiAdviceText != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _aiIsOffline
                        ? Colors.amber.shade50
                        : const Color(0xFFF0FDFA),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _aiIsOffline
                          ? Colors.amber.shade400
                          : const Color(0xFF5EEAD4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _aiIsOffline
                                ? Icons.wifi_off_rounded
                                : Icons.auto_awesome,
                            color: _aiIsOffline
                                ? Colors.amber.shade900
                                : const Color(0xFF0F766E),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _aiIsOffline
                                ? (isBn
                                      ? 'ইন্টারনেট সংযোগ প্রয়োজন'
                                      : 'Internet Required')
                                : (isBn
                                      ? 'AI কৃষক পরামর্শ'
                                      : 'AI Farmer Advice'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: _aiIsOffline
                                  ? Colors.amber.shade900
                                  : const Color(0xFF0F766E),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _aiAdviceText!,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: _aiIsOffline
                              ? Colors.amber.shade900
                              : const Color(0xFF134E4A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isBn
                          ? 'সেরা ফসলসমূহ (BARI/BRRI গাইড)'
                          : 'Best Crops (BARI/BRRI Guide)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B2E1E),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Text(
                      isBn ? 'অফলাইন রেডি' : 'Offline Ready',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ..._results.map((item) => _buildResultCard(item, isBn)),
            ],
          ),
        );
      },
    );
  }

  Widget _lockedSensorTile({
    required IconData icon,
    required String title,
    required String status,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
            Row(
              children: [
                Icon(Icons.lock_outline, size: 11, color: Colors.teal.shade700),
                const SizedBox(width: 3),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.teal.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResultCard(CropRecommendationItem item, bool isBn) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isBn ? item.cropBn : item.cropEn,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.shade300),
                  ),
                  child: Text(
                    '${item.matchScore}% ${isBn ? 'মিল' : 'Match'}',
                    style: TextStyle(
                      color: Colors.green.shade800,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _tag(
                  Icons.calendar_today,
                  isBn ? item.seasonBn : item.seasonEn,
                ),
                _tag(
                  Icons.timer_outlined,
                  isBn ? item.durationBn : item.durationEn,
                ),
                _tag(
                  Icons.trending_up,
                  isBn ? item.expectedYieldBn : item.expectedYieldEn,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...(isBn ? item.tipsBn : item.tipsEn).map(
              (tip) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $tip',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade800,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.grey.shade700),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: Colors.grey.shade800),
          ),
        ],
      ),
    );
  }
}
