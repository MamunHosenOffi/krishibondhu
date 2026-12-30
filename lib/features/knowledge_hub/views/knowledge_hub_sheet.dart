import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../localization/app_strings.dart';
import '../data/knowledge_hub_repository.dart';
import '../models/agri_tip_model.dart';

class KnowledgeHubSheet extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final bool isAdmin;

  const KnowledgeHubSheet({
    super.key,
    required this.isBanglaNotifier,
    this.isAdmin = false,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueNotifier<bool> isBanglaNotifier,
    bool isAdmin = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KnowledgeHubSheet(
        isBanglaNotifier: isBanglaNotifier,
        isAdmin: isAdmin,
      ),
    );
  }

  @override
  State<KnowledgeHubSheet> createState() => _KnowledgeHubSheetState();
}

class _KnowledgeHubSheetState extends State<KnowledgeHubSheet> {
  final KnowledgeHubRepository _repository = KnowledgeHubRepository();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _filterIndex = 0; // 0: All, 1: Bangladesh, 2: International, 3: Admin

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openPdf(String url, bool isBn) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn ? 'PDF লিংক ওপেন করা যায়নি।' : 'Could not open PDF link.',
          ),
        ),
      );
    }
  }

  Future<void> _showAddTipDialog(bool isBn) async {
    final titleBnCtrl = TextEditingController();
    final titleEnCtrl = TextEditingController();
    final descBnCtrl = TextEditingController();
    final descEnCtrl = TextEditingController();
    final pdfCtrl = TextEditingController();
    final tagsCtrl = TextEditingController();
    bool isIntl = false;

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              isBn ? 'নতুন আর্টিকেল / PDF যোগ করুন' : 'Add Article / PDF',
              style: const TextStyle(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleBnCtrl,
                    decoration: InputDecoration(
                      labelText: isBn ? 'শিরোনাম (বাংলা)' : 'Title (Bangla)',
                    ),
                  ),
                  TextField(
                    controller: titleEnCtrl,
                    decoration: InputDecoration(
                      labelText: isBn ? 'শিরোনাম (ইংরেজি)' : 'Title (English)',
                    ),
                  ),
                  TextField(
                    controller: descBnCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: isBn
                          ? 'বিবরণ (বাংলা)'
                          : 'Description (Bangla)',
                    ),
                  ),
                  TextField(
                    controller: descEnCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: isBn
                          ? 'বিবরণ (ইংরেজি)'
                          : 'Description (English)',
                    ),
                  ),
                  TextField(
                    controller: pdfCtrl,
                    decoration: InputDecoration(
                      labelText: isBn
                          ? 'PDF লিংক (ঐচ্ছিক)'
                          : 'PDF URL (Optional)',
                    ),
                  ),
                  TextField(
                    controller: tagsCtrl,
                    decoration: InputDecoration(
                      labelText: isBn
                          ? 'সার্চ কীওয়ার্ড (কমা দিয়ে)'
                          : 'Search tags (comma separated)',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isBn ? 'আন্তর্জাতিক রিসোর্স?' : 'International resource?',
                      style: const TextStyle(fontSize: 13),
                    ),
                    value: isIntl,
                    onChanged: (v) => setLocal(() => isIntl = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isBn ? 'বাতিল' : 'Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (titleBnCtrl.text.trim().isEmpty) return;
                  final tags = tagsCtrl.text
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();

                  await _repository.addAgriTip(
                    AgriTipModel(
                      id: '',
                      titleBn: titleBnCtrl.text.trim(),
                      titleEn: titleEnCtrl.text.trim().isEmpty
                          ? titleBnCtrl.text.trim()
                          : titleEnCtrl.text.trim(),
                      descriptionBn: descBnCtrl.text.trim(),
                      descriptionEn: descEnCtrl.text.trim().isEmpty
                          ? descBnCtrl.text.trim()
                          : descEnCtrl.text.trim(),
                      categoryBn: 'অ্যাডমিন গাইড',
                      categoryEn: 'Admin Guide',
                      sourceName: 'Admin',
                      pdfUrl: pdfCtrl.text.trim(),
                      tags: tags,
                      isInternational: isIntl,
                      createdAt: DateTime.now(),
                    ),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(isBn ? 'সেভ করুন' : 'Save'),
              ),
            ],
          ),
        ),
      );
    } finally {
      titleBnCtrl.dispose();
      titleEnCtrl.dispose();
      descBnCtrl.dispose();
      descEnCtrl.dispose();
      pdfCtrl.dispose();
      tagsCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final s = AppStrings(isBangla: isBn);

        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppColors.primaryGreen,
                          child: Icon(Icons.menu_book, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.knowledgeHub,
                                style: const TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              Text(
                                isBn
                                    ? 'বাংলাদেশ ও আন্তর্জাতিক PDF গাইড'
                                    : 'Bangladesh & International PDF Guides',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.isAdmin)
                          IconButton(
                            tooltip: isBn ? 'নতুন যোগ করুন' : 'Add New',
                            icon: const Icon(
                              Icons.add_circle,
                              color: AppColors.primaryGreen,
                            ),
                            onPressed: () => _showAddTipDialog(isBn),
                          ),
                        IconButton(
                          tooltip: s.close,
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.trim()),
                      decoration: InputDecoration(
                        hintText: isBn
                            ? 'ধান, ব্লাস্ট, কম্পোস্ট, PDF আর্টিকেল খুঁজুন...'
                            : 'Search rice, blast, compost, PDF articles...',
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
                        fillColor: AppColors.cardOffWhite,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        _filterChip(0, isBn ? 'সবগুলো' : 'All'),
                        const SizedBox(width: 8),
                        _filterChip(1, isBn ? 'বাংলাদেশ' : 'Bangladesh'),
                        const SizedBox(width: 8),
                        _filterChip(2, isBn ? 'আন্তর্জাতিক' : 'International'),
                        const SizedBox(width: 8),
                        _filterChip(3, isBn ? 'অ্যাডমিন টিপস' : 'Admin Tips'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: StreamBuilder<List<AgriTipModel>>(
                      stream: _repository.streamAgriTips(),
                      builder: (context, snapshot) {
                        final adminTips = snapshot.data ?? const [];
                        final allTips = [
                          ...adminTips,
                          ...KnowledgeHubRepository.officialResources,
                        ];

                        final filtered = allTips.where((tip) {
                          if (_filterIndex == 1 && tip.isInternational) {
                            return false;
                          }
                          if (_filterIndex == 2 && !tip.isInternational) {
                            return false;
                          }
                          if (_filterIndex == 3 && tip.sourceName != 'Admin') {
                            return false;
                          }
                          return tip.matchesQuery(_searchQuery);
                        }).toList();

                        if (filtered.isEmpty) {
                          return Center(
                            child: Text(
                              s.noData,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          );
                        }

                        return ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final tip = filtered[index];
                            final hasPdf =
                                tip.pdfUrl != null && tip.pdfUrl!.isNotEmpty;

                            return Card(
                              elevation: 2,
                              color: AppColors.cardOffWhite,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: tip.isInternational
                                                ? Colors.indigo.withValues(
                                                    alpha: 0.12,
                                                  )
                                                : AppColors.primaryGreen
                                                      .withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            tip.sourceName,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: tip.isInternational
                                                  ? Colors.indigo
                                                  : AppColors.primaryGreen,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          tip.category(isBn),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      tip.title(isBn),
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      tip.description(isBn),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.45,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                    if (hasPdf) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        height: 36,
                                        child: OutlinedButton.icon(
                                          icon: const Icon(
                                            Icons.picture_as_pdf_rounded,
                                            size: 18,
                                            color: Colors.redAccent,
                                          ),
                                          label: Text(
                                            isBn
                                                ? 'PDF / গাইড খুলুন'
                                                : 'Open PDF / Guide',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          onPressed: () =>
                                              _openPdf(tip.pdfUrl!, isBn),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _filterChip(int index, String label) {
    final selected = _filterIndex == index;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.primaryGreen,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => setState(() => _filterIndex = index),
    );
  }
}
