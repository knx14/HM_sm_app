/// 所属名の入力ルール。全角・半角の統一はサーバー側（Laravel / 登録 Lambda）で行う。
class OrganizationName {
  OrganizationName._();

  static const int maxLength = 100;

  static final RegExp _edgeSpaces = RegExp(r'^[\s\u3000]+|[\s\u3000]+$');

  /// 前後の空白（全角スペースを含む）を除く。
  static String trim(String value) => value.replaceAll(_edgeSpaces, '');

  /// 入力エラーがあればメッセージを返す。
  static String? validate(String? value) {
    final trimmed = trim(value ?? '');
    if (trimmed.isEmpty) return '所属を入力してください';
    if (trimmed.runes.length > maxLength) {
      return '所属は$maxLength文字以内で入力してください';
    }
    return null;
  }
}
