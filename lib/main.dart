import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Weather App',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F172A),
          elevation: 0,
        ),
      ),
      home: const WeatherHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final TextEditingController _searchController = TextEditingController();
  String _city = 'London';
  bool _isLoading = false;
  String _errorMessage = '';

  WeatherData? _weatherData;

  @override
  void initState() {
    super.initState();
    _fetchWeather(_city);
  }

  Future<void> _fetchWeather(String city) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final geoResponse = await http.get(
        Uri.parse(
          'https://geocoding-api.open-meteo.com/v1/search?name=$city&count=1&language=en&format=json',
        ),
      );

      if (geoResponse.statusCode == 200) {
        final geoData = jsonDecode(geoResponse.body);
        if (geoData['results'] != null && geoData['results'].isNotEmpty) {
          final lat = geoData['results'][0]['latitude'];
          final lon = geoData['results'][0]['longitude'];
          final cityName = geoData['results'][0]['name'];
          final country = geoData['results'][0]['country'] ?? '';

          final weatherResponse = await http.get(
            Uri.parse(
              'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,weather_code,wind_speed_10m,relative_humidity_2m&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto',
            ),
          );

          if (weatherResponse.statusCode == 200) {
            final weatherJson = jsonDecode(weatherResponse.body);
            setState(() {
              _weatherData = WeatherData.fromJson(
                weatherJson,
                cityName,
                country,
              );
              _city = cityName;
            });
          } else {
            setState(() {
              _errorMessage = 'Failed to fetch weather data.';
            });
          }
        } else {
          setState(() {
            _errorMessage = 'City not found.';
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Failed to fetch location data.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred. Check your internet connection.';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _handleSearch() {
    if (_searchController.text.isNotEmpty) {
      FocusScope.of(context).unfocus(); // Close keyboard
      _fetchWeather(_searchController.text);
      _searchController.clear();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Weather Forecast',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildSearchBar(),
              const SizedBox(height: 24),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage.isNotEmpty
                    ? Center(
                        child: Text(
                          _errorMessage,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 16,
                          ),
                        ),
                      )
                    : _weatherData != null
                    ? _buildWeatherContent()
                    : const Center(
                        child: Text('Search for a city to get started'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search city...',
          hintStyle: TextStyle(color: Colors.grey.shade400),
          prefixIcon: const Icon(Icons.search, color: Colors.blueAccent),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
        ),
        onSubmitted: (_) => _handleSearch(),
      ),
    );
  }

  Widget _buildWeatherContent() {
    return RefreshIndicator(
      onRefresh: () => _fetchWeather(_city),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildCurrentWeather(),
          const SizedBox(height: 32),
          const Text(
            '7-Day Forecast',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildDailyForecast(),
        ],
      ),
    );
  }

  Widget _buildCurrentWeather() {
    final current = _weatherData!.current;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            '${_weatherData!.cityName}, ${_weatherData!.country}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            DateFormat('EEEE, MMM d').format(DateTime.now()),
            style: TextStyle(fontSize: 16, color: Colors.blue.shade100),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                WeatherHelper.getWeatherIcon(current.weatherCode),
                size: 80,
                color: Colors.white,
              ),
              const SizedBox(width: 24),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${current.temperature.round()}°',
                    style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    WeatherHelper.getWeatherDescription(current.weatherCode),
                    style: const TextStyle(
                      fontSize: 20,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildWeatherDetailItem(
                Icons.water_drop,
                '${current.humidity}%',
                'Humidity',
              ),
              _buildWeatherDetailItem(
                Icons.air,
                '${current.windSpeed} km/h',
                'Wind',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherDetailItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue.shade100, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.blue.shade100),
        ),
      ],
    );
  }

  Widget _buildDailyForecast() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _weatherData!.daily.length,
      itemBuilder: (context, index) {
        final daily = _weatherData!.daily[index];
        final date = DateTime.parse(daily.time);
        final dayName = index == 0 ? 'Today' : DateFormat('EEEE').format(date);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  dayName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Icon(
                  WeatherHelper.getWeatherIcon(daily.weatherCode),
                  color: Colors.blueAccent,
                ),
              ),
              Expanded(
                flex: 2,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${daily.tempMax.round()}°',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${daily.tempMin.round()}°',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// --- Models ---

class WeatherData {
  final String cityName;
  final String country;
  final CurrentWeather current;
  final List<DailyWeather> daily;

  WeatherData({
    required this.cityName,
    required this.country,
    required this.current,
    required this.daily,
  });

  factory WeatherData.fromJson(
    Map<String, dynamic> json,
    String cityName,
    String country,
  ) {
    final currentJson = json['current'];
    final dailyJson = json['daily'];

    List<DailyWeather> dailyForecast = [];
    for (int i = 0; i < dailyJson['time'].length; i++) {
      dailyForecast.add(
        DailyWeather(
          time: dailyJson['time'][i],
          weatherCode: dailyJson['weather_code'][i],
          tempMax: dailyJson['temperature_2m_max'][i],
          tempMin: dailyJson['temperature_2m_min'][i],
        ),
      );
    }

    return WeatherData(
      cityName: cityName,
      country: country,
      current: CurrentWeather(
        temperature: currentJson['temperature_2m'],
        weatherCode: currentJson['weather_code'],
        windSpeed: currentJson['wind_speed_10m'],
        humidity: currentJson['relative_humidity_2m'],
      ),
      daily: dailyForecast,
    );
  }
}

class CurrentWeather {
  final double temperature;
  final int weatherCode;
  final double windSpeed;
  final int humidity;

  CurrentWeather({
    required this.temperature,
    required this.weatherCode,
    required this.windSpeed,
    required this.humidity,
  });
}

class DailyWeather {
  final String time;
  final int weatherCode;
  final double tempMax;
  final double tempMin;

  DailyWeather({
    required this.time,
    required this.weatherCode,
    required this.tempMax,
    required this.tempMin,
  });
}

// --- Helpers ---

class WeatherHelper {
  static String getWeatherDescription(int code) {
    switch (code) {
      case 0:
        return 'Clear sky';
      case 1:
      case 2:
      case 3:
        return 'Partly cloudy';
      case 45:
      case 48:
        return 'Fog';
      case 51:
      case 53:
      case 55:
        return 'Drizzle';
      case 61:
      case 63:
      case 65:
        return 'Rain';
      case 71:
      case 73:
      case 75:
        return 'Snow';
      case 80:
      case 81:
      case 82:
        return 'Rain showers';
      case 95:
      case 96:
      case 99:
        return 'Thunderstorm';
      default:
        return 'Unknown';
    }
  }

  static IconData getWeatherIcon(int code) {
    switch (code) {
      case 0:
        return Icons.wb_sunny;
      case 1:
      case 2:
      case 3:
        return Icons.cloud;
      case 45:
      case 48:
        return Icons.foggy;
      case 51:
      case 53:
      case 55:
      case 61:
      case 63:
      case 65:
      case 80:
      case 81:
      case 82:
        return Icons.water_drop;
      case 71:
      case 73:
      case 75:
        return Icons.ac_unit;
      case 95:
      case 96:
      case 99:
        return Icons.flash_on;
      default:
        return Icons.help_outline;
    }
  }
}
