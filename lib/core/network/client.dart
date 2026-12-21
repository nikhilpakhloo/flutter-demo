import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Wraps a configured [Dio] instance.
///
/// Use [DioClient.instance] for the app-wide shared client, or create a
/// new [DioClient] (or pass a custom [Dio]) in tests.
class DioClient {
  DioClient({Dio? dio, String? baseUrl})
      : dio = dio ?? Dio(_options(baseUrl)) {
    if (kDebugMode) {
      this.dio.interceptors.add(
            LogInterceptor(requestBody: true, responseBody: false),
          );
    }
    // Add an auth interceptor here once tokens exist, e.g.:
    // this.dio.interceptors.add(AuthInterceptor(tokenStorage));
  }

  /// Shared client used by the app. Created lazily on first access.
  static final DioClient instance = DioClient();

  final Dio dio;

  static BaseOptions _options(String? baseUrl) => BaseOptions(
        baseUrl: baseUrl ??
            const String.fromEnvironment(
              'BASE_URL',
              defaultValue: 'https://fakestoreapi.com',
            ),
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
        headers: {'Accept': 'application/json'},
      );
}
