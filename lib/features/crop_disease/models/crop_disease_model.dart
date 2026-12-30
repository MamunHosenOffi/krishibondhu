class CropDiseaseModel {
  final String id;
  final String cropBn;
  final String cropEn;
  final String diseaseNameBn;
  final String diseaseNameEn;
  final String pathogenTypeBn; // ছত্রাক / ব্যাকটেরিয়া / ভাইরাস / পোকামাকড়
  final String pathogenTypeEn;
  final String severity; // 'high' | 'medium' | 'low'
  final String sourceTag; // যেমন: BRRI / BARI / IRRI / FAO
  final List<String> symptomsBn;
  final List<String> symptomsEn;
  final List<String> preventionBn;
  final List<String> preventionEn;
  final List<String> approvedTreatmentBn;
  final List<String> approvedTreatmentEn;
  final String safetyNoteBn;
  final String safetyNoteEn;

  const CropDiseaseModel({
    required this.id,
    required this.cropBn,
    required this.cropEn,
    required this.diseaseNameBn,
    required this.diseaseNameEn,
    required this.pathogenTypeBn,
    required this.pathogenTypeEn,
    required this.severity,
    required this.sourceTag,
    required this.symptomsBn,
    required this.symptomsEn,
    required this.preventionBn,
    required this.preventionEn,
    required this.approvedTreatmentBn,
    required this.approvedTreatmentEn,
    required this.safetyNoteBn,
    required this.safetyNoteEn,
  });
}
