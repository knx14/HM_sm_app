import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_client_factory.dart';
import '../../../providers/user_provider.dart';
import '../../auth/data/amplify_auth_service.dart';
import '../../auth/domain/auth_repository.dart';
import '../data/me_repository.dart';
import '../domain/organization_name.dart';

/// 所属の入力・変更画面。
///
/// [isRequired] が true のときは所属が未入力のユーザー向けで、保存するまでホーム画面へ進めない。
class OrganizationScreen extends StatefulWidget {
  const OrganizationScreen({
    super.key,
    this.isRequired = false,
    this.initialValue,
    this.repository,
  });

  final bool isRequired;
  final String? initialValue;
  final MeRepository? repository;

  @override
  State<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends State<OrganizationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  late final MeRepository _repository;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
    _repository = widget.repository ?? MeRepository(buildApiClient());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final profile = await _repository.updateOrganization(_controller.text);
      if (!mounted) return;
      context.read<UserProvider>().setOrganization(profile.organization);

      if (widget.isRequired) {
        Navigator.pushNamedAndRemoveUntil(context, AppRoutes.main, (route) => false);
      } else {
        Navigator.pop(context, true);
      }
    } on OrganizationValidationException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = '保存できませんでした。通信状態を確認して、もう一度お試しください。');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await AuthRepository(AmplifyAuthService()).signOut();
    if (!mounted) return;
    context.read<UserProvider>().clearUserId();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.splash, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.isRequired,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F8E9),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF1F8E9),
          elevation: 0,
          automaticallyImplyLeading: !widget.isRequired,
          title: Text(widget.isRequired ? '所属の入力' : '所属の変更'),
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isRequired
                          ? '所属（農業協同組合・支所・会社名など）を入力してください。入力が済むとアプリを使えるようになります。'
                          : '所属（農業協同組合・支所・会社名など）を入力してください。',
                      style: const TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('organizationField'),
                      controller: _controller,
                      autofocus: widget.isRequired,
                      maxLength: OrganizationName.maxLength,
                      decoration: const InputDecoration(labelText: '所属'),
                      validator: OrganizationName.validate,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _saving ? null : _save(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 24),
                    Center(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF66BB6A),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(160, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(widget.isRequired ? '保存して進む' : '保存'),
                      ),
                    ),
                    if (widget.isRequired)
                      Center(
                        child: TextButton(
                          onPressed: _saving ? null : _signOut,
                          child: const Text('ログアウト'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
