import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherDay {
  final DateTime date;
  final double maxTemp;
  final double minTemp;
  final int weatherCode;
  final int rainChance;

  WeatherDay({
    required this.date,
    required this.maxTemp,
    required this.minTemp,
    required this.weatherCode,
    required this.rainChance,
  });

  String conditionLabel(bool isBn) {
    if (weatherCode == 0) return isBn ? 'পরিষ্কার আকাশ' : 'Clear Sky';
    if (weatherCode >= 1 && weatherCode <= 3) {
      return isBn ? 'আংশিক মেঘলা' : 'Partly Cloudy';
    }
    if (weatherCode == 45 || weatherCode == 48) {
      return isBn ? 'কুয়াশাচ্ছন্ন' : 'Foggy';
    }
    if (weatherCode >= 51 && weatherCode <= 67) {
      return isBn ? 'বৃষ্টি' : 'Rain';
    }
    if (weatherCode >= 80 && weatherCode <= 82) {
      return isBn ? 'ঝোড়ো বৃষ্টি' : 'Rain Showers';
    }
    if (weatherCode >= 95) {
      return isBn ? 'বজ্রবৃষ্টি' : 'Thunderstorm';
    }
    return isBn ? 'স্বাভাবিক' : 'Fair';
  }
}

class WeatherData {
  final double currentTemp;
  final int humidity;
  final double windSpeed;
  final int weatherCode;
  final bool isDay;
  final DateTime updatedAt;
  final List<WeatherDay> pastDays;
  final List<WeatherDay> nextDays;

  WeatherData({
    required this.currentTemp,
    required this.humidity,
    required this.windSpeed,
    required this.weatherCode,
    required this.isDay,
    required this.updatedAt,
    required this.pastDays,
    required this.nextDays,
  });

  String conditionLabel(bool isBn) {
    if (weatherCode == 0) return isBn ? 'পরিষ্কার আকাশ' : 'Clear Sky';
    if (weatherCode >= 1 && weatherCode <= 3) {
      return isBn ? 'আংশিক মেঘলা' : 'Partly Cloudy';
    }
    if (weatherCode == 45 || weatherCode == 48) {
      return isBn ? 'কুয়াশাচ্ছন্ন' : 'Foggy';
    }
    if (weatherCode >= 51 && weatherCode <= 67) {
      return isBn ? 'বৃষ্টি হচ্ছে' : 'Rainy';
    }
    if (weatherCode >= 80 && weatherCode <= 82) {
      return isBn ? 'বজ্রবৃষ্টি / ঝোড়ো হাওয়া' : 'Rain Showers';
    }
    if (weatherCode >= 95) {
      return isBn ? 'বজ্রসহ বৃষ্টি' : 'Thunderstorm';
    }
    return isBn ? 'স্বাভাবিক আবহাওয়া' : 'Fair Weather';
  }
}

class WeatherService {
  static const Map<String, List<double>> _zillaCoords = {
    'Mymensingh': [24.7471, 90.4203],
    'Dhaka': [23.8103, 90.4125],
    'Gazipur': [24.0023, 90.4264],
    'Kishoreganj': [24.4449, 90.7766],
    'Bogura': [24.8465, 89.3776],
    'Rangpur': [25.7439, 89.2752],
    'Dinajpur': [25.6217, 88.6355],
    'Rajshahi': [24.3745, 88.6042],
    'Cumilla': [23.4607, 91.1809],
    'Sylhet': [24.8949, 91.8687],
    'Jashore': [23.1664, 89.2081],
    'Barishal': [22.7010, 90.3535],
  };

  static Future<WeatherData?> fetchWeather({
    required String zilla,
    String? upazila,
  }) async {
    try {
      final coords = _zillaCoords[zilla] ?? [23.8103, 90.4125];
      final double lat = coords[0];
      final double lon = coords[1];

      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=$lat&longitude=$lon'
        '&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m,is_day'
        '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max'
        '&timezone=Asia%2FDhaka&past_days=7&forecast_days=8',
      );

      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;

      final Map<String, dynamic> data = jsonDecode(res.body);
      final current = data['current'] as Map<String, dynamic>;
      final daily = data['daily'] as Map<String, dynamic>;

      final times = (daily['time'] as List).cast<String>();
      final maxTemps = (daily['temperature_2m_max'] as List);
      final minTemps = (daily['temperature_2m_min'] as List);
      final codes = (daily['weather_code'] as List);
      final rainChances = (daily['precipitation_probability_max'] as List);

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      final List<WeatherDay> past = [];
      final List<WeatherDay> next = [];

      for (int i = 0; i < times.length; i++) {
        final dDate = DateTime.tryParse(times[i]) ?? todayStart;
        final day = WeatherDay(
          date: dDate,
          maxTemp: (maxTemps[i] as num).toDouble(),
          minTemp: (minTemps[i] as num).toDouble(),
          weatherCode: (codes[i] as num).toInt(),
          rainChance: (rainChances[i] as num?)?.toInt() ?? 0,
        );
        if (dDate.isBefore(todayStart)) {
          past.add(day);
        } else {
          next.add(day);
        }
      }

      return WeatherData(
        currentTemp: (current['temperature_2m'] as num).toDouble(),
        humidity: (current['relative_humidity_2m'] as num).toInt(),
        windSpeed: (current['wind_speed_10m'] as num).toDouble(),
        weatherCode: (current['weather_code'] as num).toInt(),
        isDay: ((current['is_day'] as num?)?.toInt() ?? 1) == 1,
        updatedAt: DateTime.now(),
        pastDays: past.reversed.toList(), // সর্বশেষ দিন উপরে
        nextDays: next.take(7).toList(),
      );
    } catch (_) {
      return null;
    }
  }
}
