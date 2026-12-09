import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_client_factory.dart';
import '../../../providers/user_provider.dart';
import '../data/me_repository.dart';
import '../domain/account_profile.dart';
import 'organization_screen.dart';

/// ログイン後の画面へ進む。所属が未入力なら、ホーム画面の前に所属入力画面を出す。
///
/// `/api/v1/me` を取得できない（オフラインなど）ときは、測定を止めないためホーム画面へ進み、次回の起動で確認する。
Future<void> openHomeAfterSignIn(
  BuildContext context, {
  MeRepository? repository,
}) async {
  final userProvider = context.read<UserProvider>();
  final navigator = Navigator.of(context);

  AccountProfile? profile;
  try {
    profile = await (repository ?? MeRepository(buildApiClient())).fetch();
  } catch (e) {
    debugPrint('Failed to fetch /api/v1/me: $e');
  }

  if (profile != null) {
    userProvider.setOrganization(profile.organization);
  }

  if (profile != null && !profile.hasOrganization) {
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => OrganizationScreen(isRequired: true, repository: repository),
      ),
      (route) => false,
    );
    return;
  }

  navigator.pushNamedAndRemoveUntil(AppRoutes.main, (route) => false);
}
