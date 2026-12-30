import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/constants/bd_locations.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';
import '../data/market_price_repository.dart';
import '../models/market_price_model.dart';

class MarketPriceScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const MarketPriceScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<MarketPriceScreen> createState() => _MarketPriceScreenState();
}

class _MarketPriceScreenState extends State<MarketPriceScreen> {
  final MarketPriceRepository _repository = MarketPriceRepository();
  final TextEditingController _searchController = TextEditingController();

  String _selectedZillaFilter = 'All';
  String _selectedCategoryFilter = 'All';
  String _searchQuery = '';
  bool _onlyMyArea = true;

  static const List<_CropPreset> _quickCropPresets = [
    _CropPreset('আমন ধান', 'Aman Paddy', 'Grain'),
    _CropPreset('বোরো ধান', 'Boro Paddy', 'Grain'),
    _CropPreset('পাট', 'Jute', 'CashCrop'),
    _CropPreset('সরিষা', 'Mustard', 'CashCrop'),
    _CropPreset('আদা', 'Ginger', 'Spice'),
    _CropPreset('কাঁচা হলুদ', 'Raw Turmeric', 'Spice'),
    _CropPreset('পেঁয়াজ', 'Onion', 'Spice'),
    _CropPreset('রসুন', 'Garlic', 'Spice'),
    _CropPreset('আলু', 'Potato', 'Vegetable'),
    _CropPreset('বেগুন', 'Brinjal', 'Vegetable'),
    _CropPreset('কাঁচা মরিচ', 'Green Chili', 'Spice'),
  ];

  @override
  void initState() {
    super.initState();
    _selectedZillaFilter = BdLocations.zillas.contains(widget.user.zilla)
        ? widget.user.zilla
        : 'All';
    _onlyMyArea = _selectedZillaFilter != 'All';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _logMarketAuditAction({
    required String action,
    required String details,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('admin_audit_logs').add({
        'actorUid': widget.user.uid,
        'actorName': widget.user.name,
        'actorRole': widget.user.isSuperAdmin ? 'SuperAdmin' : 'SubAdmin',
        'action': action,
        'details':
            '${widget.user.name} (${widget.user.isSuperAdmin ? "SuperAdmin" : "SubAdmin"}) -> $details',
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  String _getCategoryLabel(String category, bool isBn) {
    switch (category) {
      case 'Grain':
        return isBn ? 'শস্য (ধান/গম)' : 'Grain';
      case 'CashCrop':
        return isBn ? 'অর্থকরী (পাট/সরিষা)' : 'Cash Crop (Jute/Mustard)';
      case 'Vegetable':
        return isBn ? 'শাকসবজি' : 'Vegetable';
      case 'Spice':
        return isBn
            ? 'মসলা (আদা/হলুদ/পেঁয়াজ)'
            : 'Spice (Ginger/Turmeric/Onion)';
      case 'Fruit':
        return isBn ? 'ফলমূল' : 'Fruit';
      default:
        return isBn ? 'সব' : 'All';
    }
  }

  Future<void> _confirmAndDeletePrice(bool isBn, MarketPriceModel item) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isBn ? 'বাজারদর মুছে ফেলবেন?' : 'Delete Market Price?'),
        content: Text(
          isBn
              ? 'আপনি কি "${item.cropNameBn}" (${item.bazarName})-এর বাজারদর স্থায়ীভাবে মুছে ফেলতে চান?'
              : 'Are you sure you want to permanently delete "${item.cropNameEn}" (${item.bazarName})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isBn ? 'বাতিল' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isBn ? 'হ্যাঁ, মুছুন' : 'Yes, Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    await _repository.deleteMarketPrice(item.id);
    await _logMarketAuditAction(
      action: 'DELETE_MARKET_PRICE',
      details:
          'Deleted market price for ${item.cropNameBn} at ${item.bazarName}, ${item.upazila}, ${item.zilla}',
    );
  }

  Future<void> _showAddOrEditPriceSheet({
    required bool isBn,
    MarketPriceModel? existingItem,
  }) async {
    final formKey = GlobalKey<FormState>();
    final cropBnController = TextEditingController(
      text: existingItem?.cropNameBn ?? '',
    );
    final cropEnController = TextEditingController(
      text: existingItem?.cropNameEn ?? '',
    );
    final priceController = TextEditingController(
      text: existingItem != null ? existingItem.pricePerKg.toString() : '',
    );
    final prevPriceController = TextEditingController(
      text: existingItem != null
          ? existingItem.previousPricePerKg.toString()
          : '',
    );
    final bazarController = TextEditingController(
      text: existingItem?.bazarName ?? widget.user.union,
    );
    final adviceBnController = TextEditingController(
      text:
          existingItem?.sellingAdviceBn ??
          'বর্তমান বাজারদর স্থিতিশীল, বিক্রির জন্য উপযুক্ত সময়।',
    );
    final adviceEnController = TextEditingController(
      text:
          existingItem?.sellingAdviceEn ??
          'Market price is stable; good time to sell.',
    );

    String selectedCategory = existingItem?.category ?? 'Grain';
    final initialZilla = existingItem?.zilla ?? widget.user.zilla;
    String selectedZilla = BdLocations.zillas.contains(initialZilla)
        ? initialZilla
        : BdLocations.zillas.first;
    String selectedUpazila = existingItem?.upazila ?? widget.user.upazila;
    bool isSaving = false;

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (sheetContext) => StatefulBuilder(
          builder: (builderContext, setSheetState) {
            final upazilaList = BdLocations.getUpazilas(selectedZilla);
            final validUpazila = upazilaList.contains(selectedUpazila)
                ? selectedUpazila
                : (upazilaList.isNotEmpty ? upazilaList.first : '');

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(builderContext).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        existingItem == null
                            ? (isBn
                                  ? 'নতুন বাজারদর যোগ করুন'
                                  : 'Add New Market Price')
                            : (isBn
                                  ? 'বাজারদর আপডেট করুন'
                                  : 'Update Market Price'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.marketPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),

                      if (existingItem == null) ...[
                        Text(
                          isBn
                              ? 'দ্রুত ফসল নির্বাচন করুন (ট্যাপ করুন):'
                              : 'Quick Select Crop (Tap to fill):',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _quickCropPresets.map((preset) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ActionChip(
                                  backgroundColor: AppColors.marketBg,
                                  label: Text(
                                    isBn ? preset.bn : preset.en,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.marketPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed: () {
                                    setSheetState(() {
                                      cropBnController.text = preset.bn;
                                      cropEnController.text = preset.en;
                                      selectedCategory = preset.cat;
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: cropBnController,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'ফসলের নাম (বাংলা)'
                                    : 'Crop (Bangla)',
                                hintText: 'যেমন: পাট / আদা',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator: (v) =>
                                  v == null || v.isEmpty ? 'Required' : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: cropEnController,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'ফসলের নাম (Eng)'
                                    : 'Crop (English)',
                                hintText: 'e.g. Jute / Ginger',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator: (v) =>
                                  v == null || v.isEmpty ? 'Required' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: isBn ? 'ফসলের ধরন' : 'Crop Category',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items:
                            ['Grain', 'CashCrop', 'Spice', 'Vegetable', 'Fruit']
                                .map(
                                  (cat) => DropdownMenuItem<String>(
                                    value: cat,
                                    child: Text(
                                      _getCategoryLabel(cat, isBn),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedCategory = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: priceController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'আজকের দাম (৳/কেজি)'
                                    : 'Today (৳/Kg)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Valid number'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: prevPriceController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: isBn
                                    ? 'আগের দাম (৳/কেজি)'
                                    : 'Previous (৳/Kg)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              validator: (v) => double.tryParse(v ?? '') == null
                                  ? 'Valid number'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: selectedZilla,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: isBn ? 'জেলা' : 'Zilla',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              items: BdLocations.zillas
                                  .map(
                                    (z) => DropdownMenuItem<String>(
                                      value: z,
                                      child: Text(
                                        z,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setSheetState(() {
                                    selectedZilla = val;
                                    final list = BdLocations.getUpazilas(val);
                                    selectedUpazila = list.isNotEmpty
                                        ? list.first
                                        : '';
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: validUpazila.isNotEmpty
                                  ? validUpazila
                                  : null,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: isBn ? 'উপজেলা' : 'Upazila',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              items: upazilaList
                                  .map(
                                    (u) => DropdownMenuItem<String>(
                                      value: u,
                                      child: Text(
                                        u,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setSheetState(() => selectedUpazila = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: bazarController,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'স্থানীয় বাজারের নাম'
                              : 'Local Bazar Name',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: adviceBnController,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'বিক্রির পরামর্শ (বাংলা)'
                              : 'Selling Advice (Bangla)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: adviceEnController,
                        decoration: InputDecoration(
                          labelText: isBn
                              ? 'বিক্রির পরামর্শ (English)'
                              : 'Selling Advice (English)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.marketPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;
                                  setSheetState(() => isSaving = true);

                                  final sheetNavigator = Navigator.of(
                                    sheetContext,
                                  );
                                  final messenger = ScaffoldMessenger.of(
                                    builderContext,
                                  );

                                  try {
                                    final model = MarketPriceModel(
                                      id: existingItem?.id ?? '',
                                      cropNameBn: cropBnController.text.trim(),
                                      cropNameEn: cropEnController.text.trim(),
                                      category: selectedCategory,
                                      pricePerKg: double.parse(
                                        priceController.text.trim(),
                                      ),
                                      previousPricePerKg: double.parse(
                                        prevPriceController.text.trim(),
                                      ),
                                      zilla: selectedZilla,
                                      upazila: validUpazila,
                                      bazarName: bazarController.text.trim(),
                                      sellingAdviceBn: adviceBnController.text
                                          .trim(),
                                      sellingAdviceEn: adviceEnController.text
                                          .trim(),
                                      updatedAt: DateTime.now(),
                                      updatedBy: widget.user.name,
                                    );

                                    await _repository.addMarketPrice(model);

                                    await _logMarketAuditAction(
                                      action: existingItem == null
                                          ? 'ADD_MARKET_PRICE'
                                          : 'UPDATE_MARKET_PRICE',
                                      details:
                                          '${existingItem == null ? "Added" : "Updated"} market price for ${cropBnController.text.trim()} at ${bazarController.text.trim()}, $validUpazila, $selectedZilla (${priceController.text.trim()} ৳/Kg)',
                                    );

                                    sheetNavigator.pop();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isBn
                                              ? 'বাজারদর সফলভাবে প্রকাশিত হয়েছে!'
                                              : 'Market price published successfully!',
                                        ),
                                        backgroundColor: AppColors.primaryGreen,
                                      ),
                                    );
                                  } catch (e) {
                                    if (builderContext.mounted) {
                                      setSheetState(() => isSaving = false);
                                    }
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          e.toString().replaceAll(
                                            'Exception: ',
                                            '',
                                          ),
                                        ),
                                        backgroundColor: Colors.red.shade700,
                                      ),
                                    );
                                  }
                                },
                          child: isSaving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Text(
                                  isBn
                                      ? 'বাজারদর প্রকাশ করুন'
                                      : 'Publish Price',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    } finally {
      cropBnController.dispose();
      cropEnController.dispose();
      priceController.dispose();
      prevPriceController.dispose();
      bazarController.dispose();
      adviceBnController.dispose();
      adviceEnController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final bool isAdminMode =
            widget.user.isAdmin && widget.user.role == 'Admin';

        return Scaffold(
          backgroundColor: AppColors.cardOffWhite,
          appBar: AppBar(
            backgroundColor: AppColors.marketPrimary,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'আজকের বাজারদর তথ্য' : 'Live Market Price',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          floatingActionButton: widget.user.isAdmin
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.marketPrimary,
                  foregroundColor: Colors.white,
                  onPressed: () => _showAddOrEditPriceSheet(isBn: isBn),
                  icon: const Icon(Icons.add),
                  label: Text(isBn ? 'নতুন দর যোগ করুন' : 'Add Price'),
                )
              : null,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: isBn
                                ? 'ফসলের নাম খুঁজুন (ধান, পাট, সরিষা, আদা, হলুদ)...'
                                : 'Search crop (Paddy, Jute, Mustard, Ginger)...',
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
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onChanged: (val) => setState(
                            () => _searchQuery = val.trim().toLowerCase(),
                          ),
                        ),
                        const SizedBox(height: 10),

                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            FilterChip(
                              selected: _onlyMyArea,
                              selectedColor: AppColors.marketPrimary.withValues(
                                alpha: 0.2,
                              ),
                              label: Text(
                                isBn
                                    ? 'আমার জেলা (${widget.user.zilla})'
                                    : 'My Zilla (${widget.user.zilla})',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: _onlyMyArea
                                      ? AppColors.marketPrimary
                                      : Colors.black87,
                                ),
                              ),
                              onSelected: (val) {
                                setState(() {
                                  _onlyMyArea = true;
                                  _selectedZillaFilter =
                                      BdLocations.zillas.contains(
                                        widget.user.zilla,
                                      )
                                      ? widget.user.zilla
                                      : 'All';
                                });
                              },
                            ),
                            FilterChip(
                              selected: !_onlyMyArea,
                              selectedColor: AppColors.marketPrimary.withValues(
                                alpha: 0.2,
                              ),
                              label: Text(
                                isBn ? 'অন্য বাজার তুলনা' : 'Compare Bazars',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: !_onlyMyArea
                                      ? AppColors.marketPrimary
                                      : Colors.black87,
                                ),
                              ),
                              onSelected: (val) {
                                setState(() {
                                  _onlyMyArea = false;
                                  _selectedZillaFilter = 'All';
                                });
                              },
                            ),
                          ],
                        ),

                        if (!_onlyMyArea) ...[
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedZillaFilter,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: isBn
                                  ? 'তুলনার জন্য জেলা নির্বাচন করুন'
                                  : 'Select Zilla to Compare',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            items: ['All', ...BdLocations.zillas]
                                .map(
                                  (z) => DropdownMenuItem<String>(
                                    value: z,
                                    child: Text(
                                      z == 'All'
                                          ? (isBn
                                                ? 'সকল জেলা'
                                                : 'All Districts')
                                          : z,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedZillaFilter = val);
                              }
                            },
                          ),
                        ],

                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children:
                                [
                                  'All',
                                  'Grain',
                                  'CashCrop',
                                  'Spice',
                                  'Vegetable',
                                  'Fruit',
                                ].map((cat) {
                                  final selected =
                                      _selectedCategoryFilter == cat;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text(_getCategoryLabel(cat, isBn)),
                                      selected: selected,
                                      selectedColor: AppColors.marketPrimary,
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : Colors.black87,
                                        fontSize: 12,
                                      ),
                                      onSelected: (_) => setState(
                                        () => _selectedCategoryFilter = cat,
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: StreamBuilder<List<MarketPriceModel>>(
                      stream: _repository.getMarketPricesStream(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final allItems = snapshot.data ?? [];
                        final filteredItems = allItems.where((item) {
                          final matchesZilla =
                              _selectedZillaFilter == 'All' ||
                              item.zilla.toLowerCase() ==
                                  _selectedZillaFilter.toLowerCase();
                          final matchesCategory =
                              _selectedCategoryFilter == 'All' ||
                              item.category == _selectedCategoryFilter;
                          final matchesSearch =
                              _searchQuery.isEmpty ||
                              item.cropNameBn.toLowerCase().contains(
                                _searchQuery,
                              ) ||
                              item.cropNameEn.toLowerCase().contains(
                                _searchQuery,
                              ) ||
                              item.bazarName.toLowerCase().contains(
                                _searchQuery,
                              );
                          return matchesZilla &&
                              matchesCategory &&
                              matchesSearch;
                        }).toList();

                        if (filteredItems.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.storefront_outlined,
                                    size: 60,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    isBn
                                        ? 'এই এলাকায় এখনো কোনো বাজারদর যুক্ত করা হয়নি।'
                                        : 'No market prices found for this filter.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: filteredItems.length,
                          itemBuilder: (context, index) {
                            final item = filteredItems[index];
                            final diff = item.priceDifference;
                            final bool isPriceUp = diff > 0;
                            final bool isPriceDown = diff < 0;

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: AppColors
                                              .marketPrimary
                                              .withValues(alpha: 0.15),
                                          child: const Icon(
                                            Icons.eco,
                                            color: AppColors.marketPrimary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                isBn
                                                    ? item.cropNameBn
                                                    : item.cropNameEn,
                                                style: const TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                '📍 ${item.bazarName}, ${item.upazila}, ${item.zilla}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (widget.user.isAdmin ||
                                            isAdminMode) ...[
                                          IconButton(
                                            icon: const Icon(
                                              Icons.edit,
                                              color: Colors.blue,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                _showAddOrEditPriceSheet(
                                                  isBn: isBn,
                                                  existingItem: item,
                                                ),
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete,
                                              color: Colors.red,
                                              size: 20,
                                            ),
                                            onPressed: () =>
                                                _confirmAndDeletePrice(
                                                  isBn,
                                                  item,
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const Divider(height: 20),

                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isBn ? 'প্রতি কেজি দর' : 'Per Kg',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                              ),
                                            ),
                                            Text(
                                              '৳ ${item.pricePerKg.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.marketPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isBn
                                                  ? 'প্রতি মণ (৪০ কেজি)'
                                                  : 'Per Maund (40 Kg)',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey,
                                              ),
                                            ),
                                            Text(
                                              '৳ ${item.pricePerMaund.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isPriceUp
                                                ? Colors.green.shade50
                                                : (isPriceDown
                                                      ? Colors.red.shade50
                                                      : Colors.grey.shade100),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                isPriceUp
                                                    ? Icons.trending_up
                                                    : (isPriceDown
                                                          ? Icons.trending_down
                                                          : Icons
                                                                .trending_flat),
                                                size: 16,
                                                color: isPriceUp
                                                    ? Colors.green
                                                    : (isPriceDown
                                                          ? Colors.red
                                                          : Colors.grey),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                diff == 0
                                                    ? (isBn
                                                          ? 'স্থির'
                                                          : 'Stable')
                                                    : '${diff > 0 ? "+" : ""}৳${diff.toStringAsFixed(0)}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: isPriceUp
                                                      ? Colors.green
                                                      : (isPriceDown
                                                            ? Colors.red
                                                            : Colors.grey),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),

                                    if ((isBn
                                            ? item.sellingAdviceBn
                                            : item.sellingAdviceEn)
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.shade50,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: Colors.amber.shade200,
                                          ),
                                        ),
                                        child: Text(
                                          '💡 ${isBn ? item.sellingAdviceBn : item.sellingAdviceEn}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.brown,
                                          ),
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
            ),
          ),
        );
      },
    );
  }
}

class _CropPreset {
  final String bn;
  final String en;
  final String cat;

  const _CropPreset(this.bn, this.en, this.cat);
}
