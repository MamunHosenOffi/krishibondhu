import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

typedef CareStepMap = Map<String, String>;
typedef CareStepList = List<CareStepMap>;
typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<dynamic>;

class KrishiAiService {
  static final KrishiAiService _instance = KrishiAiService._internal();
  factory KrishiAiService() => _instance;
  KrishiAiService._internal();

  /// পুরনো 2.5 ও 1.5 বাদ দিয়ে শুধুমাত্র নতুন/লেটেস্ট মডেলগুলোর তালিকা
  static const List<String> _preferredModels = [
    'models/gemini-3.8-flash',
    'models/gemini-3.5-flash',
    'models/gemini-3.5-flash-lite',
    'models/gemini-3.0-flash',
    'models/gemini-3.0-flash-lite',
    'models/gemini-flash-latest',
  ];

  List<String>? _cachedModelCandidates;

  Future<List<String>> _getModelCandidates(String apiKey) async {
    if (_cachedModelCandidates != null && _cachedModelCandidates!.isNotEmpty) {
      return _cachedModelCandidates!;
    }

    final List<String> candidates = [];
    try {
      final listUri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
      );
      final res = await http.get(listUri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as JsonMap;
        final models = data['models'] as JsonList? ?? [];

        final available = <String>[];
        for (final m in models) {
          final map = m as JsonMap;
          final name = (map['name'] ?? '').toString();
          final methods = (map['supportedGenerationMethods'] as JsonList? ?? [])
              .map((e) => e.toString())
              .toList();

          if (!methods.contains('generateContent')) continue;
          if (name.contains('2.5') || name.contains('1.5')) continue;
          available.add(name);
        }

        for (final pref in _preferredModels) {
          if (available.contains(pref) && !candidates.contains(pref)) {
            candidates.add(pref);
          }
        }
        for (final name in available) {
          if (name.toLowerCase().contains('flash') &&
              !candidates.contains(name)) {
            candidates.add(name);
          }
        }
      }
    } catch (_) {}

    if (candidates.isEmpty) {
      candidates.addAll(_preferredModels);
    }
    _cachedModelCandidates = candidates;
    return candidates;
  }

  Future<bool> _hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup(
        'generativelanguage.googleapis.com',
      ).timeout(const Duration(seconds: 4));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<String?> _generateWithFallback({
    required String apiKey,
    required String prompt,
  }) async {
    final models = await _getModelCandidates(apiKey);

    for (final modelName in models) {
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/$modelName:generateContent?key=$apiKey',
        );
        final response = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'parts': [
                      {'text': prompt},
                    ],
                  },
                ],
              }),
            )
            .timeout(const Duration(seconds: 18));

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body) as JsonMap;
          final candidates = decoded['candidates'] as JsonList?;
          if (candidates != null && candidates.isNotEmpty) {
            final firstCandidate = candidates.first as JsonMap;
            final content = firstCandidate['content'] as JsonMap?;
            final parts = content?['parts'] as JsonList?;
            if (parts != null && parts.isNotEmpty) {
              final firstPart = parts.first as JsonMap;
              final text = firstPart['text']?.toString().trim() ?? '';
              if (text.isNotEmpty) return text;
            }
          }
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  /// ধাপ-ভিত্তিক (Stage-Specific) করণীয় — BRRI / BARI / FAO নির্দেশিকা অনুযায়ী
  CareStepList getStageSpecificChecklist({
    required String cropName,
    required String stage,
    required String season,
    required String sowingDate,
    required String harvestDate,
    required bool isBangla,
  }) {
    final lowerCrop = cropName.toLowerCase();
    final isRice =
        lowerCrop.contains('ধান') ||
        lowerCrop.contains('dhan') ||
        lowerCrop.contains('rice') ||
        lowerCrop.contains('ব্রি') ||
        lowerCrop.contains('brri');
    final isPotato = lowerCrop.contains('আলু') || lowerCrop.contains('potato');
    final isTomato =
        lowerCrop.contains('টমেটো') || lowerCrop.contains('tomato');

    final lowerStage = stage.toLowerCase();
    final int stageIdx;
    if (lowerStage.contains('বীজ') || lowerStage.contains('sown')) {
      stageIdx = 0; // বীজ বপন
    } else if (lowerStage.contains('চারা') || lowerStage.contains('germinat')) {
      stageIdx = 1; // চারা গজানো
    } else if (lowerStage.contains('বাড়ন্ত') ||
        lowerStage.contains('পরিচর্যা') ||
        lowerStage.contains('growing')) {
      stageIdx = 2; // বাড়ন্ত / পরিচর্যা
    } else {
      stageIdx = 3; // কাটার উপযোগী
    }

    if (isBangla) {
      if (isRice) {
        switch (stageIdx) {
          case 0: // বীজ বপন
            return [
              {
                'step': '১. বীজ বাছাই ও শোধন (BRRI)',
                'detail':
                    'প্রতি লিটার পানিতে ২–৩ গ্রাম কার্বেন্ডাজিম মিশিয়ে বীজ শোধন করুন এবং সুস্থ ও পুষ্ট বীজ নির্বাচন করুন।',
              },
              {
                'step': '২. জমি প্রস্তুত ও মূল সার (BARI/BRRI)',
                'detail':
                    'চাষ দিয়ে মাটি ভালোভাবে কাদা করুন এবং শেষ চাষের সময় সুষম মাত্রায় টিএসপি, এমওপি ও জিপসাম সার প্রয়োগ করুন।',
              },
              {
                'step': '৩. সঠিক দূরত্বে বপন/রোপণ',
                'detail':
                    'বপনের ($sowingDate) পর সারি থেকে সারি ২০ সে.মি. এবং চারা থেকে চারা ১৫–২০ সে.মি. দূরত্ব বজায় রাখুন।',
              },
            ];
          case 1: // চারা গজানো
            return [
              {
                'step': '১. ছিপছিপে পানি ধরে রাখা (FAO AWD পদ্ধতি)',
                'detail':
                    'চারা গজানোর পর জমিতে ১–২ ইঞ্চি ছিপছিপে পানি রাখুন যাতে চারা শুকিয়ে না যায় ও শেকড় মজবুত হয়।',
              },
              {
                'step': '২. গ্যাপ ফিলিং (মরা চারা পরিবর্তন)',
                'detail':
                    'রোপণের ৭–১০ দিনের মধ্যে মরা বা নষ্ট চারার জায়গায় সমবয়সী সুস্থ চারা লাগান।',
              },
              {
                'step': '৩. প্রথম কিস্তি ইউরিয়া সার (১৫–২০ দিন)',
                'detail':
                    'হাত বা নিড়ানি দিয়ে আগাছা পরিষ্কার করে প্রথম কিস্তির ইউরিয়া উপরি-প্রয়োগ করুন।',
              },
            ];
          case 2: // বাড়ন্ত / পরিচর্যা
            return [
              {
                'step': '১. দ্বিতীয় ও তৃতীয় কিস্তি ইউরিয়া',
                'detail':
                    'কুশি গঠন ও থোড় আসার সময় জমির চাহিদা ও লিফ কালার চার্ট (LCC) অনুযায়ী বাকি ইউরিয়া প্রয়োগ করুন।',
              },
              {
                'step': '২. মাজরা ও বাদামি গাছফড়িং দমন (IPM)',
                'detail':
                    'জমিতে ডাল পুঁতে (পার্চিং) দিন এবং নিয়মিত গাছের গোড়া পরীক্ষা করুন; ক্ষতিকর পোকা বাড়লে অনুমোদিত বালাইনাশক দিন।',
              },
              {
                'step': '৩. থোড় ও ফুল অবস্থায় সেচ',
                'detail':
                    'থোড় থেকে দানা বাঁধা পর্যন্ত জমিতে পর্যাপ্ত রস নিশ্চিত করুন, যেন পানির অভাবে চিটা না হয়।',
              },
            ];
          default: // কাটার উপযোগী
            return [
              {
                'step': '১. সেচ বন্ধ করা (কাটার ১০–১২ দিন আগে)',
                'detail':
                    'ধান পাকার সাথে সাথে ($harvestDate-এর দিকে) জমি থেকে পানি সরিয়ে শুকিয়ে নিন।',
              },
              {
                'step': '২. সঠিক সময়ে ধান কাটা (BRRI)',
                'detail':
                    'শীষের ৮০% ধান সোনালী ও শক্ত হলেই দ্রুত ধান কেটে মাড়াই করুন, এতে ঝরে পড়া কম হবে।',
              },
              {
                'step': '৩. শুকানো ও সংরক্ষণ (১৪% আর্দ্রতা)',
                'detail':
                    'ধান ৩–৪ দিন রোদে ভালোভাবে শুকিয়ে বায়ুরোধী ড্রাম বা প্লাস্টিক বস্তায় সংরক্ষণ করুন।',
              },
            ];
        }
      } else if (isPotato) {
        switch (stageIdx) {
          case 0:
            return [
              {
                'step': '১. বীজ আলু শোধন (BARI)',
                'detail':
                    'বপনের ($sowingDate) আগে আস্ত বা কাটা আলু বোরিক এসিড (৩%) দ্রবণে ডুবিয়ে ছায়ায় শুকিয়ে নিন।',
              },
              {
                'step': '২. মূল সার ও ভেলি তৈরি',
                'detail':
                    'জমিতে গোবর, টিএসপি, এমওপি ও জিপসাম দিয়ে লাইন করে ভেলি তৈরি করে আলু বপন করুন।',
              },
            ];
          case 1:
            return [
              {
                'step': '১. হালকা সেচ ও মাটি ঝুরঝুরে করা',
                'detail':
                    'চারা গজানোর পর মাটি শুকালে হালকা সেচ দিন যেন ভেলি পুরোপুরি ডুবে না যায়।',
              },
              {
                'step': '২. প্রথম আগাছা দমন',
                'detail':
                    'ছোট অবস্থাতেই ভেলির আগাছা পরিষ্কার করে মাটি আলগা রাখুন।',
              },
            ];
          case 2:
            return [
              {
                'step': '১. মাটি তুলে দেওয়া ও ইউরিয়া উপরি-প্রয়োগ',
                'detail':
                    'বপনের ৩০–৩৫ দিনের মধ্যে বাকি ইউরিয়া দিয়ে গাছের গোড়ায় ভালোভাবে মাটি তুলে দিন।',
              },
              {
                'step': '২. নাবি ধ্বসা (Late Blight) প্রতিরোধ',
                'detail':
                    'ঘন কুয়াশা ও ঠান্ডা আবহাওয়ায় প্রতিরোধমূলকভাবে ৭–১০ দিন পর পর ম্যানকোজেব স্প্রে করুন।',
              },
            ];
          default:
            return [
              {
                'step': '১. সেচ বন্ধ ও হাম পুলিং (Haulm Pulling)',
                'detail':
                    'আলু তোলার ($harvestDate) ৭–১০ দিন আগে সেচ বন্ধ করুন ও গাছের ডগা কেটে দিন যাতে চামড়া শক্ত হয়।',
              },
              {
                'step': '২. বাছাই ও সংরক্ষণ',
                'detail':
                    'কাটা-ফাটা আলু আলাদা করে ভালো আলু ঠান্ডা ও বাতাস চলাচলযুক্ত স্থানে সংরক্ষণ করুন।',
              },
            ];
        }
      } else if (isTomato) {
        switch (stageIdx) {
          case 0:
            return [
              {
                'step': '১. সুস্থ চারা ও বেড প্রস্তুত (BARI)',
                'detail':
                    'উঁচু বেডে জৈব সার ও সুষম রাসায়নিক সার মিশিয়ে বিকেল বেলায় ২৫–৩০ দিন বয়সী চারা রোপণ করুন।',
              },
              {
                'step': '২. প্রাথমিক ছায়া ও হালকা সেচ',
                'detail':
                    'রোপণের ($sowingDate) পর ২–৩ দিন রোদ থেকে চারা রক্ষা করুন ও হালকা সেচ দিন।',
              },
            ];
          case 1:
            return [
              {
                'step': '১. মালচিং ও পানি নিষ্কাশন',
                'detail':
                    'গোড়ায় খড় বা পলিথিন মালচ দিন যাতে আর্দ্রতা থাকে এবং বৃষ্টির পানি না জমে।',
              },
              {
                'step': '২. প্রথম নিড়ানি ও খুঁটি স্থাপন',
                'detail':
                    'আগাছা পরিষ্কার করে গাছ হেলে পড়া ঠেকাতে বাঁশের খুঁটি দিয়ে হালকা বেঁধে দিন।',
              },
            ];
          case 2:
            return [
              {
                'step': '১. ডাল ছাঁটাই ও সুষম সার',
                'detail':
                    'নিচের মরা পাতা ছেঁটে দিন এবং ফুল-ফল আসার সময় ইউরিয়া ও এমওপি উপরি-প্রয়োগ করুন।',
              },
              {
                'step': '২. ফল ছিদ্রকারী পোকা দমন',
                'detail':
                    'জৈব বালাইনাশক ও সেক্স ফেরোমন ফাঁদ ব্যবহার করে পোকা নিয়ন্ত্রণ করুন।',
              },
            ];
          default:
            return [
              {
                'step': '১. সঠিক পর্যায়ে সংগ্রহ ($harvestDate-এর দিকে)',
                'detail':
                    'দূরবর্তী বাজারের জন্য হালকা লালচে এবং স্থানীয় বাজারের জন্য পুরো পাকা টমেটো সকালে তুলুন।',
              },
              {
                'step': '২. গ্রেডিং ও প্যাকেজিং',
                'detail':
                    'আকার ও মান অনুযায়ী আলাদা করে প্লাস্টিক ক্রেটে সাজিয়ে বাজারজাত করুন।',
              },
            ];
        }
      }

      // সাধারণ ফসলের জন্য ধাপ-ভিত্তিক গাইড (BARI / FAO)
      switch (stageIdx) {
        case 0:
          return [
            {
              'step': '১. বীজ শোধন ও সঠিক বপন ($sowingDate)',
              'detail': 'সুস্থ বীজ শোধন করে সঠিক গভীরতা ও দূরত্বে বপন করুন।',
            },
            {
              'step': '২. মূল সার প্রয়োগ',
              'detail':
                  'জমি তৈরির সময় জৈব সার ও অনুমোদিত টিএসপি/এমওপি মাটির সাথে মিশিয়ে দিন।',
            },
          ];
        case 1:
          return [
            {
              'step': '১. মাটির রস বজায় রাখা',
              'detail':
                  'চারা গজানোর সময় মাটিতে পরিমিত আর্দ্রতা রাখুন, তবে জলাবদ্ধতা এড়িয়ে চলুন।',
            },
            {
              'step': '২. আগাছা দমন ও পাতলাকরণ',
              'detail':
                  'অপ্রয়োজনীয় আগাছা তুলে ফেলুন এবং অতিরিক্ত ঘন চারা পাতলা করে দিন।',
            },
          ];
        case 2:
          return [
            {
              'step': '১. উপরি সার ও সেচ ব্যবস্থাপনা',
              'detail':
                  '$season মৌসুম ও ফসলের বৃদ্ধি অনুযায়ী ইউরিয়া উপরি-প্রয়োগ করে হালকা সেচ দিন।',
            },
            {
              'step': '২. সমন্বিত বালাই দমন (IPM)',
              'detail':
                  'সপ্তাহে ২ বার পাতা ও কাণ্ড পরীক্ষা করুন; ফেরোমন ফাঁদ ও জৈব বালাইনাশক ব্যবহার করুন।',
            },
          ];
        default:
          return [
            {
              'step': '১. সেচ বন্ধ ও পরিপক্বতা যাচাই',
              'detail':
                  'কাটার ($harvestDate) ৭–১০ দিন আগে সেচ বন্ধ করে ফসলের রঙ ও পুষ্টতা দেখে নিন।',
            },
            {
              'step': '২. নিরাপদ সংগ্রহ ও সংরক্ষণ',
              'detail':
                  'রোদেলা দিনে ফসল সংগ্রহ করে ছায়াযুক্ত ও শুকনো স্থানে সংরক্ষণ করুন।',
            },
          ];
      }
    }

    // English version
    switch (stageIdx) {
      case 0:
        return [
          {
            'step': '1. Seed Treatment & Sowing (BARI/BRRI)',
            'detail':
                'Treat seeds before sowing ($sowingDate) and apply balanced basal fertilizer.',
          },
          {
            'step': '2. Proper Spacing & Land Prep',
            'detail':
                'Maintain recommended row-to-row spacing for healthy root growth.',
          },
        ];
      case 1:
        return [
          {
            'step': '1. Optimal Moisture & Gap Filling',
            'detail':
                'Keep soil lightly moist and replace weak or dead seedlings promptly.',
          },
          {
            'step': '2. Early Weeding',
            'detail':
                'Clear weeds early to avoid nutrient competition during germination.',
          },
        ];
      case 2:
        return [
          {
            'step': '1. Top-Dressing Fertilizer & Irrigation',
            'detail':
                'Apply recommended Urea top-dressing and irrigate during flowering/fruiting.',
          },
          {
            'step': '2. Integrated Pest Management (IPM)',
            'detail':
                'Inspect leaves weekly; use pheromone traps, perching, or organic sprays.',
          },
        ];
      default:
        return [
          {
            'step': '1. Stop Irrigation Before Harvest',
            'detail':
                'Drain or stop irrigation 7–10 days before harvest ($harvestDate).',
          },
          {
            'step': '2. Timely Harvest & Storage',
            'detail':
                'Harvest at maturity and dry/store in clean, well-ventilated containers.',
          },
        ];
    }
  }

  /// পুরনো মেথড ব্যাকওয়ার্ড কমপ্যাটিবিলিটির জন্য রাখা হলো
  CareStepList getPostSowingChecklist({
    required String cropName,
    required String season,
    required String sowingDate,
    required String harvestDate,
    required bool isBangla,
  }) {
    return getStageSpecificChecklist(
      cropName: cropName,
      stage: isBangla ? 'বাড়ন্ত / পরিচর্যা' : 'Growing / Care',
      season: season,
      sowingDate: sowingDate,
      harvestDate: harvestDate,
      isBangla: isBangla,
    );
  }

  Future<({String text, bool isOffline})> getSmartCropRecommendationAdvice({
    required String zilla,
    required String upazila,
    required String soilType,
    required String season,
    required String waterSupply,
    required bool isBangla,
  }) async {
    final isOnline = await _hasInternetConnection();
    if (!isOnline) {
      return (
        isOffline: true,
        text: isBangla
            ? 'ইন্টারনেট সংযোগ নেই। AI কৃষক পরামর্শ পেতে দয়া করে ইন্টারনেট সংযোগ দিন।'
            : 'No internet connection. Please connect to the internet to get AI Farmer Advice.',
      );
    }

    final apiKey = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty || apiKey == 'YOUR_API_KEY') {
      return (
        isOffline: false,
        text: isBangla
            ? '.env ফাইলে GEMINI_API_KEY পাওয়া যায়নি।'
            : 'GEMINI_API_KEY not found in .env.',
      );
    }

    final prompt = isBangla
        ? '''
তুমি বাংলাদেশের একজন অভিজ্ঞ কৃষি সহকারী AI (KrishiBondhu Assistant)।
কৃষকের জমির তথ্য:
- এলাকা: $upazila, $zilla
- মাটির ধরন: $soilType
- চাষের মৌসুম: $season
- সেচ / পানির সুবিধা: $waterSupply

উক্ত এলাকার সাম্প্রতিক কৃষি নির্দেশিকা (BARI/BRRI) বিবেচনা করে সহজ বাংলায় সংক্ষিপ্ত বুলেট পয়েন্টে জানাও:
১. কোন ২–৩টি ফসল ও জাত সবচেয়ে উপযোগী
২. সার ও সেচ ব্যবস্থাপনা
৩. এই মৌসুমে রোগবালাই এড়াতে সতর্কতা
'''
        : '''
You are an experienced agricultural assistant AI for Bangladeshi farmers (KrishiBondhu Assistant).
Location: $upazila, $zilla | Soil: $soilType | Season: $season | Water: $waterSupply.
Provide concise bullet points on best BARI/BRRI crops, fertilizer/irrigation, and seasonal precautions.
''';

    final aiText = await _generateWithFallback(apiKey: apiKey, prompt: prompt);
    if (aiText != null && aiText.isNotEmpty) {
      return (isOffline: false, text: aiText);
    }
    return (
      isOffline: false,
      text: isBangla
          ? 'এই মুহূর্তে AI সার্ভার থেকে উত্তর পাওয়া যায়নি।'
          : 'Could not retrieve AI advice right now.',
    );
  }

  Future<String> getCropManagementAdvice({
    required String cropName,
    required String season,
    required String landSize,
    required String zilla,
    required String upazila,
    required bool isBangla,
    String? customQuestion,
  }) async {
    final isOnline = await _hasInternetConnection();
    if (!isOnline) {
      return isBangla
          ? 'ইন্টারনেট সংযোগ নেই। লাইভ AI পরামর্শ পেতে দয়া করে ইন্টারনেট সংযোগ দিন।'
          : 'No internet connection. Please connect to the internet for live AI advice.';
    }

    final apiKey = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
    final questionText =
        (customQuestion != null && customQuestion.trim().isNotEmpty)
        ? customQuestion.trim()
        : (isBangla
              ? 'এই ফসল লাগানোর পর থেকে কাটা পর্যন্ত ধাপে ধাপে কী কী পরিচর্যা, সার ও সেচ দিতে হবে সংক্ষেপে বলো।'
              : 'Provide a concise step-by-step post-sowing care, fertilizer, and irrigation guide until harvest.');

    if (apiKey.isNotEmpty && apiKey != 'YOUR_API_KEY') {
      final prompt = isBangla
          ? '''
তুমি বাংলাদেশের একজন অভিজ্ঞ কৃষি সহকারী AI (KrishiBondhu Assistant)।
কৃষকের তথ্য:
- ফসলের নাম: $cropName
- মৌসুম: $season
- জমির পরিমাণ: $landSize
- এলাকা: $upazila, $zilla
- প্রশ্ন: $questionText

BRRI/BARI/FAO নির্দেশিকা অনুযায়ী সহজ বাংলায় সংক্ষিপ্ত বুলেট পয়েন্টে বাস্তবসম্মত পরামর্শ দাও।
'''
          : '''
You are an agricultural assistant AI for Bangladeshi farmers (KrishiBondhu Assistant).
Crop: $cropName | Season: $season | Land: $landSize | Location: $upazila, $zilla
Question: $questionText
Respond concisely in bullet points following BRRI/BARI/FAO guidelines.
''';

      final aiText = await _generateWithFallback(
        apiKey: apiKey,
        prompt: prompt,
      );
      if (aiText != null && aiText.isNotEmpty) return aiText;
    }

    return isBangla
        ? 'এই মুহূর্তে AI সার্ভার থেকে উত্তর পাওয়া যায়নি। কিছুক্ষণ পর আবার চেষ্টা করুন।'
        : 'Could not retrieve AI advice right now. Please try again later.';
  }
}
