class CropRecommendationItem {
  final String cropBn;
  final String cropEn;
  final String seasonBn;
  final String seasonEn;
  final String soilMatchBn;
  final String soilMatchEn;
  final String durationBn;
  final String durationEn;
  final String expectedYieldBn;
  final String expectedYieldEn;
  final String waterNeedBn;
  final String waterNeedEn;
  final int matchScore; // 0-100
  final List<String> tipsBn;
  final List<String> tipsEn;

  const CropRecommendationItem({
    required this.cropBn,
    required this.cropEn,
    required this.seasonBn,
    required this.seasonEn,
    required this.soilMatchBn,
    required this.soilMatchEn,
    required this.durationBn,
    required this.durationEn,
    required this.expectedYieldBn,
    required this.expectedYieldEn,
    required this.waterNeedBn,
    required this.waterNeedEn,
    required this.matchScore,
    required this.tipsBn,
    required this.tipsEn,
  });
}

/// ভবিষ্যতে ESP32 + Soil Moisture Sensor থেকে আসা ডেটার জন্য মডেল
class IotSensorSnapshot {
  final double moisturePercent;
  final double ph;
  final double temperatureC;
  final bool isLiveDevice;
  final DateTime updatedAt;

  const IotSensorSnapshot({
    required this.moisturePercent,
    required this.ph,
    required this.temperatureC,
    required this.isLiveDevice,
    required this.updatedAt,
  });
}
