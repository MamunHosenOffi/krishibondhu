import '../models/crop_disease_model.dart';

typedef CropCategoryMap = Map<String, String>;

class CropDiseaseDatabase {
  static const List<CropCategoryMap> cropCategories = [
    {'key': 'all', 'bn': 'সব ফসল', 'en': 'All Crops'},
    {'key': 'Rice', 'bn': 'ধান', 'en': 'Rice'},
    {'key': 'Potato', 'bn': 'আলু', 'en': 'Potato'},
    {'key': 'Wheat', 'bn': 'গম', 'en': 'Wheat'},
    {'key': 'Tomato', 'bn': 'টমেটো', 'en': 'Tomato'},
    {'key': 'Brinjal', 'bn': 'বেগুন', 'en': 'Brinjal'},
    {'key': 'Chili', 'bn': 'মরিচ', 'en': 'Chili'},
    {'key': 'Onion', 'bn': 'পেঁয়াজ', 'en': 'Onion'},
    {'key': 'Maize', 'bn': 'ভুট্টা', 'en': 'Maize'},
    {'key': 'Mango', 'bn': 'আম', 'en': 'Mango'},
    {'key': 'Banana', 'bn': 'কলা', 'en': 'Banana'},
  ];

  static const List<CropDiseaseModel> allDiseases = [
    // ======================== ধান (RICE - BRRI / IRRI) ========================
    CropDiseaseModel(
      id: 'rice_blast',
      cropBn: 'ধান',
      cropEn: 'Rice',
      diseaseNameBn: 'ধানের ব্লাস্ট রোগ (লিফ ও নেক ব্লাস্ট)',
      diseaseNameEn: 'Rice Blast (Leaf & Neck Blast)',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'high',
      sourceTag: 'BRRI / IRRI',
      symptomsBn: [
        'পাতায় চোখের মতো (ডিম্বাকৃতি) দাগ দেখা যায়, যার মাঝখানটা ধূসর বা সাদা ও কিনারা বাদামি।',
        'দাগগুলো বড় হয়ে পুরো পাতা শুকিয়ে ঝলসে যায়।',
        'শীষ বের হওয়ার সময় গিঁট বা শীষের গোড়ায় কালো দাগ পড়ে এবং শীষ ভেঙে চিটা হয়ে যায় (নেক ব্লাস্ট)।',
      ],
      symptomsEn: [
        'Diamond or eye-shaped lesions on leaves with gray/white centers and brown borders.',
        'Spots merge and dry out the entire leaf blade.',
        'Dark lesions appear on the panicle neck causing grain sterility and broken necks.',
      ],
      preventionBn: [
        'রোগ প্রতিরোধী জাত (যেমন: ব্রি ধান২৮-এর বদলে ব্রি ধান৮৯, ব্রি ধান৯২, ব্রি ধান১০২) চাষ করুন।',
        'অতিরিক্ত ইউরিয়া সার একসাথে প্রয়োগ না করে কিস্তিতে সুষম সার (পটাশসহ) দিন।',
        'জমিতে সবসময় ছিপছিপে পানি ধরে রাখুন, শুকিয়ে যেতে দেবেন না।',
        'বপনের আগে বীজ শোধন করুন (প্রোভেক্স ২০০ / অটোস্টিন প্রতি কেজি বীজে ৩ গ্রাম)।',
      ],
      preventionEn: [
        'Grow resistant varieties (e.g., BRRI dhan89, BRRI dhan92, BRRI dhan102).',
        'Avoid excessive nitrogen (urea); apply balanced potassium fertilizer in splits.',
        'Maintain standing water in the field; avoid drought stress.',
        'Treat seeds before sowing with approved fungicide (3 g/kg seed).',
      ],
      approvedTreatmentBn: [
        'রোগের লক্ষণ দেখা মাত্র ট্রাইসাইক্লাজল ৭৫% ডব্লিউপি (ট্রুপার/ডিফেন্ড) প্রতি লিটার পানিতে ০.৮–১ গ্রাম অথবা এ্যাজোক্সিস্ট্রবিন + ডাইফেনোকোনাজল (এমিস্টার টপ) ১ মি.লি./লিটার পানিতে মিশিয়ে বিকেলে স্প্রে করুন।',
        'নেক ব্লাস্ট প্রতিরোধে শীষ বের হওয়ার সময় (থোড় অবস্থায়) এবং ১০–১২ দিন পর দ্বিতীয়বার স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Spray Tricyclazole 75% WP (0.8–1 g/L water) or Azoxystrobin + Difenoconazole (1 mL/L water) in the late afternoon at first sign.',
        'For neck blast, apply preventively at booting/heading stage and repeat 10–12 days later.',
      ],
      safetyNoteBn:
          'কীটনাশক/ছত্রাকনাশক স্প্রে করার সময় মাস্ক ও গ্লাভস পরুন। ফসল কাটার কমপক্ষে ১৫ দিন আগে স্প্রে বন্ধ রাখুন।',
      safetyNoteEn:
          'Wear mask and gloves while spraying. Stop spraying at least 15 days before harvest.',
    ),
    CropDiseaseModel(
      id: 'rice_blb',
      cropBn: 'ধান',
      cropEn: 'Rice',
      diseaseNameBn: 'পাতাপোড়া রোগ (ব্যাকটেরিয়াল লিফ ব্লাইট)',
      diseaseNameEn: 'Bacterial Leaf Blight (BLB)',
      pathogenTypeBn: 'ব্যাকটেরিয়াজনিত',
      pathogenTypeEn: 'Bacterial',
      severity: 'high',
      sourceTag: 'BRRI / IRRI',
      symptomsBn: [
        'পাতার কিনারা ও ডগা থেকে ঢেউখেলানো হলুদ-সাদা দাগ নিচের দিকে নামতে থাকে।',
        'আক্রান্ত অংশ শুকিয়ে খড়ের মতো হয়ে যায়।',
        'ভোরবেলা আক্রান্ত পাতার কিনারায় হলুদ বা দুধের মতো আঠালো বিন্দু (ওজ) দেখা যায়।',
      ],
      symptomsEn: [
        'Wavy yellow-to-white stripes start from leaf tips and margins moving downward.',
        'Affected tissue dries and turns straw-colored.',
        'Milky or yellow bacterial ooze droplets appear on leaf edges early in the morning.',
      ],
      preventionBn: [
        'আক্রান্ত জমি থেকে পানি নামিয়ে শুকিয়ে নিন (এক সপ্তাহ পর আবার পানি দিন)।',
        'ইউরিয়া সারের উপরি প্রয়োগ সাময়িকভাবে বন্ধ রাখুন এবং বিঘাপ্রতি ৫–৭ কেজি পটাশ (MOP) সার দিন।',
        'রোগমুক্ত ও সুস্থ বীজ ব্যবহার করুন।',
      ],
      preventionEn: [
        'Drain water from infected fields and dry for a week before re-irrigating.',
        'Temporarily stop urea top-dressing and apply extra MOP (potash) fertilizer.',
        'Use clean, certified disease-free seeds.',
      ],
      approvedTreatmentBn: [
        'ব্যাকটেরিয়াজনিত রোগ হওয়ায় ছত্রাকনাশক সরাসরি কাজ করে না; তবে কপার অক্সিক্লোরাইড/কপার হাইড্রোক্সাইড (সালফোক্স/চ্যাম্পিয়ন) প্রতি লিটার পানিতে ২–৩ গ্রাম স্প্রে করলে ছড়ানো কমে।',
        'প্রতি লিটার পানিতে ৬০ গ্রাম পটাশ, ৬০ গ্রাম থিওভিট ও ২০ গ্রাম জিংক সালফেট মিশিয়ে স্প্রে করলে দ্রুত সুফল পাওয়া যায় (BRRI সুপারিশ)।',
      ],
      approvedTreatmentEn: [
        'Fungicides do not cure bacteria directly, though Copper Hydroxide/Oxychloride (2–3 g/L) helps limit spread.',
        'BRRI recommends foliar spray of 60 g Potash + 60 g Thiovit + 20 g Zinc Sulfate per 10 L water.',
      ],
      safetyNoteBn:
          'একই স্প্রেয়ারে অন্য ওষুধ মেশানোর আগে পরিষ্কার পানি দিয়ে ধুয়ে নিন।',
      safetyNoteEn:
          'Rinse sprayer thoroughly with clean water before mixing any other agrochemical.',
    ),
    CropDiseaseModel(
      id: 'rice_sheath_blight',
      cropBn: 'ধান',
      cropEn: 'Rice',
      diseaseNameBn: 'খোলপোড়া রোগ (শিথ ব্লাইট)',
      diseaseNameEn: 'Sheath Blight',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'medium',
      sourceTag: 'BRRI / IRRI',
      symptomsBn: [
        'পানির স্তরের ঠিক ওপরে ধানের খোলে সবুজ-ধূসর ডিম্বাকৃতি দাগ দেখা যায়।',
        'দাগগুলো বড় হয়ে সাপের খোলসের মতো (বাদামি কিনারা ও ধূসর মাঝখান) দেখতে হয়।',
        'আক্রান্ত ধান গাছ নুয়ে পড়ে এবং শীষে দানা পুষ্ট হয় না।',
      ],
      symptomsEn: [
        'Greenish-gray oval lesions appear on leaf sheaths just above the waterline.',
        'Lesions expand with dark brown borders giving a snakeskin appearance.',
        'Plants lodge easily and grains fail to fill properly.',
      ],
      preventionBn: [
        'চারা ঘন করে রোপণ না করে সঠিক দূরত্বে (২০x২০ সেমি) লাগান যাতে আলো-বাতাস চলাচল করে।',
        'জমির আইল পরিষ্কার রাখুন এবং ফসল কাটার পর নাড়া পুড়িয়ে ফেলুন।',
      ],
      preventionEn: [
        'Avoid dense planting; maintain proper spacing (20×20 cm) for airflow.',
        'Keep bunds weed-free and destroy infected crop residue after harvest.',
      ],
      approvedTreatmentBn: [
        'হেক্সাকোনাজল (কন্টাফ/হেজা) ১ মি.লি./লিটার অথবা অ্যাজোক্সিস্ট্রবিন + ডাইফেনোকোনাজল (এমিস্টার টপ) ১ মি.লি./লিটার পানিতে মিশিয়ে গাছের গোড়ার দিকে ভালোভাবে স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Spray Hexaconazole (1 mL/L) or Azoxystrobin + Difenoconazole (1 mL/L) targeting the lower stem/sheath.',
      ],
      safetyNoteBn:
          'স্প্রে করার সময় পানির স্তর কিছুটা কম রাখলে ওষুধ গাছের গোড়ায় ভালোভাবে লাগে।',
      safetyNoteEn:
          'Lower field water slightly while spraying so fungicide reaches the lower sheath.',
    ),

    // ======================== আলু (POTATO - BARI / FAO) ========================
    CropDiseaseModel(
      id: 'potato_late_blight',
      cropBn: 'আলু',
      cropEn: 'Potato',
      diseaseNameBn: 'আলুর নাবি ধসা রোগ (লেট ব্লাইট)',
      diseaseNameEn: 'Potato Late Blight',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'high',
      sourceTag: 'BARI / FAO',
      symptomsBn: [
        'পাতায় পানিতে ভেজা ফ্যাকাশে সবুজ থেকে কালো-বাদামি দাগ দ্রুত ছড়ায়।',
        'কুয়াশাচ্ছন্ন ও ঠান্ডা আবহাওয়ায় পাতার নিচে সাদা তুলার মতো ছত্রাকের আস্তরণ দেখা যায়।',
        'আক্রান্ত জমি থেকে পচা গন্ধ বের হয় এবং আলুতে লালচে-বাদামি পচন ধরে।',
      ],
      symptomsEn: [
        'Water-soaked pale green to dark brown lesions spread rapidly on leaves.',
        'In cool, foggy weather, white fuzzy fungal growth appears under leaves.',
        'Fields emit a rotting odor and tubers develop reddish-brown decay.',
      ],
      preventionBn: [
        'রোগমুক্ত প্রত্যয়িত আলু বীজ ব্যবহার করুন এবং কুয়াশাচ্ছন্ন আবহাওয়ায় আগাম সতর্কতা নিন।',
        'সন্ধ্যার আগে সেচ দেবেন না যাতে পাতা রাতে শুকনো থাকে।',
        'গাছের গোড়ায় ভালোভাবে মাটি তুলে দিন যাতে ছত্রাক আলুতে না পৌঁছায়।',
      ],
      preventionEn: [
        'Use certified disease-free seed tubers and monitor closely during foggy weather.',
        'Avoid evening irrigation so foliage stays dry overnight.',
        'Hill soil firmly around stems to shield tubers from spores.',
      ],
      approvedTreatmentBn: [
        'প্রতিরোধক হিসেবে ম্যানকোজেব (ডাইথেন এম-৪৫ / ইন্ডোফিল) প্রতি লিটার পানিতে ২ গ্রাম ৭–১০ দিন পরপর স্প্রে করুন।',
        'রোগ দেখা দিলে মেটালাক্সিল + ম্যানকোজেব (রিডোমিল গোল্ড) ২ গ্রাম/লিটার অথবা ডাইমেথোমর্ফ + ম্যানকোজেব (অ্যাক্রোব্যাট এমজেড) ২ গ্রাম/লিটার স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Apply Mancozeb (2 g/L) preventively every 7–10 days.',
        'At first symptom, spray Metalaxyl + Mancozeb (2 g/L) or Dimethomorph + Mancozeb (2 g/L).',
      ],
      safetyNoteBn:
          'একই গ্রুপের ছত্রাকনাশক বারবার না দিয়ে ঘুরিয়ে ফিরিয়ে স্প্রে করুন এবং আলু তোলার ১৫ দিন আগে স্প্রে বন্ধ করুন।',
      safetyNoteEn:
          'Rotate fungicide groups to prevent resistance. Stop spraying 15 days before harvest.',
    ),

    // ======================== গম (WHEAT - BWMRI / BARI) ========================
    CropDiseaseModel(
      id: 'wheat_blast',
      cropBn: 'গম',
      cropEn: 'Wheat',
      diseaseNameBn: 'গমের ব্লাস্ট রোগ',
      diseaseNameEn: 'Wheat Blast',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'high',
      sourceTag: 'BWMRI / BARI',
      symptomsBn: [
        'গমের শীষ বের হওয়ার পর আক্রান্ত অংশ সাদাটে বা ফ্যাকাশে হয়ে শুকিয়ে যায়।',
        'আক্রান্ত শীষের নিচের অংশ সবুজ থাকলেও উপরের অংশ চিটা ও শুকনো দেখায়।',
        'শীষের গোড়ার ডাঁটায় কালো বা ধূসর দাগ দেখা যায়।',
      ],
      symptomsEn: [
        'Infected wheat spikes bleach white and dry out prematurely after heading.',
        'Lower spikelets may stay green while upper spikelets turn sterile and white.',
        'Dark gray or black lesions appear on the rachis (spike stem).',
      ],
      preventionBn: [
        'ব্লাস্ট প্রতিরোধী জাত (যেমন: বারি গম ৩৩) চাষ করুন এবং নির্ধারিত সময় (নভেম্বর ১৫–৩০) বপন করুন।',
        'প্রোভেক্স ২০০ বা অটোস্টিন দিয়ে বীজ শোধন করে বপন করুন।',
      ],
      preventionEn: [
        'Plant blast-resistant varieties (e.g., BARI Gom 33) during optimal sowing window (Nov 15–30).',
        'Treat seed before sowing with Carboxin + Thiram or Carbendazim.',
      ],
      approvedTreatmentBn: [
        'শীষ বের হওয়ার সময় (শুরুতে) প্রতিরোধক হিসেবে অ্যাজোক্সিস্ট্রবিন + টেবুকোনাজল বা ন্যাটিভো ৭৫ ডব্লিউজি (০.৬ গ্রাম/লিটার পানি) এবং ১২–১৫ দিন পর পুনরায় স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Spray Tebuconazole + Trifloxystrobin (0.6 g/L) at early heading and repeat 12–15 days later.',
      ],
      safetyNoteBn:
          'গমের জমিতে রোগের সন্দেহ হলে দ্রুত নিকটস্থ উপ-সহকারী কৃষি কর্মকর্তাকে জানান।',
      safetyNoteEn:
          'Report suspected wheat blast immediately to your local agricultural extension officer.',
    ),

    // ======================== টমেটো (TOMATO - BARI) ========================
    CropDiseaseModel(
      id: 'tomato_leaf_curl',
      cropBn: 'টমেটো',
      cropEn: 'Tomato',
      diseaseNameBn: 'টমেটোর পাতা কোঁকড়ানো রোগ (TYLCV)',
      diseaseNameEn: 'Tomato Yellow Leaf Curl Virus',
      pathogenTypeBn: 'ভাইরাসজনিত (সাদা মাছি বাহিত)',
      pathogenTypeEn: 'Viral (Whitefly Vector)',
      severity: 'high',
      sourceTag: 'BARI / FAO',
      symptomsBn: [
        'নতুন পাতা ছোট হয়ে উপরের দিকে কুঁকড়ে বা নৌকার মতো হয়ে যায়।',
        'পাতার কিনারা ও শিরার মধ্যবর্তী অংশ হলুদ হয়ে যায়।',
        'গাছ খাটো ও ঝোপালো হয়ে যায় এবং ফুল ও ফল ধরা মারাত্মকভাবে কমে যায়।',
      ],
      symptomsEn: [
        'Young leaves shrink and curl upward like a boat or cup.',
        'Leaf margins and interveinal areas turn bright yellow.',
        'Plants become stunted and bushy with drastic drop in flowering and fruit set.',
      ],
      preventionBn: [
        'বীজতলায় ৪০–৫০ মেশের পাতলা মশারি নেট দিয়ে চারা ঢেকে রাখুন।',
        'জমিতে হলুদ আঠালো ফাঁদ (ইয়েলো স্টিকি ট্র্যাপ) ব্যবহার করুন।',
        'আক্রান্ত গাছ দেখামাত্র তুলে মাটিতে পুঁতে বা পুড়িয়ে ফেলুন।',
      ],
      preventionEn: [
        'Cover nursery seedbeds with 40–50 mesh insect-proof netting.',
        'Hang yellow sticky traps across the plot to monitor whiteflies.',
        'Rogue out and destroy infected plants immediately.',
      ],
      approvedTreatmentBn: [
        'ভাইরাসের কোনো সরাসরি ওষুধ নেই; বাহক পোকা সাদা মাছি দমনে ইমিডাক্লোপ্রিড (টিডো/ইমিটাফ) ০.৫ মি.লি./লিটার বা থায়ামেথক্সাম ০.২ গ্রাম/লিটার পানিতে স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'No direct cure exists for the virus; control the whitefly vector with Imidacloprid (0.5 mL/L) or Thiamethoxam (0.2 g/L).',
      ],
      safetyNoteBn: 'মৌমাছির ক্ষতি এড়াতে দুপুরের বদলে শেষ বিকেলে স্প্রে করুন।',
      safetyNoteEn:
          'Spray in the late afternoon to protect honeybees and beneficial pollinators.',
    ),

    // ======================== বেগুন (BRINJAL - BARI) ========================
    CropDiseaseModel(
      id: 'brinjal_bacterial_wilt',
      cropBn: 'বেগুন',
      cropEn: 'Brinjal',
      diseaseNameBn: 'বেগুনের ঢলে পড়া রোগ (ব্যাকটেরিয়াল উইল্ট)',
      diseaseNameEn: 'Brinjal Bacterial Wilt',
      pathogenTypeBn: 'ব্যাকটেরিয়াজনিত',
      pathogenTypeEn: 'Bacterial',
      severity: 'high',
      sourceTag: 'BARI',
      symptomsBn: [
        'সবুজ ও সতেজ গাছ হঠাৎ করেই ঢলে পড়ে এবং শুকিয়ে মারা যায়।',
        'আক্রান্ত গাছের কাণ্ড কেটে স্বচ্ছ পানিতে ডুবিয়ে রাখলে সাদা সুতোর মতো রস (ওজ) বের হতে দেখা যায়।',
      ],
      symptomsEn: [
        'Healthy green plants suddenly wilt and collapse without prior yellowing.',
        'Cut stem dipped in clear water releases milky white bacterial threads (ooze).',
      ],
      preventionBn: [
        'জমিতে শস্য পর্যায় (Crop Rotation) অনুসরণ করুন—একই জমিতে বারবার বেগুন/টমেটো/আলু চাষ করবেন না।',
        'জমি তৈরির সময় প্রতি শতকে ১ কেজি ডলোচুন প্রয়োগ করুন।',
        'আক্রান্ত গাছ মাটিসহ তুলে পুড়িয়ে ফেলুন এবং গর্তে ব্লিচিং পাউডার বা চুন দিন।',
      ],
      preventionEn: [
        'Practice crop rotation; avoid planting brinjal, tomato, or potato consecutively.',
        'Apply agricultural lime (1 kg/decimal) during land preparation.',
        'Remove wilted plants with soil and apply lime/bleaching powder in the pit.',
      ],
      approvedTreatmentBn: [
        'ব্যাকটেরিয়াল উইল্টের কার্যকর কোনো রাসায়নিক নিরাময় নেই; তবে ট্রাইকোডার্মা-সমৃদ্ধ কম্পোস্ট ও সুস্থ গ্রাফটেড চারা (জংলি বেগুনের ওপর জোড় কলম) ব্যবহারই সবচেয়ে নিরাপদ সমাধান।',
      ],
      approvedTreatmentEn: [
        'No effective chemical cure exists; grafted seedlings on resistant wild eggplant rootstock and Trichoderma compost offer best control.',
      ],
      safetyNoteBn:
          'আক্রান্ত জমির পানি যেন সুস্থ জমিতে না যায় সেদিকে খেয়াল রাখুন।',
      safetyNoteEn:
          'Prevent irrigation runoff from infected plots from entering healthy fields.',
    ),

    // ======================== মরিচ (CHILI - BARI) ========================
    CropDiseaseModel(
      id: 'chili_anthracnose',
      cropBn: 'মরিচ',
      cropEn: 'Chili',
      diseaseNameBn: 'মরিচের ফল পচা ও ডগা মরা রোগ (অ্যানথ্রাকনোজ)',
      diseaseNameEn: 'Chili Anthracnose & Dieback',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'medium',
      sourceTag: 'BARI',
      symptomsBn: [
        'পাকা বা কাঁচা মরিচের গায়ে বৃত্তাকার কালো ও ডেবে যাওয়া দাগ পড়ে।',
        'গাছের ডগা ওপর থেকে নিচের দিকে শুকিয়ে কালো হয়ে মরে যায় (ডাইব্যাক)।',
      ],
      symptomsEn: [
        'Sunken circular black lesions appear on green or ripe chili fruits.',
        'Twigs and branch tips dry out and turn black moving downward (dieback).',
      ],
      preventionBn: [
        'রোগমুক্ত মরিচ থেকে বীজ সংগ্রহ করুন এবং বপনের আগে বীজ শোধন করুন।',
        'আক্রান্ত ফল ও ডগা সংগ্রহ করে ধ্বংস করুন।',
      ],
      preventionEn: [
        'Collect seed from disease-free fruits and treat before sowing.',
        'Prune and destroy infected fruits and dead twigs.',
      ],
      approvedTreatmentBn: [
        'অ্যাজোক্সিস্ট্রবিন + ডাইফেনোকোনাজল (এমিস্টার টপ) ১ মি.লি./লিটার অথবা কার্বেন্ডাজিম (অটোস্টিন) ২ গ্রাম/লিটার পানিতে মিশিয়ে ১০–১২ দিন পরপর স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Spray Azoxystrobin + Difenoconazole (1 mL/L) or Carbendazim (2 g/L) every 10–12 days.',
      ],
      safetyNoteBn:
          'মরিচ তোলার অন্তত ৭–১০ দিন আগে ছত্রাকনাশক স্প্রে বন্ধ রাখুন।',
      safetyNoteEn:
          'Wait at least 7–10 days after spraying before harvesting chilies.',
    ),

    // ======================== পেঁয়াজ (ONION - BARI) ========================
    CropDiseaseModel(
      id: 'onion_purple_blotch',
      cropBn: 'পেঁয়াজ',
      cropEn: 'Onion',
      diseaseNameBn: 'পেঁয়াজের বেগুনি দাগ রোগ (পার্পল ব্লচ)',
      diseaseNameEn: 'Onion Purple Blotch',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'medium',
      sourceTag: 'BARI',
      symptomsBn: [
        'পাতায় ও ফুলের ডাঁটায় প্রথমে সাদাটে ছোট দাগ দেখা যায়, যা পরে বড় হয়ে বেগুনি-বাদামি রং ধারণ করে।',
        'দাগের চারপাশে হলুদ বলয় থাকে এবং পাতা ভেঙে শুকিয়ে যায়।',
      ],
      symptomsEn: [
        'Small whitish spots on leaves and seed stalks enlarge into purplish-brown lesions.',
        'Lesions are bordered by yellow halos causing leaves to collapse and dry.',
      ],
      preventionBn: [
        'জমিতে পানি নিষ্কাশনের সুব্যবস্থা রাখুন এবং সুষম সার দিন।',
        'আগাছা পরিষ্কার রাখুন ও শস্য পর্যায় অনুসরণ করুন।',
      ],
      preventionEn: [
        'Ensure proper field drainage and balanced fertilization.',
        'Keep fields weed-free and rotate crops seasonally.',
      ],
      approvedTreatmentBn: [
        'ইপ্রোডিয়ন (রোভরাল ৫০ ডব্লিউপি) ২ গ্রাম/লিটার অথবা ম্যানকোজেব + মেটালাক্সিল ২ গ্রাম/লিটার পানিতে আঠা (ট্রিকস/সাবান গুঁড়া সামান্য) মিশিয়ে স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Spray Iprodione 50% WP (2 g/L) or Mancozeb + Metalaxyl (2 g/L) with a mild sticker/adjuvant.',
      ],
      safetyNoteBn:
          'পেঁয়াজের পাতা পিচ্ছিল হওয়ায় স্প্রের সাথে সামান্য স্টিকার/আঠা মেশালে ভালো কাজ করে।',
      safetyNoteEn:
          'Add a mild agricultural sticker so spray adheres to waxy onion leaves.',
    ),

    // ======================== ভুট্টা (MAIZE - BARI) ========================
    CropDiseaseModel(
      id: 'maize_turcicum_blight',
      cropBn: 'ভুট্টা',
      cropEn: 'Maize',
      diseaseNameBn: 'ভুট্টার পাতা ঝলসানো রোগ (লিফ ব্লাইট)',
      diseaseNameEn: 'Maize Leaf Blight',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'medium',
      sourceTag: 'BARI / FAO',
      symptomsBn: [
        'নিচের দিকের পাতায় সিগার আকৃতির লম্বাটে ধূসর-সবুজ বা বাদামি দাগ দেখা যায়।',
        'ধীরে ধীরে দাগগুলো উপরের পাতায় ছড়িয়ে পড়ে ও পাতা শুকিয়ে যায়।',
      ],
      symptomsEn: [
        'Long cigar-shaped grayish-green to brown lesions appear on lower leaves.',
        'Lesions gradually spread upward causing premature leaf drying.',
      ],
      preventionBn: [
        'রোগ প্রতিরোধী হাইব্রিড জাত নির্বাচন করুন এবং ফসলের অবশিষ্টাংশ সরিয়ে ফেলুন।',
      ],
      preventionEn: [
        'Select resistant hybrid varieties and clear old crop residue after harvest.',
      ],
      approvedTreatmentBn: [
        'প্রোপিকোনাজল (টিল্ট ২৫০ ইসি) ০.৫ মি.লি./লিটার অথবা ম্যানকোজেব ২ গ্রাম/লিটার পানিতে মিশিয়ে ১০–১২ দিন পরপর স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Spray Propiconazole 250 EC (0.5 mL/L) or Mancozeb (2 g/L) at 10–12 day intervals.',
      ],
      safetyNoteBn:
          'ভুট্টা গাছ লম্বা হওয়ায় মাথায় ক্যাপ ও মুখে মাস্ক পরে স্প্রে করুন।',
      safetyNoteEn: 'Wear a cap and face mask when spraying tall maize plants.',
    ),

    // ======================== আম (MANGO - BARI) ========================
    CropDiseaseModel(
      id: 'mango_anthracnose',
      cropBn: 'আম',
      cropEn: 'Mango',
      diseaseNameBn: 'আমের অ্যানথ্রাকনোজ ও মুকুল ঝরা রোগ',
      diseaseNameEn: 'Mango Anthracnose',
      pathogenTypeBn: 'ছত্রাকজনিত',
      pathogenTypeEn: 'Fungal',
      severity: 'high',
      sourceTag: 'BARI',
      symptomsBn: [
        'আমের মুকুলে কালো দাগ পড়ে, মুকুল শুকিয়ে ঝরে যায়।',
        'কচি ও পাকা আমের গায়ে কালো বৃত্তাকার দাগ দেখা যায় এবং ফল পচে যায়।',
      ],
      symptomsEn: [
        'Black spots appear on mango panicles causing blossoms to dry and drop.',
        'Circular dark sunken spots develop on young and ripening fruits.',
      ],
      preventionBn: [
        'ফল সংগ্রহের পর মরা ডালপালা ছাঁটাই করে বাগান পরিষ্কার রাখুন।',
        'কুয়াশা ও বৃষ্টির পরপরই বাগান পর্যবেক্ষণ করুন।',
      ],
      preventionEn: [
        'Prune dead branches and keep orchard floor clean after harvest.',
        'Inspect trees promptly after fog or light rain.',
      ],
      approvedTreatmentBn: [
        'মুকুল আসার পর (ফুল ফোটার আগে) ও ফল মটরদানার মতো হলে কার্বেন্ডাজিম ১ গ্রাম/লিটার বা ম্যানকোজেব ২ গ্রাম/লিটার পানিতে মিশিয়ে স্প্রে করুন।',
      ],
      approvedTreatmentEn: [
        'Spray Carbendazim (1 g/L) or Mancozeb (2 g/L) before flowering and again at pea-sized fruit stage.',
      ],
      safetyNoteBn:
          'মুকুলে পূর্ণ ফুল ফোটা অবস্থায় (পরাগায়নের সময়) কোনো কীটনাশক/ছত্রাকনাশক স্প্রে করবেন না।',
      safetyNoteEn:
          'Do not spray during peak bloom to avoid harming pollinating insects.',
    ),

    // ======================== কলা (BANANA - BARI / FAO) ========================
    CropDiseaseModel(
      id: 'banana_panama_wilt',
      cropBn: 'কলা',
      cropEn: 'Banana',
      diseaseNameBn: 'কলার পানামা রোগ (ফিউজেরিয়াম উইল্ট)',
      diseaseNameEn: 'Banana Panama Wilt',
      pathogenTypeBn: 'ছত্রাকজনিত (মাটিবাহিত)',
      pathogenTypeEn: 'Fungal (Soil-borne)',
      severity: 'high',
      sourceTag: 'BARI / FAO',
      symptomsBn: [
        'পুরনো ও নিচের পাতা কিনারা থেকে হলুদ হয়ে কাণ্ডের চারপাশে ঝুলে পড়ে (স্কার্টের মতো)।',
        'গাছের গোড়া বা কাণ্ড লম্বালম্বি কাটলে ভেতরে লালচে-বাদামি রেখা দেখা যায়।',
      ],
      symptomsEn: [
        'Older lower leaves turn yellow from edges and collapse around the stem like a skirt.',
        'Internal pseudostem tissue shows reddish-brown vascular discoloration.',
      ],
      preventionBn: [
        'টিস্যু কালচারের সুস্থ চারা রোপণ করুন এবং আক্রান্ত গাছ থেকে চারা নেবেন না।',
        'গর্ত তৈরির সময় পর্যাপ্ত চুন ও ট্রাইকোডার্মা কম্পোস্ট ব্যবহার করুন।',
      ],
      preventionEn: [
        'Use healthy tissue-cultured plantlets; never take suckers from infected mats.',
        'Treat planting pits with agricultural lime and Trichoderma-enriched compost.',
      ],
      approvedTreatmentBn: [
        'আক্রান্ত গাছ গোড়াসহ তুলে পুড়িয়ে ফেলুন এবং গর্তে চুন (২৫০–৫০০ গ্রাম) দিয়ে মাটি ঢেকে রাখুন। ওই স্থানে অন্তত ২–৩ বছর কলা চাষ করবেন না।',
      ],
      approvedTreatmentEn: [
        'Uproot and burn infected plants; drench pit with lime (250–500 g). Avoid replanting banana there for 2–3 years.',
      ],
      safetyNoteBn:
          'আক্রান্ত গাছ কাটার দা বা কোদাল অন্য সুস্থ গাছে ব্যবহারের আগে আগুনে বা জীবাণুনাশকে পরিষ্কার করে নিন।',
      safetyNoteEn:
          'Disinfect knives and digging tools before using them on healthy banana plants.',
    ),
  ];
}
