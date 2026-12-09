/// `GET /api/v1/me` のログインユーザー情報。
class AccountProfile {
  const AccountProfile({this.name, this.email, this.organization});

  final String? name;
  final String? email;
  final String? organization;

  bool get hasOrganization => organization?.trim().isNotEmpty ?? false;

  factory AccountProfile.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) => value is String ? value : null;

    return AccountProfile(
      name: text(json['name']),
      email: text(json['email']),
      organization: text(json['organization']),
    );
  }
}
