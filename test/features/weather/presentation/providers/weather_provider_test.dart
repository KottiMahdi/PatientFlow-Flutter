import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/features/weather/domain/entities/weather.dart';
import 'package:management_cabinet_medical_mobile/features/weather/domain/repositories/weather_repository.dart';
import 'package:management_cabinet_medical_mobile/features/weather/domain/usecases/get_weather_by_city.dart';
import 'package:management_cabinet_medical_mobile/features/weather/domain/usecases/get_weather_by_coordinates.dart';
import 'package:management_cabinet_medical_mobile/features/weather/presentation/providers/weather_provider.dart';

class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  @override
  Future<bool> isLocationServiceEnabled() async => false;
}

class _FakeWeatherRepository implements WeatherRepository {
  Either<Failure, WeatherEntity> cityResult = Right(WeatherEntity(
    cityName: 'Tunis',
    temperature: 24,
    description: 'Clear sky',
    icon: '01d',
  ));
  int cityCallCount = 0;

  @override
  Future<Either<Failure, WeatherEntity>> getWeatherByCity(
      String cityName) async {
    cityCallCount++;
    return cityResult;
  }

  @override
  Future<Either<Failure, WeatherEntity>> getWeatherByCoordinates(
          double lat, double lon) async =>
      const Left(ServerFailure('not expected'));
}

void main() {
  late GeolocatorPlatform originalGeolocator;
  late _FakeWeatherRepository repository;
  late WeatherProviderGlobal provider;

  setUp(() {
    originalGeolocator = GeolocatorPlatform.instance;
    GeolocatorPlatform.instance = _FakeGeolocatorPlatform();

    repository = _FakeWeatherRepository();
    provider = WeatherProviderGlobal(
      getWeatherByCity: GetWeatherByCity(repository),
      getWeatherByCoordinates: GetWeatherByCoordinates(repository),
    );
  });

  tearDown(() {
    GeolocatorPlatform.instance = originalGeolocator;
  });

  test('falls back to Tunis and caches a successful result', () async {
    await provider.loadWeather();
    await provider.loadWeather();

    expect(provider.weather?.cityName, 'Tunis');
    expect(provider.hasLoadedWeather, isTrue);
    expect(provider.isLoadingWeather, isFalse);
    expect(repository.cityCallCount, 1);
  });

  test('clears loading and exposes an error after a failed lookup', () async {
    repository.cityResult = const Left(ServerFailure('offline'));

    await provider.loadWeather();

    expect(provider.weather, isNull);
    expect(provider.weatherError, 'Weather unavailable');
    expect(provider.isLoadingWeather, isFalse);
    expect(provider.hasLoadedWeather, isFalse);
  });
}
