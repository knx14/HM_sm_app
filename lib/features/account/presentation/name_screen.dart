import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client_factory.dart';
import '../../../providers/user_provider.dart';
import '../data/me_repository.dart';

/// 本人の氏名を変更する画面。Cognito の name を更新してから、氏名だけを保存する。
class NameScreen extends StatefulWidget {
  const NameScreen({super.key, this.initialValue, this.repository});

  final String? initialValue;
  final MeRepository? repository;

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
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

  String? _validate(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return '氏名を入力してください';
    if (name.length > 255) return '氏名は255文字以内で入力してください';
    return null;
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final profile = await _repository.updateName(_controller.text);
      if (!mounted) return;
      final saved = profile.name?.trim();
      context.read<UserProvider>().setDisplayName(
        saved == null || saved.isEmpty ? _controller.text.trim() : saved,
      );
      Navigator.pop(context, true);
    } on NameValidationException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = '保存できませんでした。通信状態を確認して、もう一度お試しください。');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF1F8E9),
        elevation: 0,
        title: const Text('氏名の変更'),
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
                  const Text('氏名を入力してください。', style: TextStyle(fontSize: 15)),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('nameField'),
                    controller: _controller,
                    autofocus: true,
                    maxLength: 255,
                    decoration: const InputDecoration(labelText: '氏名'),
                    validator: _validate,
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
                          : const Text('保存'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
