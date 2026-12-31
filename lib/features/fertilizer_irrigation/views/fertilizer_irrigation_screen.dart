import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../core/services/krishi_ai_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';

typedef FertMap = Map<String, dynamic>;

class _FertPlanEntry {
  final DocumentReference<FertMap>? ref;
  final FertMap data;
  final String? localId;

  const _FertPlanEntry({this.ref, required this.data, this.localId});
}

class _CropGuide {
  final String name;
  final String sourceLabelBn;
  final String sourceLabelEn;
  final double ureaPer33;
  final double tspPer33;
  final double mopPer33;
  final double gypsumPer33;
  final String fertSummaryBn;
  final String fertSummaryEn;
  final String usageGuideBn;
  final String usageGuideEn;
  final String irrigationTimingBn;
  final String irrigationTimingEn;
  final bool isRice;

  const _CropGuide({
    required this.name,
    required this.sourceLabelBn,
    required this.sourceLabelEn,
    required this.ureaPer33,
    required this.tspPer33,
    required this.mopPer33,
    required this.gypsumPer33,
    required this.fertSummaryBn,
    required this.fertSummaryEn,
    required this.usageGuideBn,
    required this.usageGuideEn,
    required this.irrigationTimingBn,
    required this.irrigationTimingEn,
    this.isRice = false,
  });
}

const _builtInGuides = [
  {
    'keywords': [
      'ব্রি ধান-২৯',
      'ব্রি ধান ২৯',
      'ব্রি ধান-৫৮',
      'ব্রি ধান-৮৯',
      'ব্রি ধান-৯২',
      'বঙ্গবন্ধু ধান১০০',
      'বিনাধান-১৪',
      'বিনাধান-১৮',
      'brri dhan29',
      'brri dhan89',
    ],
    'name': 'বোরো ধান গ্রুপ-১ (ব্রি ধান-২৯/৫৮/৮৯/৯২)',
    'isRice': true,
    'urea': 25.0,
    'tsp': 6.3,
    'mop': 16.0,
    'gypsum': 0.0,
    'fertBn':
        'ইউরিয়া (১৭–৩৪ কেজি), টিএসপি (৪.৭–৮ কেজি), এমওপি (১১–২১ কেজি) [BARC 2024]',
    'fertEn': 'Urea (17–34 kg), TSP (4.7–8 kg), MoP (11–21 kg) [BARC 2024]',
    'usageBn':
        'BARC 2024 (মধ্যম উর্বরতা): জমি তৈরির সময় টিএসপি ও এমওপি দিন। ইউরিয়া ৩ বারে (৩৩% + ৩৩% + ৩৩%) উপরিপ্রয়োগ করুন।',
    'usageEn':
        'BARC 2024 (Medium fertility): Apply TSP & MoP at land prep. Split Urea into 3 equal doses (33% + 33% + 33%).',
    'irrBn':
        'রোপণের প্রথম ১৫ দিন ২–৩ সেমি পানি রাখুন। এরপর পর্যায়ক্রমে ভেজা ও শুকনো (AWD) পদ্ধতিতে সেচ দিন।',
    'irrEn':
        'Keep 2–3 cm water for the first 15 days, then follow Alternate Wetting and Drying (AWD).',
  },
  {
    'keywords': [
      'ব্রি ধান-২৮',
      'ব্রি ধান ২৮',
      'ব্রি ধান-৫০',
      'ব্রি ধান-৬৩',
      'ব্রি ধান-৬৭',
      'ব্রি ধান-৮১',
      'ব্রি ধান-৮৮',
      'বোরো',
      'ধান',
      'rice',
      'boro',
    ],
    'name': 'বোরো ধান গ্রুপ-২ (ব্রি ধান-২৮/৫০/৬৩/৮১/৮৮)',
    'isRice': true,
    'urea': 20.5,
    'tsp': 5.3,
    'mop': 13.0,
    'gypsum': 0.0,
    'fertBn':
        'ইউরিয়া (১৪–২৭ কেজি), টিএসপি (৪–৬.৭ কেজি), এমওপি (৮.৯–১৭ কেজি) [BARC 2024]',
    'fertEn': 'Urea (14–27 kg), TSP (4–6.7 kg), MoP (8.9–17 kg) [BARC 2024]',
    'usageBn':
        'BARC 2024 (মধ্যম উর্বরতা): জমি তৈরির সময় টিএসপি ও এমওপি দিন। ইউরিয়া ৩ বারে (৩৩% + ৩৩% + ৩৩%) উপরিপ্রয়োগ করুন।',
    'usageEn':
        'BARC 2024 (Medium fertility): Apply TSP & MoP at land prep. Split Urea into 3 equal doses (33% + 33% + 33%).',
    'irrBn':
        'রোপণের প্রথম ১৫ দিন ২–৩ সেমি পানি রাখুন। এরপর পর্যায়ক্রমে ভেজা ও শুকনো (AWD) পদ্ধতিতে সেচ দিন।',
    'irrEn':
        'Keep 2–3 cm water for the first 15 days, then follow Alternate Wetting and Drying (AWD).',
  },
  {
    'keywords': ['আমন', 'রোপা আমন', 'aman', 't. aman'],
    'name': 'রোপা আমন ধান (T. Aman Rice)',
    'isRice': true,
    'urea': 13.0,
    'tsp': 5.0,
    'mop': 11.3,
    'gypsum': 0.0,
    'fertBn': 'ইউরিয়া (৯–১৭ কেজি), এমওপি (৭.৫–১৫ কেজি) [BARC 2024]',
    'fertEn': 'Urea (9–17 kg), MoP (7.5–15 kg) [BARC 2024]',
    'usageBn':
        'BARC 2024 (মধ্যম উর্বরতা): জমি তৈরির সময় টিএসপি ও এমওপি দিন। ইউরিয়া ৩ কিস্তিতে প্রয়োগ করুন।',
    'usageEn':
        'BARC 2024 (Medium fertility): Apply TSP & MoP at land prep and Urea in 3 split doses.',
    'irrBn': 'বৃষ্টিনির্ভর ফসল; খরা হলে বা শীষ আসার সময় সম্পূরক সেচ দিন।',
    'irrEn':
        'Mostly rain-fed; provide supplemental irrigation during dry spells or panicle initiation.',
  },
  {
    'keywords': ['আদা', 'ginger'],
    'name': 'আদা (Ginger)',
    'isRice': false,
    'urea': 20.0,
    'tsp': 15.0,
    'mop': 16.0,
    'gypsum': 0.0,
    'fertBn':
        'ইউরিয়া (১৩–২৬ কেজি), টিএসপি (১১–২০ কেজি), এমওপি (১১–২১ কেজি) [BARC 2024]',
    'fertEn': 'Urea (13–26 kg), TSP (11–20 kg), MoP (11–21 kg) [BARC 2024]',
    'usageBn':
        'BARC 2024 (মধ্যম উর্বরতা): ইউরিয়া ২ বারে (৫০% + ৫০%) প্রয়োগ করুন।',
    'usageEn':
        'BARC 2024 (Medium fertility): Apply Urea in 2 equal splits (50% + 50%).',
    'irrBn': 'মাটিতে রসের অভাব হলে হালকা সেচ দিন এবং জলাবদ্ধতা এড়িয়ে চলুন।',
    'irrEn':
        'Irrigate lightly when soil moisture is low and prevent waterlogging.',
  },
  {
    'keywords': ['বরবটি', 'yardlong', 'bean'],
    'name': 'বরবটি (Yardlong Bean)',
    'isRice': false,
    'urea': 5.4,
    'tsp': 7.3,
    'mop': 5.8,
    'gypsum': 0.0,
    'fertBn':
        'ইউরিয়া (৩.৮–৭ কেজি), টিএসপি (৫.৩–৯.৩ কেজি), এমওপি (৪–৭.৫ কেজি) [BARC 2024]',
    'fertEn': 'Urea (3.8–7 kg), TSP (5.3–9.3 kg), MoP (4–7.5 kg) [BARC 2024]',
    'usageBn':
        'BARC 2024: ইউরিয়া ২ বারে (৫০% + ৫০%) দিন। রাইজোবিয়াম টিকা ব্যবহার করলে নাইট্রোজেন (ইউরিয়া) সার দেবেন না।',
    'usageEn':
        'BARC 2024: Split Urea (50% + 50%). Do not apply Urea if Rhizobium inoculum is used.',
    'irrBn': 'শুকনো মৌসুমে প্রতি ৭–১০ দিন পর পর হালকা সেচ দিন।',
    'irrEn': 'Provide light irrigation every 7–10 days during dry season.',
  },
  {
    'keywords': ['ওট', 'oat'],
    'name': 'ওট / পশুখাদ্য (Oat)',
    'isRice': false,
    'urea': 6.7,
    'tsp': 3.3,
    'mop': 1.7,
    'gypsum': 0.0,
    'fertBn':
        'ইউরিয়া (৪.৭–৮.৭ কেজি), টিএসপি (২.৭–৪ কেজি), এমওপি (১.৩–২.১ কেজি) [BARC 2024]',
    'fertEn': 'Urea (4.7–8.7 kg), TSP (2.7–4 kg), MoP (1.3–2.1 kg) [BARC 2024]',
    'usageBn':
        'BARC 2024 (মধ্যম উর্বরতা): ইউরিয়া ২ বারে (৫০% + ৫০%) প্রয়োগ করুন।',
    'usageEn':
        'BARC 2024 (Medium fertility): Apply Urea in 2 equal splits (50% + 50%).',
    'irrBn': 'মাটির আর্দ্রতা অনুযায়ী প্রয়োজনমতো হালকা সেচ দিন।',
    'irrEn': 'Irrigate lightly as needed based on soil moisture.',
  },
  {
    'keywords': ['আলু', 'potato'],
    'name': 'আলু (Potato)',
    'isRice': false,
    'urea': 35.0,
    'tsp': 22.0,
    'mop': 25.0,
    'gypsum': 10.0,
    'fertBn': 'ইউরিয়া, টিএসপি, এমওপি ও জিপসাম (আনুমানিক গাইড)',
    'fertEn': 'Urea, TSP, MoP & Gypsum (Approx. guide)',
    'usageBn':
        'জমি তৈরির সময় অর্ধেক ইউরিয়া ও পুরো টিএসপি/এমওপি/জিপসাম দিন। বাকি ইউরিয়া রোপণের ৩০–৩৫ দিন পর মাটি তোলার সময় প্রয়োগ করুন।',
    'usageEn':
        'Apply half Urea and full TSP/MoP/Gypsum at land prep. Remaining Urea at 30–35 days during earthing up.',
    'irrBn':
        'রোপণের ৮–১০ দিন পর প্রথম, ৩০–৩৫ দিনে দ্বিতীয় এবং ৪৫–৫০ দিনে তৃতীয় হালকা সেচ দিন।',
    'irrEn':
        'Light irrigation at 8–10 days, 30–35 days, and 45–50 days after planting.',
  },
  {
    'keywords': ['টমেটো', 'সবজি', 'tomato', 'vegetable'],
    'name': 'টমেটো / সবজি (Vegetables)',
    'isRice': false,
    'urea': 30.0,
    'tsp': 20.0,
    'mop': 18.0,
    'gypsum': 8.0,
    'fertBn': 'ইউরিয়া, টিএসপি, এমওপি ও জৈব সার (আনুমানিক গাইড)',
    'fertEn': 'Urea, TSP, MoP & Organic compost (Approx. guide)',
    'usageBn':
        'চারা রোপণের আগে টিএসপি ও জৈব সার দিন। ইউরিয়া ও এমওপি ৩ কিস্তিতে রোপণের ১৫, ৩০ ও ৪৫ দিন পর দিন।',
    'usageEn':
        'Apply TSP & compost before transplanting. Split Urea & MoP at 15, 30, and 45 days.',
    'irrBn':
        'শুকনো মৌসুমে প্রতি ৭–১০ দিন পর পর হালকা সেচ দিন; জলাবদ্ধতা এড়িয়ে চলুন।',
    'irrEn':
        'Irrigate lightly every 7–10 days in dry season; avoid waterlogging.',
  },
  {
    'keywords': ['গম', 'wheat'],
    'name': 'গম (Wheat)',
    'isRice': false,
    'urea': 30.0,
    'tsp': 15.0,
    'mop': 12.0,
    'gypsum': 8.0,
    'fertBn': 'ইউরিয়া, টিএসপি, এমওপি ও জিপসাম (আনুমানিক গাইড)',
    'fertEn': 'Urea, TSP, MoP & Gypsum (Approx. guide)',
    'usageBn':
        'শেষ চাষের সময় দুই-তৃতীয়াংশ ইউরিয়া ও বাকি সব সার দিন। অবশিষ্ট ইউরিয়া প্রথম সেচের পর উপরিপ্রয়োগ করুন।',
    'usageEn':
        'Apply 2/3 Urea and all other fertilizers at final tillage. Top-dress remaining Urea after 1st irrigation.',
    'irrBn': 'বপনের ১৭–২১ দিনে, ৪৫–৫০ দিনে এবং ৭৫–৮০ দিনে সেচ দিন।',
    'irrEn': 'Irrigate at 17–21 days, 45–50 days, and 75–80 days.',
  },
  {
    'keywords': ['ভুট্টা', 'maize', 'corn'],
    'name': 'ভুট্টা (Maize)',
    'isRice': false,
    'urea': 40.0,
    'tsp': 20.0,
    'mop': 16.0,
    'gypsum': 10.0,
    'fertBn': 'ইউরিয়া, টিএসপি, এমওপি ও জিপসাম (আনুমানিক গাইড)',
    'fertEn': 'Urea, TSP, MoP & Gypsum (Approx. guide)',
    'usageBn':
        'এক-তৃতীয়াংশ ইউরিয়া ও সব সার শেষ চাষে দিন। বাকি ইউরিয়া বপনের ৩০ ও ৫০–৫৫ দিন পর দুই কিস্তিতে দিন।',
    'usageEn':
        'Apply 1/3 Urea & other fertilizers at final tillage. Split rest at 30 and 50–55 days.',
    'irrBn': 'রবি মৌসুমে ৩–৪টি সেচ দিন: বপনের ২০, ৪০, ৬৫ ও ৮৫ দিন পর।',
    'irrEn': 'In Rabi season, give 3–4 irrigations at 20, 40, 65, and 85 days.',
  },
  {
    'keywords': ['পেঁয়াজ', 'পেয়াজ', 'onion'],
    'name': 'পেঁয়াজ (Onion)',
    'isRice': false,
    'urea': 24.0,
    'tsp': 18.0,
    'mop': 15.0,
    'gypsum': 8.0,
    'fertBn': 'ইউরিয়া, টিএসপি, এমওপি ও জিপসাম (আনুমানিক গাইড)',
    'fertEn': 'Urea, TSP, MoP & Gypsum (Approx. guide)',
    'usageBn':
        'জমি তৈরিতে টিএসপি, জিপসাম ও অর্ধেক এমওপি দিন। ইউরিয়া ও বাকি এমওপি রোপণের ২৫ ও ৫০ দিন পর প্রয়োগ করুন।',
    'usageEn':
        'Apply TSP, Gypsum & half MoP at land prep. Split Urea & remaining MoP at 25 and 50 days.',
    'irrBn':
        'প্রতি ১০–১২ দিন পর পর হালকা সেচ দিন; কন্দ পাকার ১৫ দিন আগে সেচ বন্ধ করুন।',
    'irrEn':
        'Light irrigation every 10–12 days; stop 15 days before harvesting bulbs.',
  },
  {
    'keywords': ['সরিষা', 'mustard'],
    'name': 'সরিষা (Mustard)',
    'isRice': false,
    'urea': 28.0,
    'tsp': 16.0,
    'mop': 10.0,
    'gypsum': 12.0,
    'fertBn': 'ইউরিয়া, টিএসপি, এমওপি ও জিপসাম (আনুমানিক গাইড)',
    'fertEn': 'Urea, TSP, MoP & Gypsum (Approx. guide)',
    'usageBn':
        'শেষ চাষে অর্ধেক ইউরিয়া ও বাকি সব সার দিন। বাকি ইউরিয়া ফুল আসার আগে (২৫–৩০ দিন পর) উপরিপ্রয়োগ করুন।',
    'usageEn':
        'Apply half Urea and all other fertilizers at final tillage. Remaining Urea before flowering (25–30 days).',
    'irrBn':
        'বপনের ২০–২৫ দিনে প্রথম (ফুল আসার আগে) এবং ৫০–৫৫ দিনে দ্বিতীয় (শুঁটি আসার সময়) সেচ দিন।',
    'irrEn':
        '1st irrigation at 20–25 days (pre-flowering), 2nd at 50–55 days (pod formation).',
  },
  {
    'keywords': ['পাট', 'jute'],
    'name': 'পাট (Jute)',
    'isRice': false,
    'urea': 18.0,
    'tsp': 6.0,
    'mop': 8.0,
    'gypsum': 4.0,
    'fertBn': 'ইউরিয়া, টিএসপি, এমওপি ও জিপসাম (আনুমানিক গাইড)',
    'fertEn': 'Urea, TSP, MoP & Gypsum (Approx. guide)',
    'usageBn':
        'বপনের সময় অর্ধেক ইউরিয়া ও অন্যান্য সব সার দিন। বাকি ইউরিয়া বপনের ৪৫ দিন পর উপরিপ্রয়োগ করুন।',
    'usageEn':
        'Apply half Urea and all other fertilizers at sowing. Top-dress remaining Urea 45 days after sowing.',
    'irrBn':
        'মাটিতে রসের অভাব হলে চারা গজানোর ২০–২৫ দিন পর একটি হালকা সেচ দিন।',
    'irrEn':
        'Provide one light irrigation 20–25 days after sowing if soil moisture is low.',
  },
];

class FertilizerIrrigationScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const FertilizerIrrigationScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<FertilizerIrrigationScreen> createState() =>
      _FertilizerIrrigationScreenState();
}

class _FertilizerIrrigationScreenState
    extends State<FertilizerIrrigationScreen> {
  static const Color _primary = AppColors.irrigationPrimary;
  static const Color _bg = AppColors.irrigationBg;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late final CollectionReference<FertMap> _plansRef;
  late final Stream<QuerySnapshot<FertMap>> _catalogStream;
  late final Stream<QuerySnapshot<FertMap>> _plansStream;
  late final String _queryUid;
  String? _cachedIp;

  final List<FertMap> _localFallbackPlans = [];

  final TextEditingController _quickCropCtrl = TextEditingController(
    text: 'ব্রি ধান-২৮',
  );
  final TextEditingController _quickLandCtrl = TextEditingController(
    text: '33',
  );

  String _selectedSoil = 'loamy'; // loamy, sandy, clay
  String _selectedSeason = 'boro'; // boro, aman, rabi
  bool _organicApplied = false;

  @override
  void initState() {
    super.initState();
    final authUid = FirebaseAuth.instance.currentUser?.uid;
    _queryUid = (authUid != null && authUid.isNotEmpty)
        ? authUid
        : widget.user.uid;

    final catalogRef = _firestore
        .collection('crops_catalog')
        .withConverter<FertMap>(
          fromFirestore: (snap, _) =>
              Map<String, dynamic>.from(snap.data() ?? <String, dynamic>{}),
          toFirestore: (data, _) => data,
        );

    _plansRef = _firestore
        .collection('farmer_fertilizer_irrigation')
        .withConverter<FertMap>(
          fromFirestore: (snap, _) =>
              Map<String, dynamic>.from(snap.data() ?? <String, dynamic>{}),
          toFirestore: (data, _) => data,
        );

    _catalogStream = catalogRef.snapshots();
    _plansStream = _plansRef.where('userId', isEqualTo: _queryUid).snapshots();
  }

  @override
  void dispose() {
    _quickCropCtrl.dispose();
    _quickLandCtrl.dispose();
    super.dispose();
  }

  double? _toDouble(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString().trim());
  }

  String _normalize(String text) =>
      text.toLowerCase().replaceAll(RegExp(r'[\s\-_/]+'), '');

  String _soilLabel(bool isBn) {
    if (_selectedSoil == 'sandy') return isBn ? 'বেলে মাটি' : 'Sandy Soil';
    if (_selectedSoil == 'clay') return isBn ? 'এঁটেল মাটি' : 'Clay Soil';
    return isBn ? 'দোআঁশ মাটি' : 'Loamy Soil';
  }

  String _seasonLabel(bool isBn) {
    if (_selectedSeason == 'aman') return isBn ? 'আমন মৌসুম' : 'Aman Season';
    if (_selectedSeason == 'rabi') return isBn ? 'রবি মৌসুম' : 'Rabi Season';
    return isBn ? 'বোরো মৌসুম' : 'Boro Season';
  }

  _CropGuide? _resolveCropGuide(String cropName, List<FertMap> catalogItems) {
    final target = _normalize(cropName);
    if (target.isEmpty) return null;

    // 1. Check Firestore Admin Catalog first
    for (final item in catalogItems) {
      final title = (item['title'] ?? '').toString();
      final normTitle = _normalize(title);
      if (normTitle.isNotEmpty &&
          (normTitle == target ||
              normTitle.contains(target) ||
              target.contains(normTitle))) {
        final urea = _toDouble(item['ureaPer33']);
        final tsp = _toDouble(item['tspPer33']);
        final mop = _toDouble(item['mopPer33']);
        final gypsum = _toDouble(item['gypsumPer33']) ?? 0.0;
        if (urea != null && tsp != null && mop != null) {
          final usage = (item['usageGuide'] ?? item['details'] ?? '')
              .toString();
          final irr = (item['irrigationTiming'] ?? item['subtitle'] ?? '')
              .toString();
          final lowerTitle = title.toLowerCase();
          return _CropGuide(
            name: title,
            sourceLabelBn: 'অ্যাডমিন / কৃষি বিশেষজ্ঞ (লাইভ)',
            sourceLabelEn: 'Admin / Expert (Live)',
            ureaPer33: urea,
            tspPer33: tsp,
            mopPer33: mop,
            gypsumPer33: gypsum,
            fertSummaryBn:
                'ইউরিয়া, টিএসপি, এমওপি${gypsum > 0 ? " ও জিপসাম" : ""}',
            fertSummaryEn: 'Urea, TSP, MoP${gypsum > 0 ? " & Gypsum" : ""}',
            usageGuideBn: usage.isNotEmpty
                ? usage
                : 'মাটির ধরন ও ফসলের বয়স অনুযায়ী কিস্তিতে সার প্রয়োগ করুন।',
            usageGuideEn: usage.isNotEmpty
                ? usage
                : 'Apply fertilizers in splits based on soil type and crop stage.',
            irrigationTimingBn: irr.isNotEmpty
                ? irr
                : 'মাটির আর্দ্রতা দেখে পরিমিত সেচ দিন।',
            irrigationTimingEn: irr.isNotEmpty
                ? irr
                : 'Irrigate moderately based on soil moisture.',
            isRice: lowerTitle.contains('ধান') || lowerTitle.contains('rice'),
          );
        }
      }
    }

    // 2. Check built-in BARC 2024 / reference list
    final lowerRaw = cropName.toLowerCase().trim();
    for (final g in _builtInGuides) {
      final keywords = g['keywords'] as List<String>;
      if (keywords.any((k) => lowerRaw.contains(k.toLowerCase()))) {
        return _CropGuide(
          name: g['name'] as String,
          sourceLabelBn: 'BARC 2024 / আনুমানিক গাইড',
          sourceLabelEn: 'BARC 2024 / Approx. Guide',
          ureaPer33: g['urea'] as double,
          tspPer33: g['tsp'] as double,
          mopPer33: g['mop'] as double,
          gypsumPer33: g['gypsum'] as double,
          fertSummaryBn: g['fertBn'] as String,
          fertSummaryEn: g['fertEn'] as String,
          usageGuideBn: g['usageBn'] as String,
          usageGuideEn: g['usageEn'] as String,
          irrigationTimingBn: g['irrBn'] as String,
          irrigationTimingEn: g['irrEn'] as String,
          isRice: (g['isRice'] as bool?) ?? false,
        );
      }
    }

    return null;
  }

  /// মাটির ধরন, মৌসুম ও জৈব সারের ওপর ভিত্তি করে ডাইনামিক সার হিসাব
  Map<String, double> _calculateDose(double decimalLand, _CropGuide guide) {
    final landFactor = decimalLand <= 0 ? 0.0 : decimalLand / 33.0;
    final organicFactor = _organicApplied ? 0.85 : 1.0;

    // মাটির ধরন অনুযায়ী সমন্বয় (Soil adjustment factor)
    double soilUreaFactor = 1.0;
    double soilMopFactor = 1.0;
    if (_selectedSoil == 'sandy') {
      // বেলে মাটিতে পুষ্টি ধুয়ে যায়, তাই ইউরিয়া ও এমওপি কিছুটা বেশি ও বেশি কিস্তিতে
      soilUreaFactor = 1.10;
      soilMopFactor = 1.10;
    } else if (_selectedSoil == 'clay') {
      // এঁটেল মাটি সার ধরে রাখে, তাই ইউরিয়া কিছুটা কম লাগে
      soilUreaFactor = 0.95;
    }

    // মৌসুম অনুযায়ী সমন্বয় (Season adjustment factor)
    double seasonUreaFactor = 1.0;
    double seasonTspFactor = 1.0;
    double seasonMopFactor = 1.0;

    if (guide.isRice) {
      if (_selectedSeason == 'aman') {
        // আমন মৌসুমে ধানে বোরোর তুলনায় ইউরিয়া ও এমওপি কম লাগে
        seasonUreaFactor = 0.65;
        seasonTspFactor = 0.90;
        seasonMopFactor = 0.85;
      } else if (_selectedSeason == 'rabi') {
        // রবি/শুষ্ক মৌসুমের ধানে মাঝারি মাত্রা
        seasonUreaFactor = 0.90;
      }
    } else {
      if (_selectedSeason == 'aman') {
        // বর্ষা/আমন মৌসুমে ইউরিয়া লিক হওয়ার সম্ভাবনা থাকায় হালকা সমন্বয়
        seasonUreaFactor = 0.90;
      } else if (_selectedSeason == 'rabi') {
        // রবি মৌসুমে ফসলের বাড়ন্ত অবস্থায় সাধারণ/পূর্ণ মাত্রা
        seasonUreaFactor = 1.0;
      }
    }

    return {
      'urea':
          guide.ureaPer33 *
          landFactor *
          organicFactor *
          soilUreaFactor *
          seasonUreaFactor,
      'tsp': guide.tspPer33 * landFactor * organicFactor * seasonTspFactor,
      'mop':
          guide.mopPer33 *
          landFactor *
          organicFactor *
          soilMopFactor *
          seasonMopFactor,
      'gypsum': guide.gypsumPer33 * landFactor,
    };
  }

  /// মাটি ও মৌসুম অনুযায়ী ডাইনামিক সার ব্যবহারের নির্দেশনা
  String _dynamicUsageGuide(_CropGuide guide, bool isBn) {
    final base = isBn ? guide.usageGuideBn : guide.usageGuideEn;

    String soilNote;
    if (_selectedSoil == 'sandy') {
      soilNote = isBn
          ? '\n• বেলে মাটি নির্দেশনা: পুষ্টি দ্রুত নিচে চলে যায়। তাই ইউরিয়া ও এমওপি ৩ কিস্তির বদলে ৪ কিস্তিতে ভাগ করে দিন এবং জৈব সার বাড়ান।'
          : '\n• Sandy soil note: Nutrients leach quickly. Split Urea & MoP into 4 doses instead of 3 and add extra organic matter.';
    } else if (_selectedSoil == 'clay') {
      soilNote = isBn
          ? '\n• এঁটেল মাটি নির্দেশনা: মাটি সার ধরে রাখে। একসাথে অতিরিক্ত ইউরিয়া দেবেন না; ২–৩ কিস্তিতে পরিমিত মাত্রায় দিন।'
          : '\n• Clay soil note: Retains nutrients well. Avoid excess Urea at once; apply moderately in 2–3 splits.';
    } else {
      soilNote = isBn
          ? '\n• দোআঁশ মাটি নির্দেশনা: আদর্শ মাটি; স্বাভাবিক কিস্তিতে সার প্রয়োগ করুন।'
          : '\n• Loamy soil note: Ideal soil; follow standard split application.';
    }

    String seasonNote = '';
    if (guide.isRice) {
      if (_selectedSeason == 'aman') {
        seasonNote = isBn
            ? '\n• আমন মৌসুম সমন্বয়: রোপা আমন ধানে বোরোর তুলনায় ইউরিয়া কম লাগে (প্রায় ৩৫% কম হিসাব করা হয়েছে)।'
            : '\n• Aman season adjustment: T. Aman rice requires less Urea than Boro (~35% reduced).';
      } else if (_selectedSeason == 'boro') {
        seasonNote = isBn
            ? '\n• বোরো মৌসুম সমন্বয়: রোপণের ১৫, ৩০ ও ৪৫–৫০ দিন পর ইউরিয়া উপরিপ্রয়োগ করুন।'
            : '\n• Boro season adjustment: Top-dress Urea at 15, 30, and 45–50 days after transplanting.';
      } else {
        seasonNote = isBn
            ? '\n• রবি মৌসুম সমন্বয়: মাটির আর্দ্রতা ও তাপমাত্রা দেখে ইউরিয়া উপরিপ্রয়োগ করুন।'
            : '\n• Rabi season adjustment: Top-dress Urea based on soil moisture and temperature.';
      }
    }

    return '$base$soilNote$seasonNote';
  }

  /// মাটি ও মৌসুম অনুযায়ী ডাইনামিক সেচ নির্দেশনা
  String _dynamicIrrigationTiming(_CropGuide guide, bool isBn) {
    final base = isBn ? guide.irrigationTimingBn : guide.irrigationTimingEn;

    String soilIrr;
    if (_selectedSoil == 'sandy') {
      soilIrr = isBn
          ? '\n• বেলে মাটি সেচ: পানি দ্রুত শুকিয়ে যায়; তাই অল্প অল্প করে ঘন ঘন (প্রতি ৫–৭ দিন পর) সেচ দিন।'
          : '\n• Sandy soil irrigation: Drains fast; apply light irrigation more frequently (every 5–7 days).';
    } else if (_selectedSoil == 'clay') {
      soilIrr = isBn
          ? '\n• এঁটেল মাটি সেচ: পানি দীর্ঘক্ষণ জমে থাকে; তাই অতিরিক্ত সেচ ও জলাবদ্ধতা এড়িয়ে প্রতি ১২–১৫ দিন পর সেচ দিন।'
          : '\n• Clay soil irrigation: Holds water long; avoid waterlogging and irrigate every 12–15 days.';
    } else {
      soilIrr = isBn
          ? '\n• দোআঁশ মাটি সেচ: মাটির রস দেখে প্রতি ৮–১০ দিন পর পরিমিত সেচ দিন।'
          : '\n• Loamy soil irrigation: Irrigate moderately every 8–10 days based on soil moisture.';
    }

    String seasonIrr;
    if (_selectedSeason == 'aman') {
      seasonIrr = isBn
          ? '\n• আমন মৌসুম: মূলত বৃষ্টিনির্ভর; টানা বৃষ্টি না হলে বা ফুল/শীষ আসার সময় সম্পূরক সেচ দিন।'
          : '\n• Aman season: Mostly rain-fed; apply supplemental irrigation during dry spells or flowering.';
    } else if (_selectedSeason == 'rabi') {
      seasonIrr = isBn
          ? '\n• রবি মৌসুম: শুষ্ক শীতকাল হওয়ায় নিয়মিত সেচ জরুরি, তবে কুয়াশা ও ঠান্ডায় জলাবদ্ধতা হতে দেবেন না।'
          : '\n• Rabi season: Dry winter requires regular irrigation, but avoid waterlogging.';
    } else {
      seasonIrr = isBn
          ? '\n• বোরো মৌসুম: শুষ্ক ও গরমে পানির চাহিদা বেশি থাকে; নিয়মিত পর্যায়ক্রমে ভেজা ও শুকনো (AWD) পদ্ধতি অনুসরণ করুন।'
          : '\n• Boro season: Higher water demand; follow Alternate Wetting and Drying (AWD).';
    }

    return '$base$soilIrr$seasonIrr';
  }

  String _soilTip(bool isBn) {
    switch (_selectedSoil) {
      case 'sandy':
        return isBn
            ? 'বেলে মাটি (${_seasonLabel(isBn)}): ইউরিয়া ও এমওপি +১০% সমন্বয় করা হয়েছে। পানি ও সার দ্রুত নিচে চলে যায়, তাই বেশি কিস্তিতে দিন।'
            : 'Sandy soil (${_seasonLabel(isBn)}): Urea & MoP adjusted +10%. Split into more doses due to leaching.';
      case 'clay':
        return isBn
            ? 'এঁটেল মাটি (${_seasonLabel(isBn)}): ইউরিয়া -৫% সমন্বয় করা হয়েছে। অতিরিক্ত সেচ ও জলাবদ্ধতা পরিহার করুন।'
            : 'Clay soil (${_seasonLabel(isBn)}): Urea adjusted -5%. Avoid excess irrigation and waterlogging.';
      default:
        return isBn
            ? 'দোআঁশ মাটি (${_seasonLabel(isBn)}): অধিকাংশ ফসলের জন্য আদর্শ। মৌসুম অনুযায়ী সাধারণ মাত্রায় কিস্তিতে সার ও পরিমিত সেচ দিন।'
            : 'Loamy soil (${_seasonLabel(isBn)}): Ideal for most crops. Follow standard split dosing for the selected season.';
    }
  }

  String _sortableDate(dynamic raw) {
    if (raw == null) return '';
    if (raw is Timestamp) return raw.toDate().toIso8601String();
    return raw.toString();
  }

  String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  int _daysUntil(String dateStr) {
    final parsed = DateTime.tryParse(dateStr);
    if (parsed == null) return 999;
    return _dateOnly(parsed).difference(_dateOnly(DateTime.now())).inDays;
  }

  Future<String> _getClientIp() async {
    if (_cachedIp != null && _cachedIp!.isNotEmpty) return _cachedIp!;
    try {
      final res = await http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['ip'] != null) {
          _cachedIp = decoded['ip'].toString();
          return _cachedIp!;
        }
      }
    } catch (_) {}
    return 'unknown';
  }

  Future<void> _logActivity({
    required String actionType,
    required String summary,
    String? docId,
  }) async {
    if (_queryUid.isEmpty) return;

    try {
      final ip = await _getClientIp();
      final payload = <String, dynamic>{
        'actorUid': _queryUid,
        'actorName': widget.user.name,
        'actorRole': widget.user.isSuperAdmin
            ? 'SuperAdmin'
            : (widget.user.isAdmin ? 'SubAdmin' : 'Farmer'),
        'category': 'USER_ACTIVITY',
        'actionType': actionType,
        'summary': summary,
        'ipAddress': ip,
        'timestamp': DateTime.now().toIso8601String(),
      };

      final logsRef = _firestore.collection('user_activity_logs');
      if (docId != null && docId.isNotEmpty) {
        await logsRef.doc(docId).set(payload, SetOptions(merge: true));
      } else {
        await logsRef.add(payload);
      }
    } catch (_) {}
  }

  Future<void> _showAddScheduleSheet(
    bool isBn,
    List<FertMap> catalogItems, {
    String? initialCrop,
    String? initialLand,
  }) async {
    final formKey = GlobalKey<FormState>();
    final cropCtrl = TextEditingController(text: initialCrop ?? '');
    final landDecimalCtrl = TextEditingController(text: initialLand ?? '33');
    final noteCtrl = TextEditingController();
    String scheduleType = isBn ? 'সার ও সেচ (উভয়)' : 'Fertilizer & Irrigation';
    String nextDate = _formatDate(DateTime.now().add(const Duration(days: 7)));
    bool saving = false;

    final types = isBn
        ? ['সার ও সেচ (উভয়)', 'শুধু সার প্রয়োগ', 'শুধু সেচ প্রদান']
        : ['Fertilizer & Irrigation', 'Fertilizer Only', 'Irrigation Only'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (bCtx, setLocal) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(bCtx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isBn
                          ? 'নতুন সার ও সেচ রিমাইন্ডার'
                          : 'New Fertilizer & Irrigation Reminder',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _primary,
                      ),
                    ),
                    if (catalogItems.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: catalogItems.take(6).map((item) {
                          final title = (item['title'] ?? '').toString();
                          return ActionChip(
                            backgroundColor: _bg,
                            label: Text(
                              title,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            onPressed: () =>
                                setLocal(() => cropCtrl.text = title),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: cropCtrl,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'ফসলের নাম (যেমন: ব্রি ধান-২৮, আলু)'
                            : 'Crop Name',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: scheduleType,
                      decoration: InputDecoration(
                        labelText: isBn ? 'কাজের ধরন' : 'Schedule Type',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      items: types
                          .map(
                            (t) => DropdownMenuItem(value: t, child: Text(t)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => scheduleType = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: landDecimalCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: isBn
                            ? 'জমির পরিমাণ (শতাংশে)'
                            : 'Land Area (Decimal)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        if (n == null || n <= 0) return 'Valid land required';
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: Text(
                        '${isBn ? "রিমাইন্ডার তারিখ" : "Reminder Date"}: $nextDate',
                      ),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: bCtx,
                          initialDate:
                              DateTime.tryParse(nextDate) ?? DateTime.now(),
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setLocal(() => nextDate = _formatDate(picked));
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: noteCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: isBn ? 'নোট (ঐচ্ছিক)' : 'Notes (optional)',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.save),
                        onPressed: saving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setLocal(() => saving = true);

                                final nav = Navigator.of(sheetCtx);
                                final messenger = ScaffoldMessenger.of(bCtx);

                                final cropName = cropCtrl.text.trim();
                                final landDecimal =
                                    double.tryParse(
                                      landDecimalCtrl.text.trim(),
                                    ) ??
                                    33;

                                final payload = <String, dynamic>{
                                  'userId': _queryUid,
                                  'cropName': cropName,
                                  'scheduleType': scheduleType,
                                  'landDecimal': landDecimal,
                                  'nextDate': nextDate,
                                  'notes': noteCtrl.text.trim(),
                                  'completed': false,
                                  'createdAt': DateTime.now().toIso8601String(),
                                };

                                try {
                                  await _plansRef.add(payload);

                                  await _logActivity(
                                    actionType: 'USER_ADDED_FERT_PLAN',
                                    summary:
                                        '${widget.user.name} "$cropName" ($landDecimal শতাংশ)-এর সার ও সেচ রিমাইন্ডার যোগ করেছেন',
                                  );

                                  nav.pop();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isBn
                                            ? 'রিমাইন্ডার সংরক্ষণ হয়েছে'
                                            : 'Reminder saved',
                                      ),
                                      backgroundColor: Colors.green.shade700,
                                    ),
                                  );
                                } catch (_) {
                                  if (mounted) {
                                    setState(() {
                                      _localFallbackPlans.insert(0, {
                                        ...payload,
                                        '_localId':
                                            'local_${DateTime.now().microsecondsSinceEpoch}',
                                      });
                                    });
                                  }
                                  nav.pop();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isBn
                                            ? 'অফলাইন/লোকাল মোডে সেভ হয়েছে'
                                            : 'Saved locally (offline mode)',
                                      ),
                                    ),
                                  );
                                }
                              },
                        label: saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                isBn ? 'সংরক্ষণ করুন' : 'Save Reminder',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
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

    Future.delayed(const Duration(milliseconds: 350), () {
      cropCtrl.dispose();
      landDecimalCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  Future<void> _showAiFertilizerDialog(
    String cropName,
    double landDecimal,
    bool isBn,
  ) async {
    String reply = '';
    bool loading = true;
    bool initialized = false;

    final soilLabel = _soilLabel(isBn);
    final seasonLabel = _seasonLabel(isBn);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          if (!initialized) {
            initialized = true;
            Future.microtask(() async {
              final res = await KrishiAiService().getCropManagementAdvice(
                cropName: cropName,
                season: seasonLabel,
                landSize:
                    '${landDecimal.toStringAsFixed(0)} ${isBn ? 'শতাংশ' : 'decimal'}',
                zilla: widget.user.zilla,
                upazila: widget.user.upazila,
                isBangla: isBn,
                customQuestion: isBn
                    ? 'মাটির ধরন: $soilLabel, মৌসুম: $seasonLabel, জৈব সার দেওয়া হয়েছে: ${_organicApplied ? "হ্যাঁ" : "না"}। BARC/DAE গাইড অনুযায়ী সঠিক সার মাত্রা, ব্যবহারবিধি ও সেচের সময় দিন।'
                    : 'Soil: $soilLabel, Season: $seasonLabel, Organic applied: $_organicApplied. Give BARC/DAE aligned fertilizer doses, usage, and irrigation timing.',
              );
              if (ctx.mounted) {
                setLocal(() {
                  reply = res;
                  loading = false;
                });
              }
            });
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              isBn
                  ? 'জমি ও ফসল অনুযায়ী পরামর্শ ($cropName)'
                  : 'Crop & Land Advice ($cropName)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : SelectableText(
                      reply,
                      style: const TextStyle(fontSize: 13, height: 1.45),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isBn ? 'বন্ধ করুন' : 'Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _doseChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _primary.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
                color: _primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reminderBadge(int daysLeft, bool completed, bool isBn) {
    if (completed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.green.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          isBn ? 'সম্পন্ন' : 'Done',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.green.shade800,
          ),
        ),
      );
    }

    String text;
    Color bg;
    Color fg;
    if (daysLeft < 0) {
      text = isBn ? 'মেয়াদ উত্তীর্ণ' : 'Overdue';
      bg = Colors.red.shade100;
      fg = Colors.red.shade800;
    } else if (daysLeft == 0) {
      text = isBn ? 'আজই দিন!' : 'Today!';
      bg = Colors.orange.shade100;
      fg = Colors.orange.shade900;
    } else if (daysLeft == 1) {
      text = isBn ? 'আগামীকাল' : 'Tomorrow';
      bg = Colors.amber.shade100;
      fg = Colors.amber.shade900;
    } else {
      text = isBn ? 'বাকি $daysLeft দিন' : 'In $daysLeft d';
      bg = _bg;
      fg = _primary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        return StreamBuilder<QuerySnapshot<FertMap>>(
          stream: _catalogStream,
          builder: (context, catSnap) {
            final catalogItems = (catSnap.data?.docs ?? [])
                .map((d) => Map<String, dynamic>.from(d.data()))
                .toList();

            final quickCrop = _quickCropCtrl.text.trim();
            final quickLand = double.tryParse(_quickLandCtrl.text.trim()) ?? 33;
            final guide = _resolveCropGuide(quickCrop, catalogItems);
            final dose = guide != null
                ? _calculateDose(quickLand, guide)
                : null;

            return Scaffold(
              backgroundColor: AppColors.cardOffWhite,
              appBar: AppBar(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                title: Text(
                  isBn ? 'সার ও সেচ ব্যবস্থাপনা' : 'Fertilizer & Irrigation',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              floatingActionButton: FloatingActionButton.extended(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                onPressed: () => _showAddScheduleSheet(
                  isBn,
                  catalogItems,
                  initialCrop: quickCrop,
                  initialLand: _quickLandCtrl.text.trim(),
                ),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(isBn ? 'রিমাইন্ডার যোগ করুন' : 'Add Reminder'),
              ),
              body: StreamBuilder<QuerySnapshot<FertMap>>(
                stream: _plansStream,
                builder: (context, snap) {
                  final remoteEntries = (snap.data?.docs ?? [])
                      .map(
                        (d) => _FertPlanEntry(
                          ref: d.reference,
                          data: Map<String, dynamic>.from(d.data()),
                        ),
                      )
                      .toList();

                  final localEntries = _localFallbackPlans
                      .map(
                        (item) => _FertPlanEntry(
                          data: Map<String, dynamic>.from(item),
                          localId: item['_localId']?.toString(),
                        ),
                      )
                      .toList();

                  final allEntries =
                      <_FertPlanEntry>[...remoteEntries, ...localEntries]..sort(
                        (a, b) => _sortableDate(
                          a.data['nextDate'],
                        ).compareTo(_sortableDate(b.data['nextDate'])),
                      );

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 105),
                    children: [
                      Card(
                        elevation: 2,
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
                                  const Icon(Icons.calculate, color: _primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isBn
                                          ? 'জমি ও ফসল অনুযায়ী সারের হিসাব'
                                          : 'Fertilizer Calculator by Land & Crop',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _primary,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: _quickCropCtrl,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: isBn ? 'ফসলের নাম' : 'Crop',
                                        isDense: true,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _quickLandCtrl,
                                      keyboardType: TextInputType.number,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: isBn ? 'শতাংশ' : 'Decimal',
                                        isDense: true,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _selectedSoil,
                                      decoration: InputDecoration(
                                        labelText: isBn
                                            ? 'মাটির ধরন'
                                            : 'Soil Type',
                                        isDense: true,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      items: [
                                        DropdownMenuItem(
                                          value: 'loamy',
                                          child: Text(
                                            isBn ? 'দোআঁশ মাটি' : 'Loamy',
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'sandy',
                                          child: Text(
                                            isBn ? 'বেলে মাটি' : 'Sandy',
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'clay',
                                          child: Text(
                                            isBn ? 'এঁটেল মাটি' : 'Clay',
                                          ),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _selectedSoil = v);
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _selectedSeason,
                                      decoration: InputDecoration(
                                        labelText: isBn ? 'মৌসুম' : 'Season',
                                        isDense: true,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      items: [
                                        DropdownMenuItem(
                                          value: 'boro',
                                          child: Text(isBn ? 'বোরো' : 'Boro'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'aman',
                                          child: Text(isBn ? 'আমন' : 'Aman'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'rabi',
                                          child: Text(isBn ? 'রবি' : 'Rabi'),
                                        ),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() => _selectedSeason = v);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                activeColor: _primary,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                value: _organicApplied,
                                onChanged: (v) => setState(
                                  () => _organicApplied = v ?? false,
                                ),
                                title: Text(
                                  isBn
                                      ? 'আগে জৈব সার / গোবর দেওয়া হয়েছে (রাসায়নিক সার ১৫% সমন্বয়)'
                                      : 'Organic compost applied before (adjusts chemical dose -15%)',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (guide != null && dose != null) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _bg.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${guide.name} • ${isBn ? guide.sourceLabelBn : guide.sourceLabelEn}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: _primary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        isBn
                                            ? 'প্রয়োজনীয় সার (${_soilLabel(isBn)} • ${_seasonLabel(isBn)}): ${guide.fertSummaryBn}'
                                            : 'Required (${_soilLabel(isBn)} • ${_seasonLabel(isBn)}): ${guide.fertSummaryEn}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          _doseChip(
                                            isBn ? 'ইউরিয়া' : 'Urea',
                                            '${dose['urea']!.toStringAsFixed(1)} kg',
                                          ),
                                          const SizedBox(width: 6),
                                          _doseChip(
                                            isBn ? 'টিএসপি' : 'TSP',
                                            '${dose['tsp']!.toStringAsFixed(1)} kg',
                                          ),
                                          const SizedBox(width: 6),
                                          _doseChip(
                                            isBn ? 'এমওপি' : 'MoP',
                                            '${dose['mop']!.toStringAsFixed(1)} kg',
                                          ),
                                          if (guide.gypsumPer33 > 0) ...[
                                            const SizedBox(width: 6),
                                            _doseChip(
                                              isBn ? 'জিপসাম' : 'Gypsum',
                                              '${dose['gypsum']!.toStringAsFixed(1)} kg',
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _soilTip(isBn),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.blueGrey.shade800,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.orange.shade300,
                                    ),
                                  ),
                                  child: Text(
                                    isBn
                                        ? 'এই ফসলের নির্ভুল সার মাত্রা এখনো ডাটাবেসে যুক্ত করা হয়নি। ভুল মাত্রা এড়াতে এখানে কোনো ডিফল্ট হিসাব দেখানো হচ্ছে না। নিচে AI পরামর্শ নিন বা স্থানীয় কৃষি অফিসারের সাথে যোগাযোগ করুন।'
                                        : 'Verified dosage for this crop is not in the database yet. No default rice dose is shown to prevent crop harm. Use AI advice or consult your local agriculture officer.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.orange.shade900,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.amber.shade300,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 16,
                                      color: Colors.amber.shade900,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        isBn
                                            ? 'সতর্কবার্তা: এটি একটি আনুমানিক হিসাব। চূড়ান্ত প্রয়োগের আগে মাটির ধরন অনুযায়ী স্থানীয় কৃষি অফিসারের পরামর্শ নিন।'
                                            : 'Disclaimer: This is an approximate calculation. Consult a local agriculture officer based on your soil type before final application.',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.amber.shade900,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: OutlinedButton.icon(
                                  onPressed: () => _showAiFertilizerDialog(
                                    quickCrop.isEmpty
                                        ? 'ব্রি ধান-২৮'
                                        : quickCrop,
                                    quickLand,
                                    isBn,
                                  ),
                                  icon: const Icon(
                                    Icons.auto_awesome,
                                    size: 16,
                                    color: AppColors.aiPrimary,
                                  ),
                                  label: Text(
                                    isBn
                                        ? 'জমি ও ফসল অনুযায়ী AI পরামর্শ'
                                        : 'AI Advice',
                                    style: const TextStyle(
                                      color: AppColors.aiPrimary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (guide != null) ...[
                        const SizedBox(height: 12),
                        Card(
                          elevation: 1.5,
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
                                    const Icon(
                                      Icons.menu_book_outlined,
                                      color: _primary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        isBn
                                            ? 'সারের ব্যবহার ও সেচ দেওয়ার সময় (${_soilLabel(isBn)} • ${_seasonLabel(isBn)})'
                                            : 'Usage & Irrigation (${_soilLabel(isBn)} • ${_seasonLabel(isBn)})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          color: _primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isBn
                                      ? '• সারের ব্যবহার:'
                                      : '• Fertilizer Usage:',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _dynamicUsageGuide(guide, isBn),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.grey.shade800,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isBn
                                      ? '• সেচ দেওয়ার সময়:'
                                      : '• Irrigation Timing:',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _dynamicIrrigationTiming(guide, isBn),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.grey.shade800,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(
                            Icons.notifications_active,
                            color: _primary,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isBn
                                ? 'Irrigation Reminder (${allEntries.length})'
                                : 'Irrigation Reminders (${allEntries.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (snap.connectionState == ConnectionState.waiting &&
                          allEntries.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (allEntries.isEmpty)
                        Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.water_drop,
                                  size: 44,
                                  color: _primary.withValues(alpha: 0.65),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isBn
                                      ? 'এখনো কোনো সেচ বা সারের রিমাইন্ডার নেই। নিচের বাটনে চাপ দিয়ে নতুন রিমাইন্ডার যোগ করুন।'
                                      : 'No reminders yet. Tap Add Reminder below to schedule.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey.shade700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      for (final entry in allEntries) ...[
                        Builder(
                          builder: (context) {
                            final d = entry.data;
                            final cropName = (d['cropName'] ?? '').toString();
                            final scheduleType = (d['scheduleType'] ?? '')
                                .toString();
                            final nextDate = (d['nextDate'] ?? '').toString();
                            final notes = (d['notes'] ?? '').toString();
                            final completed = d['completed'] == true;
                            final landDecimal =
                                double.tryParse(
                                  (d['landDecimal'] ?? 33).toString(),
                                ) ??
                                33;
                            final daysLeft = _daysUntil(nextDate);
                            final entryGuide = _resolveCropGuide(
                              cropName,
                              catalogItems,
                            );
                            final entryDose = entryGuide != null
                                ? _calculateDose(landDecimal, entryGuide)
                                : null;

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Checkbox(
                                          activeColor: _primary,
                                          value: completed,
                                          onChanged: (val) async {
                                            final done = val == true;
                                            if (entry.ref != null) {
                                              await entry.ref!.update({
                                                'completed': done,
                                              });
                                              await _logActivity(
                                                actionType:
                                                    'USER_UPDATED_FERT_PLAN',
                                                summary:
                                                    '${widget.user.name} "$cropName" সার/সেচ রিমাইন্ডার ${done ? "সম্পন্ন" : "পেন্ডিং"} করেছেন',
                                                docId:
                                                    '${_queryUid}_${entry.ref!.id}_fert',
                                              );
                                            } else if (entry.localId != null) {
                                              setState(() {
                                                for (final item
                                                    in _localFallbackPlans) {
                                                  if (item['_localId'] ==
                                                      entry.localId) {
                                                    item['completed'] = done;
                                                    break;
                                                  }
                                                }
                                              });
                                            }
                                          },
                                        ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      cropName,
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: _primary,
                                                        decoration: completed
                                                            ? TextDecoration
                                                                  .lineThrough
                                                            : null,
                                                      ),
                                                    ),
                                                  ),
                                                  _reminderBadge(
                                                    daysLeft,
                                                    completed,
                                                    isBn,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '$scheduleType • ${landDecimal.toStringAsFixed(0)} ${isBn ? 'শতাংশ' : 'dec'} • $nextDate',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                          onPressed: () async {
                                            if (entry.ref != null) {
                                              await entry.ref!.delete();
                                            } else if (entry.localId != null) {
                                              setState(() {
                                                _localFallbackPlans.removeWhere(
                                                  (item) =>
                                                      item['_localId'] ==
                                                      entry.localId,
                                                );
                                              });
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    if (entryDose != null) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: _bg.withValues(alpha: 0.55),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          isBn
                                              ? 'মাত্রা: ইউরিয়া ${entryDose['urea']!.toStringAsFixed(1)} কেজি • টিএসপি ${entryDose['tsp']!.toStringAsFixed(1)} কেজি • এমওপি ${entryDose['mop']!.toStringAsFixed(1)} কেজি'
                                              : 'Dose: Urea ${entryDose['urea']!.toStringAsFixed(1)} kg • TSP ${entryDose['tsp']!.toStringAsFixed(1)} kg • MoP ${entryDose['mop']!.toStringAsFixed(1)} kg',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (notes.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        notes,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade800,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
