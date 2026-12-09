import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../app/app_navigator.dart';
import '../../app/routes.dart';
import '../../features/auth/data/amplify_auth_service.dart';

class ApiClient {
  final Dio dio;
  final AmplifyAuthService authService;
  final String baseUrl;
  static bool _returningToSignIn = false;

  ApiClient({
    required this.baseUrl,
    required this.authService,
  }) : dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          followRedirects: false, // 302リダイレクトを自動追従しない
          validateStatus: (status) {
            // 302をエラーとして扱う
            return status! < 300;
          },
        )) {
    // リクエストインターセプター: Bearerトークンを自動付与
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await authService.accessToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        options.headers['Content-Type'] = 'application/json';
        options.headers['Accept'] = 'application/json';
        _debugLog('API request: ${options.method} ${options.uri}');
        handler.next(options);
      },
      onResponse: (response, handler) {
        _debugLog('API response: ${response.statusCode} ${response.requestOptions.uri}');
        handler.next(response);
      },
      onError: (error, handler) async {
        _debugLog(
          'API error: ${error.requestOptions.method} ${error.requestOptions.uri} '
          'status=${error.response?.statusCode} type=${error.type}',
        );
        handler.next(error);
        if (error.response?.statusCode == 401) {
          await _returnToSignIn();
        }
      },
    ));
  }

  Future<void> _returnToSignIn() async {
    if (_returningToSignIn) return;
    _returningToSignIn = true;
    try {
      await authService.signOut();
    } catch (_) {
      // すでにセッションが無い場合もログイン画面へ戻す。
    }
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.signIn,
      (route) => false,
    );
    _returningToSignIn = false;
  }

  void _debugLog(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }
}

