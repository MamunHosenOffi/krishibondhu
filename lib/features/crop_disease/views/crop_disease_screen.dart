import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/crop_disease_database.dart';
import '../models/crop_disease_model.dart';

class CropDiseaseScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;

  const CropDiseaseScreen({super.key, required this.isBanglaNotifier});

  @override
  State<CropDiseaseScreen> createState() => _CropDiseaseScreenState();
}

class _CropDiseaseScreenState extends State<CropDiseaseScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCropKey = 'all';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CropDiseaseModel> _filterDiseases() {
    final q = _searchQuery.trim().toLowerCase();
    return CropDiseaseDatabase.allDiseases.where((d) {
      final matchesCrop =
          _selectedCropKey == 'all' || d.cropEn == _selectedCropKey;
      if (!matchesCrop) return false;
      if (q.isEmpty) return true;
      return d.diseaseNameBn.toLowerCase().contains(q) ||
          d.diseaseNameEn.toLowerCase().contains(q) ||
          d.cropBn.toLowerCase().contains(q) ||
          d.cropEn.toLowerCase().contains(q) ||
          d.pathogenTypeBn.toLowerCase().contains(q) ||
          d.pathogenTypeEn.toLowerCase().contains(q);
    }).toList();
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'high':
        return Colors.red.shade700;
      case 'medium':
        return Colors.orange.shade800;
      default:
        return Colors.green.shade700;
    }
  }

  String _severityLabel(String severity, bool isBn) {
    switch (severity) {
      case 'high':
        return isBn ? 'উচ্চ ঝুঁকি' : 'High Risk';
      case 'medium':
        return isBn ? 'মাঝারি ঝুঁকি' : 'Medium Risk';
      default:
        return isBn ? 'কম ঝুঁকি' : 'Low Risk';
    }
  }

  void _showDiseaseDetails(CropDiseaseModel disease, bool isBn) {
    final sevColor = _severityColor(disease.severity);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            Row(
              children: [
                Chip(
                  backgroundColor: AppColors.primaryGreen.withValues(
                    alpha: 0.12,
                  ),
                  label: Text(
                    isBn ? disease.cropBn : disease.cropEn,
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  backgroundColor: sevColor.withValues(alpha: 0.12),
                  label: Text(
                    _severityLabel(disease.severity, isBn),
                    style: TextStyle(
                      color: sevColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  disease.sourceTag,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              isBn ? disease.diseaseNameBn : disease.diseaseNameEn,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B2E1E),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${isBn ? 'রোগের ধরন' : 'Pathogen Type'}: ${isBn ? disease.pathogenTypeBn : disease.pathogenTypeEn}',
              style: TextStyle(fontSize: 13.5, color: Colors.grey.shade700),
            ),
            const Divider(height: 24),
            _buildSectionCard(
              title: isBn ? 'রোগের লক্ষণ' : 'Symptoms',
              icon: Icons.visibility_outlined,
              color: Colors.amber.shade900,
              bgColor: Colors.amber.shade50,
              items: isBn ? disease.symptomsBn : disease.symptomsEn,
            ),
            const SizedBox(height: 14),
            _buildSectionCard(
              title: isBn ? 'প্রতিরোধের উপায়' : 'Prevention Methods',
              icon: Icons.shield_outlined,
              color: AppColors.primaryGreen,
              bgColor: Colors.green.shade50,
              items: isBn ? disease.preventionBn : disease.preventionEn,
            ),
            const SizedBox(height: 14),
            _buildSectionCard(
              title: isBn
                  ? 'নিরাপদ ও অনুমোদিত চিকিৎসা'
                  : 'Approved Safe Treatment',
              icon: Icons.medical_services_outlined,
              color: Colors.blue.shade800,
              bgColor: Colors.blue.shade50,
              items: isBn
                  ? disease.approvedTreatmentBn
                  : disease.approvedTreatmentEn,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red.shade700,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isBn ? 'সতর্কতা ও নিরাপত্তা' : 'Safety Note',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red.shade800,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isBn ? disease.safetyNoteBn : disease.safetyNoteEn,
                          style: TextStyle(
                            color: Colors.red.shade900,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required List<String> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 15,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: Color(0xFF1F2A22),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final filtered = _filterDiseases();

        return Scaffold(
          backgroundColor: AppColors.cardOffWhite,
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'ফসলের রোগ ও প্রতিকার' : 'Crop Disease Information',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: Column(
            children: [
              // সার্চ বক্স
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: isBn
                        ? 'রোগ বা ফসলের নাম লিখুন (যেমন: ধান, ব্লাস্ট, আলু)...'
                        : 'Search disease or crop (e.g., Rice, Blast, Potato)...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              // ফসল ক্যাটাগরি ফিল্টার চিপস
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: CropDiseaseDatabase.cropCategories.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = CropDiseaseDatabase.cropCategories[index];
                    final isSelected = _selectedCropKey == cat['key'];
                    return ChoiceChip(
                      label: Text(isBn ? cat['bn']! : cat['en']!),
                      selected: isSelected,
                      selectedColor: AppColors.primaryGreen,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.primaryGreen,
                        fontWeight: FontWeight.w600,
                      ),
                      backgroundColor: Colors.white,
                      onSelected: (_) =>
                          setState(() => _selectedCropKey = cat['key']!),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              // অফলাইন গাইড ব্যানার
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        size: 18,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isBn
                              ? 'BRRI / BARI / IRRI / FAO নির্দেশিকা (অফলাইনেও পড়া যাবে)'
                              : 'BRRI / BARI / IRRI / FAO Verified (Available Offline)',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // রোগের তালিকা
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          isBn
                              ? 'কোনো রোগের তথ্য পাওয়া যায়নি।'
                              : 'No matching crop disease found.',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final d = filtered[index];
                          final sevColor = _severityColor(d.severity);
                          return Card(
                            elevation: 2,
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _showDiseaseDetails(d, isBn),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryGreen
                                                .withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            isBn ? d.cropBn : d.cropEn,
                                            style: const TextStyle(
                                              color: AppColors.primaryGreen,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: sevColor.withValues(
                                              alpha: 0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            _severityLabel(d.severity, isBn),
                                            style: TextStyle(
                                              color: sevColor,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          d.sourceTag,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      isBn ? d.diseaseNameBn : d.diseaseNameEn,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1B2E1E),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isBn
                                          ? d.symptomsBn.first
                                          : d.symptomsEn.first,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Text(
                                          isBn
                                              ? d.pathogenTypeBn
                                              : d.pathogenTypeEn,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          isBn
                                              ? 'বিস্তারিত দেখুন →'
                                              : 'View Details →',
                                          style: const TextStyle(
                                            color: AppColors.primaryGreen,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
