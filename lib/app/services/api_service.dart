import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart' hide Response;
import '../config/environment.dart';
import '../helpers/helper_check_internet.dart';
import '../custome_widgets/no_internet_connection.dart';
import '../helpers/secure_store.dart';
import '../helpers/shared_preferences.dart';
import 'session_service.dart';

class ApiService {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: Environment.baseUrl, // http://10.0.2.2:3000/api/
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
    ),
  );

  static bool _interceptorsAdded = false;
  static bool _noInternetDialogOpen = false;

  // --------------------------
  // ADD INTERCEPTORS
  // --------------------------
  static void _addInterceptors() {
    if (_interceptorsAdded) return;

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // 🔥 Add Auth Token if needed
          if (options.extra["auth"] == true) {
            final token = await FlutterSecureStore().getSingleValue(
              SharedPrefsHelper.accessToken,
            );

            // Debug: print token presence (do NOT log tokens in production)
            debugPrint(
              "🔐 Auth requested. token present: ${token != null && token.isNotEmpty}",
            );

            // Only add header when token is non-null and non-empty
            if (token != null && token.isNotEmpty) {
              options.headers["Authorization"] = "Bearer $token";
            } else {
              // Helpful debug info when token missing — server will likely return 401
              debugPrint(
                "⚠️ Authorization header not set because token is empty or null",
              );
            }

            // Try to decode JWT payload to show claims (debugging only)
            try {
              if (token != null && token.split('.').length == 3) {
                final parts = token.split('.');
                final payload = parts[1];
                final normalized = base64Url.normalize(payload);
                final decoded = utf8.decode(base64Url.decode(normalized));
                debugPrint("🔍 Token payload claims: $decoded");
              }
            } catch (e) {
              debugPrint('Error decoding token payload: $e');
            }

            // Debug: print final headers for this request
            debugPrint(
              "➡️ Request ${options.method} ${options.path} headers: ${options.headers}",
            );
          }

          return handler.next(options);
        },
        onResponse: (response, handler) {
          return handler.next(response);
        },
        onError: (DioException error, handler) {
          // A 401 on a request that DID send the token means the session is
          // over (JWT expired, or the account was deleted). Clear it and send
          // the customer to the login screen once, instead of leaving them on a
          // screen where every call fails. Requests sent without a token (e.g.
          // the startup FCM sync before login) must NOT count as an expired
          // session.
          final sentAuthHeader = error.requestOptions.extra["auth"] == true &&
              (error.requestOptions.headers["Authorization"]?.toString() ?? '')
                  .isNotEmpty;
          if (error.response?.statusCode == 401 && sentAuthHeader) {
            unawaited(SessionService.handleExpiredSession());
          }

          // Request never reached the server (flight mode, data turned off,
          // Wi-Fi without internet, timeout): show the No-Internet dialog once.
          // This also covers the case where the interface says "connected" but
          // there is no real internet, where a pre-flight check alone is not
          // enough.
          final bool isNetworkFailure = error.response == null &&
              (error.type == DioExceptionType.unknown ||
                  error.type == DioExceptionType.connectionError ||
                  error.type == DioExceptionType.connectionTimeout ||
                  error.type == DioExceptionType.sendTimeout ||
                  error.type == DioExceptionType.receiveTimeout);
          if (isNetworkFailure) {
            debugPrint(
                "❌ No Response From Server → ${error.type} ${error.message}");
            _showNoInternetPopup();
            return handler.reject(error);
          }

          // Log detailed response info for debugging 4xx/5xx
          try {
            final req = error.requestOptions;
            debugPrint("❗️ DioError for ${req.method} ${req.path}");
            debugPrint("➡️ Request uri: ${req.uri}");
            debugPrint("➡️ Request headers: ${req.headers}");
            if (req.data != null) debugPrint("➡️ Request body: ${req.data}");

            if (error.response != null) {
              debugPrint("⬅️ Response status: ${error.response?.statusCode}");
              debugPrint("⬅️ Response data: ${error.response?.data}");
            } else {
              debugPrint("⬅️ No response received (response is null)");
            }
          } catch (e) {
            debugPrint("Error while logging DioException details: $e");
          }

          return handler.next(error);
        },
      ),
    );

    _interceptorsAdded = true;
  }

  // --------------------------
  // POST REQUEST
  // --------------------------
  static Future<Response> post(
    String endpoint,
    Map<String, dynamic> data, {
    bool requireAuthToken = false,
  }) async {
    if (await isInternet()) {
      _addInterceptors();

      return await _dio.post(
        endpoint,
        data: data,
        // Send correct JSON
        options: Options(extra: {"auth": requireAuthToken}),
      );
    } else {
      _showNoInternetPopup();
      throw Exception("No Internet");
    }
  }

  // --------------------------
  // GET REQUEST
  // --------------------------
  static Future<Response> get(
    String endpoint, {
    Map<String, dynamic>? params,
    bool requireAuthToken = false,
  }) async {
    if (await isInternet()) {
      _addInterceptors();

      return await _dio.get(
        endpoint,
        queryParameters: params,
        options: Options(extra: {"auth": requireAuthToken}),
      );
    } else {
      _showNoInternetPopup();
      throw Exception("No Internet");
    }
  }

  static Future<Response> put(
    String endpoint,
    Map<String, dynamic> data, {
    bool requireAuthToken = false,
  }) async {
    if (await isInternet()) {
      _addInterceptors();

      return await _dio.put(
        endpoint,
        data: data,
        options: Options(extra: {"auth": requireAuthToken}),
      );
    } else {
      _showNoInternetPopup();
      throw Exception("No Internet");
    }
  }

  static Future<Response> delete(
    String endpoint, {
    Map<String, dynamic>? data,
    bool requireAuthToken = false,
  }) async {
    if (await isInternet()) {
      _addInterceptors();

      return await _dio.delete(
        endpoint,
        data: data,
        options: Options(extra: {"auth": requireAuthToken}),
      );
    } else {
      _showNoInternetPopup();
      throw Exception("No Internet");
    }
  }

  // --------------------------
  // SHARED POPUP
  // --------------------------
  static void _showNoInternetPopup() {
    if (_noInternetDialogOpen || (Get.isDialogOpen ?? false)) return;
    if (Get.key.currentState == null) return;

    _noInternetDialogOpen = true;
    try {
      Get.dialog(
        const NoInternetConnection(),
        barrierColor: const Color(0x90000000),
        barrierDismissible: false,
      ).whenComplete(() {
        _noInternetDialogOpen = false;
      });
    } catch (_) {
      _noInternetDialogOpen = false;
    }
  }
}
