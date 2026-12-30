import 'package:flutter/material.dart';
import '../../../core/services/weather_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';

class WeatherScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;
  final WeatherData? initialWeather;

  const WeatherScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
    this.initialWeather,
  });

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  WeatherData? _weather;
  bool _isLoading = false;
  bool _showPastWeather = false;

  @override
  void initState() {
    super.initState();
    _weather = widget.initialWeather;
    if (_weather == null) {
      _refreshWeather();
    }
  }

  Future<void> _refreshWeather() async {
    setState(() => _isLoading = true);
    final data = await WeatherService.fetchWeather(
      zilla: widget.user.zilla,
      upazila: widget.user.upazila,
    );
    if (!mounted) return;
    setState(() {
      if (data != null) _weather = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        final primaryColor = AppColors.weatherPrimary;
        final bgColor = AppColors.weatherBg;

        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            title: Text(isBn ? 'আবহাওয়া পূর্বাভাস' : 'Weather Forecast'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: isBn ? 'রিফ্রেশ' : 'Refresh',
                onPressed: _refreshWeather,
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // বর্তমান আবহাওয়া কার্ড
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: primaryColor,
                        child: const Icon(
                          Icons.wb_sunny,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${widget.user.upazila}, ${widget.user.zilla}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (_weather != null) ...[
                        Text(
                          '${_weather!.currentTemp.round()}°C • ${_weather!.conditionLabel(isBn)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isBn
                              ? 'আর্দ্রতা: ${_weather!.humidity}% • বাতাস: ${_weather!.windSpeed.round()} কিমি/ঘ'
                              : 'Humidity: ${_weather!.humidity}% • Wind: ${_weather!.windSpeed.round()} km/h',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ] else
                        Text(
                          _isLoading
                              ? (isBn ? 'লোড হচ্ছে...' : 'Loading...')
                              : (isBn
                                    ? 'তথ্য পাওয়া যায়নি'
                                    : 'No data available'),
                          style: const TextStyle(fontSize: 14),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // টগল বাটন: আগামী ৭ দিন / গত ৭ দিন
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: !_showPastWeather
                              ? primaryColor
                              : Colors.grey.shade200,
                          foregroundColor: !_showPastWeather
                              ? Colors.white
                              : Colors.black87,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () =>
                            setState(() => _showPastWeather = false),
                        child: Text(isBn ? 'আগামী ৭ দিন' : 'Next 7 Days'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _showPastWeather
                              ? primaryColor
                              : Colors.grey.shade200,
                          foregroundColor: _showPastWeather
                              ? Colors.white
                              : Colors.black87,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () =>
                            setState(() => _showPastWeather = true),
                        child: Text(isBn ? 'গত ৭ দিন' : 'Previous 7 Days'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ৭ দিনের তালিকা
                Expanded(
                  child: _weather == null
                      ? Center(
                          child: _isLoading
                              ? const CircularProgressIndicator()
                              : Text(
                                  isBn
                                      ? 'আবহাওয়ার তথ্য লোড হয়নি।'
                                      : 'Weather data not loaded.',
                                ),
                        )
                      : ListView.separated(
                          itemCount: _showPastWeather
                              ? _weather!.pastDays.length
                              : _weather!.nextDays.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final day = _showPastWeather
                                ? _weather!.pastDays[index]
                                : _weather!.nextDays[index];
                            final dateStr =
                                '${day.date.day}/${day.date.month}/${day.date.year}';
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: primaryColor.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    day.rainChance >= 40
                                        ? Icons.umbrella_outlined
                                        : Icons.wb_sunny_outlined,
                                    color: primaryColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$dateStr • ${day.conditionLabel(isBn)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        Text(
                                          isBn
                                              ? 'বৃষ্টির সম্ভাবনা: ${day.rainChance}%'
                                              : 'Rain chance: ${day.rainChance}%',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${day.maxTemp.round()}° / ${day.minTemp.round()}°C',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
