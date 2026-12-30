import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';
import '../data/inventory_repository.dart';
import '../models/inventory_item_model.dart';

class InventoryScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;
  final InventoryRepository? repository;

  const InventoryScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
    this.repository,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  late final InventoryRepository _repo;
  String _filterCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  static const List<String> _categories = [
    'Seed',
    'Fertilizer',
    'Pesticide',
    'Equipment',
    'Harvest',
  ];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? InventoryRepository();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _catLabel(String cat, bool isBn) {
    if (!isBn) return cat;
    switch (cat) {
      case 'All':
        return 'সব';
      case 'Seed':
        return 'বীজ';
      case 'Fertilizer':
        return 'সার';
      case 'Pesticide':
        return 'কীটনাশক';
      case 'Equipment':
        return 'যন্ত্রপাতি';
      case 'Harvest':
        return 'ফসল মজুদ';
      default:
        return cat;
    }
  }

  String _unitLabel(String unit, bool isBn) {
    if (!isBn) return unit;
    switch (unit) {
      case 'Kg':
        return 'কেজি';
      case 'Gram':
        return 'গ্রাম';
      case 'Liter':
        return 'লিটার';
      case 'Bag':
        return 'বস্তা';
      case 'Piece':
        return 'টি';
      default:
        return unit;
    }
  }

  IconData _catIcon(String cat) {
    switch (cat) {
      case 'Seed':
        return Icons.grain;
      case 'Fertilizer':
        return Icons.science_outlined;
      case 'Pesticide':
        return Icons.bug_report_outlined;
      case 'Equipment':
        return Icons.handyman_outlined;
      case 'Harvest':
        return Icons.inventory_2_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  String _fmt(double v) =>
      v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _openAddSheet(bool isBn) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddInventorySheet(
        isBn: isBn,
        userId: widget.user.uid,
        repo: _repo,
        catLabel: _catLabel,
        unitLabel: _unitLabel,
      ),
    );
  }

  void _openAdjustDialog(InventoryItemModel item, bool isDeduct, bool isBn) {
    showDialog<void>(
      context: context,
      builder: (_) => _AdjustStockDialog(
        item: item,
        isDeduct: isDeduct,
        isBn: isBn,
        unitLabel: _unitLabel(item.unit, isBn),
        onConfirm: (amount, note) async {
          final newQty = isDeduct
              ? (item.quantity - amount)
              : (item.quantity + amount);
          final safeNewQty = newQty < 0 ? 0.0 : newQty;

          try {
            await _repo.adjustQuantity(
              item: item,
              newQuantity: safeNewQty,
              newNote: note,
            );
            if (!mounted) return;

            // Show Low Stock Popup Alert if stock dropped to/below threshold
            if (isDeduct && safeNewQty <= item.lowStockThreshold) {
              _showLowStockPopup(item, safeNewQty, isBn);
            }
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isBn ? 'আপডেট করা যায়নি: $e' : 'Failed to update: $e',
                ),
              ),
            );
          }
        },
      ),
    );
  }

  void _showLowStockPopup(
    InventoryItemModel item,
    double currentQty,
    bool isBn,
  ) {
    final unit = _unitLabel(item.unit, isBn);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: Colors.red.shade700,
              size: 28,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isBn ? 'মজুদ শেষ হওয়ার সতর্কতা!' : 'Low Stock Warning!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          currentQty <= 0
              ? (isBn
                    ? '"${item.name}" একদম শেষ হয়ে গেছে! দ্রুত নতুন করে মজুদ করুন।'
                    : '"${item.name}" is now out of stock! Please restock soon.')
              : (isBn
                    ? '"${item.name}"-এর মজুদ কমে ${_fmt(currentQty)} $unit হয়ে গেছে (সতর্কতা সীমা: ${_fmt(item.lowStockThreshold)} $unit)।'
                    : '"${item.name}" is down to ${_fmt(currentQty)} $unit (alert limit: ${_fmt(item.lowStockThreshold)} $unit).'),
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isBn ? 'পরে দেখব' : 'Later'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _openAdjustDialog(item, false, isBn);
            },
            icon: const Icon(Icons.add, size: 18),
            label: Text(isBn ? 'এখনই যোগ করুন' : 'Restock Now'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSafe(String id, bool isBn) async {
    try {
      await _repo.deleteItem(id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isBn ? 'মুছে ফেলা যায়নি: $e' : 'Failed to delete: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final filters = ['All', ..._categories];

        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'খামার মজুদ (Inventory)' : 'Farm Inventory',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddSheet(isBn),
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: Text(isBn ? 'নতুন মজুদ' : 'Add Stock'),
          ),
          body: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: isBn ? 'পণ্য খুঁজুন...' : 'Search items...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 0,
                      horizontal: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                  ),
                ),
              ),
              // Category Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                child: Row(
                  children: filters.map((cat) {
                    final selected = _filterCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_catLabel(cat, isBn)),
                        selected: selected,
                        selectedColor: AppColors.primaryGreen,
                        labelStyle: TextStyle(
                          color: selected
                              ? Colors.white
                              : const Color(0xFF0F172A),
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) =>
                            setState(() => _filterCategory = cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: StreamBuilder<List<InventoryItemModel>>(
                  stream: _repo.watchUserInventory(widget.user.uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          isBn
                              ? 'মজুদ তালিকা লোড করা যায়নি।'
                              : 'Failed to load inventory.',
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final allItems = snapshot.data ?? [];
                    final lowStockCount = allItems
                        .where((i) => i.isLowStock)
                        .length;

                    final items = allItems.where((i) {
                      final matchCat =
                          _filterCategory == 'All' ||
                          i.category == _filterCategory;
                      final matchQuery =
                          _searchQuery.isEmpty ||
                          i.name.toLowerCase().contains(_searchQuery);
                      return matchCat && matchQuery;
                    }).toList();

                    if (items.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 56,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isBn
                                  ? 'কোনো মজুদ পণ্য পাওয়া যায়নি।'
                                  : 'No inventory items found.',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 88),
                      children: [
                        if (lowStockCount > 0)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.red.shade700,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    isBn
                                        ? '$lowStockCount টি পণ্যের মজুদ কমে গেছে!'
                                        : '$lowStockCount item(s) are low in stock!',
                                    style: TextStyle(
                                      color: Colors.red.shade800,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ...items.map((item) => _buildItemCard(item, isBn)),
                      ],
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

  Widget _buildItemCard(InventoryItemModel item, bool isBn) {
    final unit = _unitLabel(item.unit, isBn);
    final usedQty = (item.maxCapacity - item.quantity).clamp(
      0.0,
      item.maxCapacity,
    );
    final pct = (item.stockRatio * 100).round();

    Color barColor = const Color(0xFF16A34A); // Green (healthy)
    if (item.isOutOfStock) {
      barColor = const Color(0xFFDC2626); // Red
    } else if (item.isLowStock) {
      barColor = const Color(0xFFEA580C); // Orange
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isLowStock ? Colors.red.shade200 : Colors.grey.shade200,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: item.isLowStock
                    ? Colors.red.shade50
                    : const Color(0xFFF0FDF4),
                child: Icon(
                  _catIcon(item.category),
                  color: item.isLowStock
                      ? Colors.red.shade700
                      : AppColors.primaryGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${_catLabel(item.category, isBn)} • ${isBn ? 'সর্বোচ্চ' : 'Max'} ${_fmt(item.maxCapacity)} $unit',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.isLowStock)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.isOutOfStock
                        ? (isBn ? 'শেষ' : 'Empty')
                        : (isBn ? 'কম মজুদ' : 'Low Stock'),
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 20,
                ),
                onPressed: () => _deleteSafe(item.id, isBn),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Stacked Stock Bar (Remaining vs Used)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (item.stockRatio > 0)
                    Expanded(
                      flex: (item.stockRatio * 1000).round().clamp(1, 1000),
                      child: Container(color: barColor),
                    ),
                  if (item.stockRatio < 1.0)
                    Expanded(
                      flex: ((1.0 - item.stockRatio) * 1000).round().clamp(
                        1,
                        1000,
                      ),
                      child: Container(color: Colors.grey.shade200),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isBn
                    ? 'বাকি আছে: ${_fmt(item.quantity)} $unit ($pct%)'
                    : 'Remaining: ${_fmt(item.quantity)} $unit ($pct%)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: barColor,
                ),
              ),
              Text(
                isBn
                    ? 'ব্যবহৃত: ${_fmt(usedQty)} $unit'
                    : 'Used: ${_fmt(usedQty)} $unit',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Custom Use / Restock Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: item.quantity <= 0
                      ? null
                      : () => _openAdjustDialog(item, true, isBn),
                  icon: const Icon(Icons.remove_circle_outline, size: 18),
                  label: Text(isBn ? 'ব্যবহার করুন' : 'Use Stock'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC2410C),
                    side: const BorderSide(color: Color(0xFFFDBA74)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openAdjustDialog(item, false, isBn),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text(isBn ? 'মজুদ যোগ' : 'Restock'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (item.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${isBn ? 'নোট' : 'Note'}: ${item.notes}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dialog for entering exact amount to Use or Restock
class _AdjustStockDialog extends StatefulWidget {
  final InventoryItemModel item;
  final bool isDeduct;
  final bool isBn;
  final String unitLabel;
  final Future<void> Function(double amount, String? note) onConfirm;

  const _AdjustStockDialog({
    required this.item,
    required this.isDeduct,
    required this.isBn,
    required this.unitLabel,
    required this.onConfirm,
  });

  @override
  State<_AdjustStockDialog> createState() => _AdjustStockDialogState();
}

class _AdjustStockDialogState extends State<_AdjustStockDialog> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isBn ? 'সঠিক পরিমাণ লিখুন।' : 'Enter a valid amount.',
          ),
        ),
      );
      return;
    }

    if (widget.isDeduct && amount > widget.item.quantity) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isBn
                ? 'মজুদের চেয়ে বেশি পরিমাণ ব্যবহার করা যাবে না!'
                : 'Cannot use more than available stock!',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    await widget.onConfirm(
      amount,
      _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isBn = widget.isBn;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        widget.isDeduct
            ? (isBn
                  ? '${widget.item.name} ব্যবহার করুন'
                  : 'Use ${widget.item.name}')
            : (isBn
                  ? '${widget.item.name} যোগ করুন'
                  : 'Restock ${widget.item.name}'),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amountCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: isBn
                  ? 'পরিমাণ (${widget.unitLabel})'
                  : 'Amount (${widget.unitLabel})',
              hintText: isBn ? 'যেমন: 2.5 বা 10' : 'e.g., 2.5 or 10',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(
              labelText: isBn
                  ? 'কারণ / নোট (ঐচ্ছিক)'
                  : 'Reason / Note (optional)',
              hintText: widget.isDeduct
                  ? (isBn
                        ? 'যেমন: ধান ক্ষেতে প্রয়োগ'
                        : 'e.g., Applied to rice field')
                  : (isBn
                        ? 'যেমন: বাজার থেকে নতুন কেনা'
                        : 'e.g., Bought from market'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(isBn ? 'বাতিল' : 'Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.isDeduct
                ? const Color(0xFFC2410C)
                : AppColors.primaryGreen,
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(isBn ? 'নিশ্চিত করুন' : 'Confirm'),
        ),
      ],
    );
  }
}

/// Safe Add Inventory Bottom Sheet
class _AddInventorySheet extends StatefulWidget {
  final bool isBn;
  final String userId;
  final InventoryRepository repo;
  final String Function(String, bool) catLabel;
  final String Function(String, bool) unitLabel;

  const _AddInventorySheet({
    required this.isBn,
    required this.userId,
    required this.repo,
    required this.catLabel,
    required this.unitLabel,
  });

  @override
  State<_AddInventorySheet> createState() => _AddInventorySheetState();
}

class _AddInventorySheetState extends State<_AddInventorySheet> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController(text: '5');
  final _notesCtrl = TextEditingController();

  String _selectedCat = 'Seed';
  String _selectedUnit = 'Kg';
  bool _isSaving = false;

  static const List<String> _categories = [
    'Seed',
    'Fertilizer',
    'Pesticide',
    'Equipment',
    'Harvest',
  ];
  static const List<String> _units = ['Kg', 'Gram', 'Liter', 'Bag', 'Piece'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _thresholdCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final qty = double.tryParse(_qtyCtrl.text.trim());
    final threshold = double.tryParse(_thresholdCtrl.text.trim()) ?? 5.0;

    if (name.isEmpty || qty == null || qty < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isBn
                ? 'সঠিক নাম এবং পরিমাণ লিখুন।'
                : 'Please enter valid name and quantity.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.repo.addItem(
        InventoryItemModel(
          id: '',
          userId: widget.userId,
          name: name,
          category: _selectedCat,
          quantity: qty,
          maxCapacity: qty > 0 ? qty : 10.0,
          unit: _selectedUnit,
          lowStockThreshold: threshold,
          notes: _notesCtrl.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isBn ? 'সংরক্ষণ করা যায়নি: $e' : 'Failed to save: $e',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBn = widget.isBn;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isBn ? 'নতুন মজুদ যোগ করুন' : 'Add Inventory Item',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: isBn ? 'পণ্যের নাম' : 'Item Name',
                hintText: isBn
                    ? 'যেমন: ইউরিয়া সার, ব্রি-২৮ বীজ'
                    : 'e.g., Urea Fertilizer, BRRI-28 Seed',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCat,
                    decoration: InputDecoration(
                      labelText: isBn ? 'ক্যাটাগরি' : 'Category',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: _categories
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(widget.catLabel(c, isBn)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCat = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedUnit,
                    decoration: InputDecoration(
                      labelText: isBn ? 'একক' : 'Unit',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: _units
                        .map(
                          (u) => DropdownMenuItem<String>(
                            value: u,
                            child: Text(widget.unitLabel(u, isBn)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedUnit = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: isBn ? 'পরিমাণ' : 'Quantity',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _thresholdCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: isBn ? 'কম মজুদ সতর্কতা' : 'Low Stock Alert',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: isBn ? 'নোট (ঐচ্ছিক)' : 'Notes (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                isBn ? 'মজুদ সেভ করুন' : 'Save Item',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
