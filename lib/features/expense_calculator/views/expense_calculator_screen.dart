import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';
import '../data/expense_repository.dart';
import '../models/expense_record_model.dart';

class ExpenseCalculatorScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;
  final ExpenseRepository? repository;

  const ExpenseCalculatorScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
    this.repository,
  });

  @override
  State<ExpenseCalculatorScreen> createState() =>
      _ExpenseCalculatorScreenState();
}

class _ExpenseCalculatorScreenState extends State<ExpenseCalculatorScreen> {
  late final ExpenseRepository _repo;

  final _cropCtrl = TextEditingController();
  final _landAreaCtrl = TextEditingController(text: '1');
  final _seedCtrl = TextEditingController(text: '0');
  final _fertilizerCtrl = TextEditingController(text: '0');
  final _laborCtrl = TextEditingController(text: '0');
  final _irrigationCtrl = TextEditingController(text: '0');
  final _otherCtrl = TextEditingController(text: '0');
  final _incomeCtrl = TextEditingController(text: '0');

  String _landUnit = 'Decimal';
  bool _isSaving = false;

  static const List<String> _landUnits = [
    'Decimal',
    'Katha',
    'Bigha',
    'Acre',
    'Hectare',
  ];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? ExpenseRepository();
    for (final ctrl in [
      _landAreaCtrl,
      _seedCtrl,
      _fertilizerCtrl,
      _laborCtrl,
      _irrigationCtrl,
      _otherCtrl,
      _incomeCtrl,
    ]) {
      ctrl.addListener(_onValuesChanged);
    }
  }

  void _onValuesChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    for (final ctrl in [
      _cropCtrl,
      _landAreaCtrl,
      _seedCtrl,
      _fertilizerCtrl,
      _laborCtrl,
      _irrigationCtrl,
      _otherCtrl,
      _incomeCtrl,
    ]) {
      ctrl.removeListener(_onValuesChanged);
      ctrl.dispose();
    }
    super.dispose();
  }

  double _parseNum(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0.0;

  double get _totalExpense =>
      _parseNum(_seedCtrl) +
      _parseNum(_fertilizerCtrl) +
      _parseNum(_laborCtrl) +
      _parseNum(_irrigationCtrl) +
      _parseNum(_otherCtrl);

  double get _netProfit => _parseNum(_incomeCtrl) - _totalExpense;

  String _unitLabel(String unit, bool isBn) {
    if (!isBn) return unit;
    switch (unit) {
      case 'Decimal':
        return 'শতাংশ';
      case 'Katha':
        return 'কাঠা';
      case 'Bigha':
        return 'বিঘা';
      case 'Acre':
        return 'একর';
      case 'Hectare':
        return 'হেক্টর';
      default:
        return unit;
    }
  }

  Future<void> _saveRecord(bool isBn) async {
    final crop = _cropCtrl.text.trim();
    if (crop.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn ? 'অনুগ্রহ করে ফসলের নাম লিখুন।' : 'Please enter crop name.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final record = ExpenseRecordModel(
        id: '',
        userId: widget.user.uid,
        cropName: crop,
        landUnit: _landUnit,
        landArea: _parseNum(_landAreaCtrl),
        seedCost: _parseNum(_seedCtrl),
        fertilizerCost: _parseNum(_fertilizerCtrl),
        laborCost: _parseNum(_laborCtrl),
        irrigationCost: _parseNum(_irrigationCtrl),
        otherCost: _parseNum(_otherCtrl),
        salesIncome: _parseNum(_incomeCtrl),
        createdAt: DateTime.now(),
      );

      await _repo.addExpense(record);
      if (!mounted) return;

      _cropCtrl.clear();
      _seedCtrl.text = '0';
      _fertilizerCtrl.text = '0';
      _laborCtrl.text = '0';
      _irrigationCtrl.text = '0';
      _otherCtrl.text = '0';
      _incomeCtrl.text = '0';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBn
                ? 'খরচ ও আয়ের হিসাব সংরক্ষণ করা হয়েছে।'
                : 'Expense record saved.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isBn ? 'সংরক্ষণ করা যায়নি: $e' : 'Failed to save: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final profit = _netProfit;
        final isProfit = profit >= 0;

        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'খরচ ও লাভ-ক্ষতির হিসাব' : 'Expense & Profit Calculator',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isProfit
                          ? [const Color(0xFF14532D), const Color(0xFF15803D)]
                          : [const Color(0xFF991B1B), const Color(0xFFDC2626)],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isBn ? 'লাইভ হিসাব সারসংক্ষেপ' : 'Live Summary',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _summaryMetric(
                            isBn ? 'মোট খরচ' : 'Total Cost',
                            '৳${_totalExpense.toStringAsFixed(0)}',
                          ),
                          _summaryMetric(
                            isBn ? 'বিক্রির আয়' : 'Sales Income',
                            '৳${_parseNum(_incomeCtrl).toStringAsFixed(0)}',
                          ),
                          _summaryMetric(
                            isProfit
                                ? (isBn ? 'নিট লাভ' : 'Net Profit')
                                : (isBn ? 'নিট ক্ষতি' : 'Net Loss'),
                            '৳${profit.abs().toStringAsFixed(0)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.shade100),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isBn ? 'নতুন হিসাব যুক্ত করুন' : 'Add New Record',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _cropCtrl,
                        decoration: InputDecoration(
                          labelText: isBn ? 'ফসলের নাম' : 'Crop Name',
                          hintText: isBn
                              ? 'যেমন: বোরো ধান, ভুট্টা'
                              : 'e.g., Boro Rice, Maize',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _landAreaCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: isBn ? 'জমির পরিমাণ' : 'Land Area',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              initialValue: _landUnit,
                              decoration: InputDecoration(
                                labelText: isBn ? 'একক' : 'Unit',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _landUnits
                                  .map(
                                    (u) => DropdownMenuItem(
                                      value: u,
                                      child: Text(_unitLabel(u, isBn)),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _landUnit = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _costField(
                              _seedCtrl,
                              isBn ? 'বীজ খরচ' : 'Seed Cost',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _costField(
                              _fertilizerCtrl,
                              isBn ? 'সার খরচ' : 'Fertilizer',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _costField(
                              _laborCtrl,
                              isBn ? 'শ্রমিক খরচ' : 'Labor Cost',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _costField(
                              _irrigationCtrl,
                              isBn ? 'সেচ খরচ' : 'Irrigation',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _costField(
                              _otherCtrl,
                              isBn ? 'অন্যান্য খরচ' : 'Other Cost',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _costField(
                              _incomeCtrl,
                              isBn ? 'বিক্রির আয়' : 'Sales Income',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : () => _saveRecord(isBn),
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
                          _isSaving
                              ? (isBn ? 'সংরক্ষণ হচ্ছে...' : 'Saving...')
                              : (isBn ? 'হিসাব সংরক্ষণ করুন' : 'Save Record'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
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
                const SizedBox(height: 18),
                Text(
                  isBn ? 'সংরক্ষিত হিসাবসমূহ' : 'Saved Records',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                StreamBuilder<List<ExpenseRecordModel>>(
                  stream: _repo.watchUserExpenses(widget.user.uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        isBn
                            ? 'হিসাব লোড করা যায়নি।'
                            : 'Failed to load records.',
                        style: TextStyle(color: Colors.red.shade700),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          isBn
                              ? 'এখনো কোনো হিসাব সংরক্ষণ করা হয়নি।'
                              : 'No saved expense records yet.',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      );
                    }

                    return Column(
                      children: items.map((item) {
                        final itemProfit = item.netProfit >= 0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.cropName} (${item.landArea} ${_unitLabel(item.landUnit, isBn)})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isBn
                                          ? 'খরচ: ৳${item.totalExpense.toStringAsFixed(0)}  •  আয়: ৳${item.salesIncome.toStringAsFixed(0)}'
                                          : 'Cost: ৳${item.totalExpense.toStringAsFixed(0)}  •  Income: ৳${item.salesIncome.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    Text(
                                      itemProfit
                                          ? (isBn
                                                ? 'লাভ: ৳${item.netProfit.toStringAsFixed(0)}'
                                                : 'Profit: ৳${item.netProfit.toStringAsFixed(0)}')
                                          : (isBn
                                                ? 'ক্ষতি: ৳${item.netProfit.abs().toStringAsFixed(0)}'
                                                : 'Loss: ৳${item.netProfit.abs().toStringAsFixed(0)}'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: itemProfit
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFFDC2626),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                                onPressed: () => _repo.deleteExpense(item.id),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _summaryMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _costField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixText: '৳',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        isDense: true,
      ),
    );
  }
}
