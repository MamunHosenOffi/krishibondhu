import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/agri_tip_model.dart';

class KnowledgeHubRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'agriculture_tips';

  /// অ্যাডমিনের যুক্ত করা সব টিপস ও PDF রিয়েলটাইমে আনার জন্য
  Stream<List<AgriTipModel>> streamAgriTips() {
    return _firestore.collection(_collectionName).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AgriTipModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// নতুন টিপস/PDF যোগ করা (অ্যাডমিন)
  Future<void> addAgriTip(AgriTipModel tip) async {
    await _firestore.collection(_collectionName).add(tip.toMap());
  }

  /// টিপস ডিলিট করা (অ্যাডমিন)
  Future<void> deleteAgriTip(String tipId) async {
    await _firestore.collection(_collectionName).doc(tipId).delete();
  }

  /// বাংলাদেশ ও আন্তর্জাতিক অফিসিয়াল কৃষি গাইড ও PDF রিসোর্স
  static final List<AgriTipModel> officialResources = [
    AgriTipModel(
      id: 'bd_brri_rice',
      titleBn: 'আধুনিক ধানের চাষ (BRRI নির্দেশিকা)',
      titleEn: 'Modern Rice Cultivation Handbook (BRRI)',
      descriptionBn:
          'বাংলাদেশ ধান গবেষণা ইনস্টিটিউটের (BRRI) ১০৩ পৃষ্ঠার পূর্ণাঙ্গ নির্দেশিকা—ধানের বীজতলা, চারার বয়স, সার ব্যবস্থাপনা ও রোগবালাই দমন।',
      descriptionEn:
          'BRRI 23rd Edition (103 pages) covering rice seedbeds, seedling age, fertilizer management, and disease control.',
      categoryBn: 'ধান চাষ (PDF)',
      categoryEn: 'Rice Farming (PDF)',
      sourceName: 'BRRI (Bangladesh)',
      season: 'রবি / খরিফ',
      pdfUrl:
          'http://knowledgebank-brri.org/wp-content/uploads/2020/06/ADC.pdf',
      tags: [
        'ধান',
        'বীজতলা',
        'চারা',
        'ব্লাস্ট',
        'ইউরিয়া',
        'rice',
        'paddy',
        'brri',
        'blast',
        'seedling',
      ],
      isInternational: false,
      createdAt: DateTime(2026, 1, 1),
    ),
    AgriTipModel(
      id: 'bd_bari_hatboi',
      titleBn: 'কৃষি প্রযুক্তি হাতবই (BARI)',
      titleEn: 'Krishi Projukti Hatboi (BARI)',
      descriptionBn:
          'তৈলবীজ, কন্দাল, সবজি, ফল, মসলা ও কৃষি যন্ত্রপাতি নিয়ে বাংলাদেশ কৃষি গবেষণা ইনস্টিটিউটের (BARI) পূর্ণাঙ্গ হাতবই (দশম/নবম সংস্করণ ও খণ্ড ১-২)।',
      descriptionEn:
          'BARI comprehensive handbook covering oilseeds, tubers, vegetables, fruits, spices, and farm machinery.',
      categoryBn: 'ফসল ও প্রযুক্তি',
      categoryEn: 'Crops & Tech',
      sourceName: 'BARI (Bangladesh)',
      season: 'সারাবছর',
      pdfUrl: 'https://bari.gov.bd/pages/static-pages/6922dd2a933eb65569e13c23',
      tags: [
        'সবজি',
        'ফল',
        'মসলা',
        'তৈলবীজ',
        'আলু',
        'যন্ত্রপাতি',
        'bari',
        'vegetable',
        'fruit',
        'spice',
      ],
      isInternational: false,
      createdAt: DateTime(2026, 1, 2),
    ),
    AgriTipModel(
      id: 'bd_dae_manual',
      titleBn: 'কৃষি সম্প্রসারণ ম্যানুয়াল ২০১৬ (DAE)',
      titleEn: 'Agricultural Extension Manual 2016 (DAE)',
      descriptionBn:
          'হাওড়, পার্বত্য, বরেন্দ্র, চর ও উপকূলীয় অঞ্চলে কৃষি সম্প্রসারণ কৌশল, নাগরিক সেবা এবং আধুনিক চাষাবাদ নির্দেশিকা।',
      descriptionEn:
          'Official DAE manual covering extension strategies for haor, hilly, barind, char, and coastal regions in Bangladesh.',
      categoryBn: 'সম্প্রসারণ ম্যানুয়াল',
      categoryEn: 'Extension Manual',
      sourceName: 'DAE (Bangladesh)',
      season: 'সারাবছর',
      pdfUrl: 'https://dae.gov.bd/pages/static-pages/6922dfa9933eb65569e13c23',
      tags: [
        'হাওড়',
        'চর',
        'বরেন্দ্র',
        'পাহাড়ি',
        'উপকূল',
        'সম্প্রসারণ',
        'dae',
        'extension',
        'manual',
      ],
      isInternational: false,
      createdAt: DateTime(2026, 1, 3),
    ),
    AgriTipModel(
      id: 'intl_fao_farm_mgmt',
      titleBn: 'ফার্ম ম্যানেজমেন্ট ও মুনাফা গাইড (FAO)',
      titleEn: 'Farm Management Extension Guide (FAO)',
      descriptionBn:
          'আন্তর্জাতিক খামার ব্যবস্থাপনা, উৎপাদন খরচ বিশ্লেষণ, বাজারজাতকরণ, লাভ সর্বোচ্চকরণ এবং ঝুঁকি কমানোর নির্দেশিকা (PDF)।',
      descriptionEn:
          'FAO guide on farm business management, cost of production, gross margin, profit maximization, and risk reduction.',
      categoryBn: 'খামার ব্যবস্থাপনা (PDF)',
      categoryEn: 'Farm Business (PDF)',
      sourceName: 'FAO (International)',
      season: 'সারাবছর',
      pdfUrl: 'https://www.fao.org/4/i0411e/i0411e.pdf',
      tags: [
        'খামার',
        'লাভ',
        'খরচ',
        'বাজার',
        'ব্যবসা',
        'fao',
        'profit',
        'market',
        'cost',
        'risk',
      ],
      isInternational: true,
      createdAt: DateTime(2026, 1, 4),
    ),
    AgriTipModel(
      id: 'intl_fao_crop_manual',
      titleBn: 'ফসল উৎপাদন, কম্পোস্ট ও প্রাকৃতিক বালাইনাশক (FAO)',
      titleEn: 'Crop Production & Natural Pesticides Manual (FAO)',
      descriptionBn:
          'চারা উৎপাদন, গাছের দূরত্ব, মাটির উর্বরতা, কম্পোস্ট তৈরি এবং ঘরোয়া প্রাকৃতিক বালাইনাশক তৈরির আন্তর্জাতিক গাইড (PDF)।',
      descriptionEn:
          'FAO manual covering seedling management, plant spacing, soil fertility, backyard composting, and natural homemade pesticides.',
      categoryBn: 'জৈব কৃষি (PDF)',
      categoryEn: 'Organic Farming (PDF)',
      sourceName: 'FAO (International)',
      season: 'সারাবছর',
      pdfUrl:
          'https://openknowledge.fao.org/server/api/core/bitstreams/aac462ae-90d2-422c-b9e6-3e5336b18b52/content',
      tags: [
        'কম্পোস্ট',
        'জৈব',
        'বালাইনাশক',
        'কীটনাশক',
        'মাটি',
        'চারা',
        'fao',
        'compost',
        'organic',
        'pesticide',
        'soil',
      ],
      isInternational: true,
      createdAt: DateTime(2026, 1, 5),
    ),
  ];
}
