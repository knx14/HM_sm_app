import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_client_factory.dart';
import '../../../providers/user_provider.dart';
import '../../account/data/me_repository.dart';
import '../../account/presentation/name_screen.dart';
import '../../account/presentation/organization_screen.dart';
import '../../auth/data/amplify_auth_service.dart';
import '../../auth/domain/auth_repository.dart';
import '../../measure/presentation/measurement_session_screen.dart'
    show MeasurementStateProvider;
import '../../sync/domain/sync_settings_store.dart';
import '../domain/location_nudge_settings_store.dart';
import '../domain/sound_settings_store.dart';
import 'measurement_params_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SyncSettingsStore _syncSettingsStore = SyncSettingsStore();
  final SoundSettingsStore _soundSettingsStore = SoundSettingsStore();
  final LocationNudgeSettingsStore _locationNudgeSettingsStore =
      LocationNudgeSettingsStore();
  String _version = '-';
  SyncMode _syncMode = SyncMode.auto;
  bool _soundEnabled = SoundSettingsStore.defaultEnabled;
  double _locationNudgeStepMeters =
      LocationNudgeSettingsStore.defaultStepMeters;

  @override
  void initState() {
    super.initState();
    _loadInfo();
    _loadSyncMode();
    _loadSoundEnabled();
    _loadLocationNudgeStepMeters();
    _loadOrganization();
  }

  Future<void> _loadOrganization() async {
    final userProvider = context.read<UserProvider>();
    if (userProvider.organization != null) return;
    try {
      final profile = await MeRepository(buildApiClient()).fetch();
      userProvider.setOrganization(profile.organization);
    } catch (_) {
      // オフラインなどで取得できないときは「未取得」のまま表示する
    }
  }

  String _organizationLabel(String? organization) {
    final value = organization?.trim();
    return value == null || value.isEmpty ? '未取得' : value;
  }

  Future<void> _editName(String? current) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NameScreen(initialValue: current),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('氏名を変更しました')));
    }
  }

  Future<void> _editOrganization(String? current) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OrganizationScreen(initialValue: current),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('所属を変更しました')));
    }
  }

  Future<void> _loadSyncMode() async {
    final mode = await _syncSettingsStore.loadSyncMode();
    if (!mounted) return;
    setState(() => _syncMode = mode);
  }

  Future<void> _loadSoundEnabled() async {
    final enabled = await _soundSettingsStore.loadSoundEnabled();
    if (!mounted) return;
    setState(() => _soundEnabled = enabled);
  }

  Future<void> _loadLocationNudgeStepMeters() async {
    final meters = await _locationNudgeSettingsStore.loadStepMeters();
    if (!mounted) return;
    setState(() => _locationNudgeStepMeters = meters);
  }

  Future<void> _setSoundEnabled(bool enabled) async {
    if (enabled == _soundEnabled) return;
    setState(() => _soundEnabled = enabled);
    await _soundSettingsStore.saveSoundEnabled(enabled);
  }

  String _syncModeLabel(SyncMode mode) {
    switch (mode) {
      case SyncMode.auto:
        return '自動同期';
      case SyncMode.manual:
        return '手動同期';
    }
  }

  String _syncModeDescription(SyncMode mode) {
    switch (mode) {
      case SyncMode.auto:
        return '測定後すぐにクラウドへ送信し、推定結果を取得します';
      case SyncMode.manual:
        return '測定データは端末に保存し、同期画面から手動で送信します';
    }
  }

  Future<void> _selectSyncMode() async {
    final selected = await showDialog<SyncMode>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('同期方式'),
        children: [
          for (final mode in SyncMode.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, mode),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(
                  _syncMode == mode
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _syncMode == mode
                      ? Theme.of(dialogContext).colorScheme.primary
                      : null,
                ),
                title: Text(_syncModeLabel(mode)),
                subtitle: Text(_syncModeDescription(mode)),
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == _syncMode) return;
    await _syncSettingsStore.saveSyncMode(selected);
    if (!mounted) return;
    setState(() => _syncMode = selected);
  }

  Future<void> _selectLocationNudgeStepMeters() async {
    final selected = await showDialog<double>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('位置微調整のピッチ'),
        children: [
          for (final meters in LocationNudgeSettingsStore.allowedStepMeters)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, meters),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(
                  _locationNudgeStepMeters == meters
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _locationNudgeStepMeters == meters
                      ? Theme.of(dialogContext).colorScheme.primary
                      : null,
                ),
                title: Text(LocationNudgeSettingsStore.labelFor(meters)),
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == _locationNudgeStepMeters) return;
    await _locationNudgeSettingsStore.saveStepMeters(selected);
    if (!mounted) return;
    setState(() => _locationNudgeStepMeters = selected);
  }

  Future<void> _loadInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _version = packageInfo.version;
    });
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ログアウト'),
        content: const Text('ログアウトしてログイン画面に戻りますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ログアウト'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    try {
      await AuthRepository(AmplifyAuthService()).signOut();
      if (!context.mounted) return;
      context.read<UserProvider>().clearUserId();
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.splash,
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('ログアウトに失敗しました: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    final measurementState = context.watch<MeasurementStateProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final sensorSerialNo = measurementState.sensorSerialNo;
    final measurementDeviceLabel = measurementState.isConnected
        ? 'TypeD 測定センサー / ${sensorSerialNo?.isNotEmpty == true ? sensorSerialNo : 'シリアルNo.取得中'}'
        : '未接続';

    return Scaffold(
      appBar: AppBar(
        title: const Text('設定'),
        backgroundColor: const Color(0xFF6B5C44),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: [
          const _SectionHeader('アカウント'),
          ListTile(
            title: Text(user.displayName),
            subtitle: Text(user.userId ?? '未取得'),
            leading: const Icon(Icons.person_outline),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editName(user.storedDisplayName),
          ),
          ListTile(
            title: const Text('所属'),
            subtitle: Text(_organizationLabel(user.organization)),
            leading: const Icon(Icons.groups_outlined),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editOrganization(user.organization),
          ),
          ListTile(
            title: const Text('ログアウト'),
            leading: Icon(Icons.logout, color: colorScheme.error),
            textColor: colorScheme.error,
            iconColor: colorScheme.error,
            onTap: () => _confirmLogout(context),
          ),
          const Divider(height: 1),
          const _SectionHeader('通信'),
          ListTile(
            title: const Text('測定機器'),
            subtitle: Text(measurementDeviceLabel),
            leading: const Icon(Icons.usb_outlined),
          ),
          ListTile(
            title: const Text('同期方式'),
            subtitle: Text(
              '${_syncModeLabel(_syncMode)} / ${_syncModeDescription(_syncMode)}',
            ),
            leading: const Icon(Icons.cloud_sync_outlined),
            trailing: const Icon(Icons.chevron_right),
            onTap: _selectSyncMode,
          ),
          const Divider(height: 1),
          const _SectionHeader('システム'),
          SwitchListTile(
            value: _soundEnabled,
            onChanged: _setSoundEnabled,
            title: const Text('サウンド'),
            subtitle: Text(
              _soundEnabled ? '測定完了時に音を鳴らします' : '測定完了時に音を鳴らしません',
            ),
            secondary: Icon(
              _soundEnabled ? Icons.volume_up_outlined : Icons.volume_off_outlined,
            ),
          ),
          ListTile(
            title: const Text('位置微調整のピッチ'),
            subtitle: Text(
              '矢印1回で ${LocationNudgeSettingsStore.labelFor(_locationNudgeStepMeters)} 移動します',
            ),
            leading: const Icon(Icons.open_with),
            trailing: const Icon(Icons.chevron_right),
            onTap: _selectLocationNudgeStepMeters,
          ),
          ListTile(
            title: const Text('測定条件の設定'),
            subtitle: const Text('測定パラメータとセンサー番号を保存します'),
            leading: const Icon(Icons.tune),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MeasurementParamsScreen(),
                ),
              );
              if (context.mounted) {
                await _loadInfo();
              }
            },
          ),
          ListTile(
            title: const Text('バージョン'),
            subtitle: Text('v$_version'),
            leading: const Icon(Icons.info_outline),
          ),
          const ListTile(
            title: Text('利用規約'),
            subtitle: Text('準備中'),
            leading: Icon(Icons.description_outlined),
            trailing: Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Colors.grey,
        ),
      ),
    );
  }
}
