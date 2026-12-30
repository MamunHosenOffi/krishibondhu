import '../models/crop_recommendation_model.dart';

typedef OptionMap = Map<String, String>;

class CropRecommendationEngine {
  static const List<OptionMap> soilTypes = [
    {'key': 'loamy', 'bn': 'দোআঁশ মাটি', 'en': 'Loamy Soil'},
    {'key': 'clay', 'bn': 'এঁটেল মাটি', 'en': 'Clay Soil'},
    {'key': 'sandy_loam', 'bn': 'বেলে-দোআঁশ মাটি', 'en': 'Sandy Loam'},
    {'key': 'silt', 'bn': 'পলি মাটি', 'en': 'Silt / Alluvial Soil'},
  ];

  static const List<OptionMap> seasons = [
    {'key': 'rabi', 'bn': 'রবি মৌসুম (অক্টোবর–মার্চ)', 'en': 'Rabi (Oct–Mar)'},
    {'key': 'kharif1', 'bn': 'খরিপ-১ (মার্চ–জুন)', 'en': 'Kharif-1 (Mar–Jun)'},
    {
      'key': 'kharif2',
      'bn': 'খরিপ-২ (জুলাই–অক্টোবর)',
      'en': 'Kharif-2 (Jul–Oct)',
    },
  ];

  static const List<OptionMap> waterLevels = [
    {'key': 'low', 'bn': 'কম সেচ সুবিধা', 'en': 'Low Water / Rainfed'},
    {'key': 'medium', 'bn': 'মাঝারি সেচ', 'en': 'Medium Irrigation'},
    {'key': 'high', 'bn': 'পর্যাপ্ত পানি / সেচ', 'en': 'High Irrigation'},
  ];

  static const List<OptionMap> _allProfiles = [];

  /// অফলাইন-রেডি ও ক্র্যাশ-প্রুফ স্মার্ট রুল ইঞ্জিন (BARI / BRRI ভিত্তিক)
  static List<CropRecommendationItem> recommend({
    required String soilKey,
    required String seasonKey,
    required String waterKey,
    required double moisturePercent,
    required double ph,
  }) {
    final List<CropRecommendationItem> results = [];

    if (seasonKey == 'rabi') {
      results.add(
        CropRecommendationItem(
          cropBn: 'বোরো ধান (ব্রি ধান৮৯ / ব্রি ধান৯২)',
          cropEn: 'Boro Rice (BRRI dhan89 / 92)',
          seasonBn: 'রবি (নভেম্বর–মে)',
          seasonEn: 'Rabi (Nov–May)',
          soilMatchBn: 'এঁটেল ও দোআঁশ',
          soilMatchEn: 'Clay & Loamy',
          durationBn: '১৫৫–১৬০ দিন',
          durationEn: '155–160 days',
          expectedYieldBn: '২২–২৬ মণ/বিঘা',
          expectedYieldEn: '22–26 maund/bigha',
          waterNeedBn: 'বেশি সেচ প্রয়োজন',
          waterNeedEn: 'High irrigation',
          matchScore: _score(
            soilBonus: (soilKey == 'clay' || soilKey == 'loamy') ? 30 : 12,
            waterBonus: waterKey == 'high'
                ? 30
                : (waterKey == 'medium' ? 15 : 0),
            moistureOk: moisturePercent >= 55,
            phOk: ph >= 5.5 && ph <= 7.0,
          ),
          tipsBn: [
            'ব্লাস্ট প্রতিরোধী জাত হিসেবে ব্রি ধান৮৯ বা ব্রি ধান১০২ নির্বাচন করুন।',
            'কিস্তিতে ইউরিয়া সার প্রয়োগ করুন ও সুষম পটাশ দিন।',
          ],
          tipsEn: [
            'Choose blast-resistant varieties like BRRI dhan89 or 102.',
            'Apply urea in splits alongside balanced potash fertilizer.',
          ],
        ),
      );
      results.add(
        CropRecommendationItem(
          cropBn: 'আলু (ডায়মন্ড / বারি আলু-২৫)',
          cropEn: 'Potato (Diamant / BARI Alu-25)',
          seasonBn: 'রবি (নভেম্বর–ফেব্রুয়ারি)',
          seasonEn: 'Rabi (Nov–Feb)',
          soilMatchBn: 'দোআঁশ ও বেলে-দোআঁশ',
          soilMatchEn: 'Loamy & Sandy Loam',
          durationBn: '৮৫–৯৫ দিন',
          durationEn: '85–95 days',
          expectedYieldBn: '৩০–৩৫ মণ/বিঘা',
          expectedYieldEn: '30–35 maund/bigha',
          waterNeedBn: 'মাঝারি সেচ',
          waterNeedEn: 'Medium irrigation',
          matchScore: _score(
            soilBonus: (soilKey == 'sandy_loam' || soilKey == 'loamy')
                ? 30
                : 12,
            waterBonus: waterKey == 'medium' ? 30 : 18,
            moistureOk: moisturePercent >= 40 && moisturePercent <= 70,
            phOk: ph >= 5.2 && ph <= 6.5,
          ),
          tipsBn: [
            'কুয়াশাচ্ছন্ন আবহাওয়ায় নাবি ধসা (Late Blight) প্রতিরোধে আগাম ম্যানকোজেব স্প্রে করুন।',
            'জমিতে পানি জমতে দেবেন না, নিষ্কাশনের নালা পরিষ্কার রাখুন।',
          ],
          tipsEn: [
            'Spray Mancozeb preventively during cool foggy weather against late blight.',
            'Keep drainage furrows clear so water never stagnates.',
          ],
        ),
      );
      results.add(
        CropRecommendationItem(
          cropBn: 'সরিষা (বারি সরিষা-১৪ / বিনা সরিষা-৯)',
          cropEn: 'Mustard (BARI Sarisha-14)',
          seasonBn: 'রবি (অক্টোবর–জানুয়ারি)',
          seasonEn: 'Rabi (Oct–Jan)',
          soilMatchBn: 'দোআঁশ, পলি ও বেলে-দোআঁশ',
          soilMatchEn: 'Loamy, Silt & Sandy Loam',
          durationBn: '৭৫–৮০ দিন',
          durationEn: '75–80 days',
          expectedYieldBn: '৬–৭ মণ/বিঘা',
          expectedYieldEn: '6–7 maund/bigha',
          waterNeedBn: 'কম সেচ (১–২ বার)',
          waterNeedEn: 'Low (1–2 irrigations)',
          matchScore: _score(
            soilBonus: (soilKey == 'loamy' || soilKey == 'silt') ? 30 : 20,
            waterBonus: waterKey == 'low' ? 30 : 20,
            moistureOk: moisturePercent >= 25 && moisturePercent <= 60,
            phOk: ph >= 6.0 && ph <= 7.5,
          ),
          tipsBn: [
            'আমনের পর বোরোর আগে এই স্বল্পমেয়াদী ফসল চাষ করে বাড়তি আয় করা যায়।',
            'সরিষা ক্ষেতে মৌমাছি পরাগায়নে ফলন ১৫–২০% বৃদ্ধি পায়।',
          ],
          tipsEn: [
            'Fits neatly between Aman and Boro rice for extra seasonal profit.',
            'Bee pollination boosts mustard yield by 15–20%.',
          ],
        ),
      );
      results.add(
        CropRecommendationItem(
          cropBn: 'গম (বারি গম-৩৩)',
          cropEn: 'Wheat (BARI Gom-33)',
          seasonBn: 'রবি (নভেম্বর–মার্চ)',
          seasonEn: 'Rabi (Nov–Mar)',
          soilMatchBn: 'দোআঁশ ও পলি',
          soilMatchEn: 'Loamy & Silt',
          durationBn: '১১০–১১৫ দিন',
          durationEn: '110–115 days',
          expectedYieldBn: '১২–১৫ মণ/বিঘা',
          expectedYieldEn: '12–15 maund/bigha',
          waterNeedBn: 'কম থেকে মাঝারি সেচ',
          waterNeedEn: 'Low to medium',
          matchScore: _score(
            soilBonus: (soilKey == 'loamy' || soilKey == 'silt') ? 30 : 16,
            waterBonus: waterKey == 'low' || waterKey == 'medium' ? 28 : 15,
            moistureOk: moisturePercent >= 30 && moisturePercent <= 60,
            phOk: ph >= 6.0 && ph <= 7.5,
          ),
          tipsBn: [
            'ব্লাস্ট প্রতিরোধী ও জিংকসমৃদ্ধ বারি গম-৩৩ বপনের সেরা সময় ১৫–৩০ নভেম্বর।',
            'বপনের আগে অবশ্যই বীজ শোধন করুন।',
          ],
          tipsEn: [
            'Sow blast-resistant BARI Gom-33 between November 15 and 30.',
            'Always treat seeds before sowing.',
          ],
        ),
      );
    } else if (seasonKey == 'kharif1') {
      results.add(
        CropRecommendationItem(
          cropBn: 'আউশ ধান (ব্রি ধান৪৮ / ব্রি ধান৯৮)',
          cropEn: 'Aus Rice (BRRI dhan48 / 98)',
          seasonBn: 'খরিপ-১ (মার্চ–জুলাই)',
          seasonEn: 'Kharif-1 (Mar–Jul)',
          soilMatchBn: 'দোআঁশ ও এঁটেল',
          soilMatchEn: 'Loamy & Clay',
          durationBn: '১১০–১১৫ দিন',
          durationEn: '110–115 days',
          expectedYieldBn: '১৬–১৮ মণ/বিঘা',
          expectedYieldEn: '16–18 maund/bigha',
          waterNeedBn: 'বৃষ্টিনির্ভর / মাঝারি সেচ',
          waterNeedEn: 'Rainfed / Medium',
          matchScore: _score(
            soilBonus: (soilKey == 'loamy' || soilKey == 'clay') ? 30 : 15,
            waterBonus: waterKey == 'medium' || waterKey == 'high' ? 28 : 18,
            moistureOk: moisturePercent >= 45,
            phOk: ph >= 5.5 && ph <= 7.0,
          ),
          tipsBn: [
            'খরা ও কম পানিতেও ব্রি ধান৪৮ ভালো ফলন দেয়।',
            'আগাছা দমন ও সময়মতো ইউরিয়া উপরি প্রয়োগ জরুরি।',
          ],
          tipsEn: [
            'BRRI dhan48 performs well under limited rainfall.',
            'Timely weeding and split urea application are essential.',
          ],
        ),
      );
      results.add(
        CropRecommendationItem(
          cropBn: 'ভুট্টা (হাইব্রিড বারি ভুট্টা)',
          cropEn: 'Maize (BARI Hybrid Maize)',
          seasonBn: 'খরিপ-১ (ফেব্রুয়ারি–জুন)',
          seasonEn: 'Kharif-1 (Feb–Jun)',
          soilMatchBn: 'দোআঁশ ও বেলে-দোআঁশ',
          soilMatchEn: 'Loamy & Sandy Loam',
          durationBn: '১০৫–১১০ দিন',
          durationEn: '105–110 days',
          expectedYieldBn: '৩০–৩৫ মণ/বিঘা',
          expectedYieldEn: '30–35 maund/bigha',
          waterNeedBn: 'মাঝারি সেচ',
          waterNeedEn: 'Medium irrigation',
          matchScore: _score(
            soilBonus: (soilKey == 'loamy' || soilKey == 'sandy_loam')
                ? 30
                : 16,
            waterBonus: waterKey == 'medium' ? 30 : 20,
            moistureOk: moisturePercent >= 35 && moisturePercent <= 65,
            phOk: ph >= 5.8 && ph <= 7.2,
          ),
          tipsBn: [
            'পোল্ট্রি ও গবাদিপশুর খাদ্যের চাহিদার কারণে ভুট্টার বাজারদর ভালো থাকে।',
            'জমিতে জলাবদ্ধতা এড়াতে ভালো নিষ্কাশন রাখুন।',
          ],
          tipsEn: [
            'Strong market demand from poultry and cattle feed industries.',
            'Avoid waterlogging by maintaining drainage channels.',
          ],
        ),
      );
      results.add(
        CropRecommendationItem(
          cropBn: 'পাট (ও-৯৮৯৭ / রবি-১)',
          cropEn: 'Jute (O-9897 / Robi-1)',
          seasonBn: 'খরিপ-১ (মার্চ–জুলাই)',
          seasonEn: 'Kharif-1 (Mar–Jul)',
          soilMatchBn: 'পলি ও দোআঁশ',
          soilMatchEn: 'Silt & Loamy',
          durationBn: '১১০–১২০ দিন',
          durationEn: '110–120 days',
          expectedYieldBn: '১০–১২ মণ আঁশ/বিঘা',
          expectedYieldEn: '10–12 maund fiber/bigha',
          waterNeedBn: 'মাঝারি থেকে বেশি',
          waterNeedEn: 'Medium to high',
          matchScore: _score(
            soilBonus: (soilKey == 'silt' || soilKey == 'loamy') ? 30 : 14,
            waterBonus: waterKey == 'high' || waterKey == 'medium' ? 28 : 12,
            moistureOk: moisturePercent >= 45,
            phOk: ph >= 6.0 && ph <= 7.2,
          ),
          tipsBn: [
            'পাট পচানোর জন্য পরিষ্কার প্রবাহমান পানি ব্যবহার করলে আঁশের মান ও দাম ভালো পাওয়া যায়।',
          ],
          tipsEn: [
            'Retting in clean flowing water yields brighter, higher-value fiber.',
          ],
        ),
      );
    } else {
      // kharif2
      results.add(
        CropRecommendationItem(
          cropBn: 'রোপা আমন ধান (ব্রি ধান৮৭ / ব্রি ধান৭৫)',
          cropEn: 'Transplanted Aman (BRRI dhan87 / 75)',
          seasonBn: 'খরিপ-২ (জুলাই–নভেম্বর)',
          seasonEn: 'Kharif-2 (Jul–Nov)',
          soilMatchBn: 'এঁটেল ও দোআঁশ',
          soilMatchEn: 'Clay & Loamy',
          durationBn: '১১০–১২৫ দিন',
          durationEn: '110–125 days',
          expectedYieldBn: '১৮–২২ মণ/বিঘা',
          expectedYieldEn: '18–22 maund/bigha',
          waterNeedBn: 'বৃষ্টিনির্ভর / পর্যাপ্ত পানি',
          waterNeedEn: 'Rainfed / High',
          matchScore: _score(
            soilBonus: (soilKey == 'clay' || soilKey == 'loamy') ? 30 : 14,
            waterBonus: waterKey == 'high' || waterKey == 'medium' ? 30 : 14,
            moistureOk: moisturePercent >= 50,
            phOk: ph >= 5.5 && ph <= 7.0,
          ),
          tipsBn: [
            'স্বল্পমেয়াদী ব্রি ধান৭৫ চাষ করলে আমনের পর দ্রুত সরিষা বা আলু লাগানো যায়।',
            'পাতা মোড়ানো ও মাজরা পোকার জন্য আলোক ফাঁদ ব্যবহার করুন।',
          ],
          tipsEn: [
            'Short-duration BRRI dhan75 lets you plant mustard or potato right after harvest.',
            'Use light traps to monitor stem borers and leaf folders.',
          ],
        ),
      );
      results.add(
        CropRecommendationItem(
          cropBn: 'আগাম সবজি (শিম / লাউ / বেগুন)',
          cropEn: 'Early Vegetables (Bean / Gourd / Brinjal)',
          seasonBn: 'খরিপ-২ (আগস্ট–নভেম্বর)',
          seasonEn: 'Kharif-2 (Aug–Nov)',
          soilMatchBn: 'দোআঁশ ও উঁচু জমি',
          soilMatchEn: 'Loamy & High Land',
          durationBn: '৬০–৮০ দিন',
          durationEn: '60–80 days',
          expectedYieldBn: 'উচ্চ বাজারমূল্য ও দ্রুত আয়',
          expectedYieldEn: 'High market value & fast return',
          waterNeedBn: 'মাঝারি (ভালো নিষ্কাশন)',
          waterNeedEn: 'Medium (good drainage)',
          matchScore: _score(
            soilBonus: (soilKey == 'loamy' || soilKey == 'sandy_loam')
                ? 30
                : 18,
            waterBonus: waterKey == 'medium' ? 28 : 18,
            moistureOk: moisturePercent >= 35 && moisturePercent <= 70,
            phOk: ph >= 5.8 && ph <= 7.0,
          ),
          tipsBn: [
            'উঁচু ও পানি নিষ্কাশনের সুবিধাযুক্ত জমিতে বেড তৈরি করে চাষ করুন।',
            'আগাম সবজিতে বাজারে স্বাভাবিকের চেয়ে বেশি দাম পাওয়া যায়।',
          ],
          tipsEn: [
            'Cultivate on raised beds with good drainage on high land.',
            'Early-season vegetables fetch premium market prices.',
          ],
        ),
      );
    }

    results.sort((a, b) => b.matchScore.compareTo(a.matchScore));
    return results;
  }

  static int _score({
    required int soilBonus,
    required int waterBonus,
    required bool moistureOk,
    required bool phOk,
  }) {
    int total = 25 + soilBonus + waterBonus;
    if (moistureOk) total += 10;
    if (phOk) total += 5;
    if (total > 98) return 98;
    if (total < 45) return 45;
    return total;
  }

  static bool get ignore => _allProfiles.isEmpty;
}
