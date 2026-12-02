import 'package:crytpo_research/core/constants/app_constants.dart';
import 'package:dio/dio.dart';

final dio = Dio(
  BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ),
);

/// Separate Dio client for the Django backend with a 15 s timeout for Render cold starts.
final backendDio = Dio(
  BaseOptions(
    baseUrl: ApiConstants.backendUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ),
);
