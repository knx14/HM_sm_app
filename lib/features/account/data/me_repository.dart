import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../auth/data/amplify_auth_service.dart';
import '../domain/account_profile.dart';
import '../domain/organization_name.dart';

/// 氏名の保存でサーバーが入力エラー、または Cognito の更新失敗を返したとき。
class NameValidationException implements Exception {
  const NameValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 所属の保存でサーバーが入力エラーを返したとき。
class OrganizationValidationException implements Exception {
  const OrganizationValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MeRepository {
  MeRepository(this.apiClient, {Dio? dio, this.updateCognitoName}) : _dio = dio;

  final ApiClient apiClient;
  final Dio? _dio;

  /// テストから Cognito 更新を差し替える。未指定のときはログイン中のセッションで更新する。
  final Future<void> Function(String name)? updateCognitoName;

  Dio get _client => _dio ?? apiClient.dio;

  Future<AccountProfile> fetch() async {
    final response = await _client.get('/api/v1/me');
    return AccountProfile.fromJson(_asMap(response.data));
  }

  Future<AccountProfile> updateName(String name) async {
    final trimmed = name.trim();
    try {
      await (updateCognitoName ?? apiClient.authService.updateDisplayName)(trimmed);
    } on DisplayNameUpdateException {
      throw const NameValidationException('保存できませんでした。しばらくしてから再度お試しください。');
    }

    try {
      final response = await _client.put(
        '/api/v1/me',
        data: {'name': trimmed},
      );
      return AccountProfile.fromJson(_asMap(response.data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
        throw NameValidationException(
          _fieldMessage(e.response?.data, 'name') ?? '氏名を入力してください',
        );
      }
      rethrow;
    }
  }

  Future<AccountProfile> updateOrganization(String organization) async {
    try {
      final response = await _client.put(
        '/api/v1/me',
        data: {'organization': OrganizationName.trim(organization)},
      );
      return AccountProfile.fromJson(_asMap(response.data));
    } on DioException catch (e) {
      if (e.response?.statusCode == 422) {
        throw OrganizationValidationException(
          _organizationMessage(e.response?.data) ?? '所属を入力してください',
        );
      }
      rethrow;
    }
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const FormatException('Invalid /me response');
  }

  String? _organizationMessage(dynamic data) {
    if (data is! Map) return null;
    final errors = data['errors'];
    if (errors is Map) {
      final messages = errors['organization'];
      if (messages is List && messages.isNotEmpty && messages.first is String) {
        return messages.first as String;
      }
    }
    return null;
  }

  String? _fieldMessage(dynamic data, String field) {
    if (data is! Map) return null;
    final errors = data['errors'];
    if (errors is Map) {
      final messages = errors[field];
      if (messages is List && messages.isNotEmpty && messages.first is String) {
        return messages.first as String;
      }
    }
    return null;
  }
}
