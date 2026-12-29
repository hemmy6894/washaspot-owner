import '../../sites/location_layout.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';

class RouterConnectionSheet extends StatefulWidget {
  const RouterConnectionSheet({
    super.key,
    required this.routerId,
    this.caption,
  });

  final String routerId;
  final String? caption;

  @override
  State<RouterConnectionSheet> createState() => _RouterConnectionSheetState();
}

class _RouterConnectionSheetState extends State<RouterConnectionSheet> {
  final _ip = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _serial = TextEditingController();
  final _peerKey = TextEditingController();
  bool _peerRequired = true;
  late Future<RouterConnection> _connectionFuture;
  String? _errorKey;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _connectionFuture = context
        .read<RouterSetupRepository>()
        .fetchRouterConnection(widget.routerId)
        .then((connection) {
          if (mounted) {
            _ip.text = connection.managementIp ?? '';
            _username.text = connection.username ?? '';
            _serial.text = connection.serialNumber ?? '';
            _peerKey.text = connection.wireguardPublicKey ?? '';
            _peerRequired = !connection.configured;
          }
          return connection;
        });
  }

  @override
  void dispose() {
    _ip.dispose();
    _username.dispose();
    _password.dispose();
    _serial.dispose();
    _peerKey.dispose();
    super.dispose();
  }

  void _showError(String messageKey) {
    if (!mounted) return;
    setState(() => _errorKey = messageKey);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(AppStrings.read(context).text(messageKey))),
    );
  }

  Future<void> _save() async {
    if (_ip.text.trim().isEmpty ||
        _username.text.trim().isEmpty ||
        _password.text.isEmpty ||
        _serial.text.trim().isEmpty ||
        (_peerRequired && _peerKey.text.trim().isEmpty)) {
      _showError('routerConnectionFieldsRequired');
      return;
    }
    setState(() {
      _saving = true;
      _errorKey = null;
    });
    try {
      await context.read<RouterSetupRepository>().configureRouterConnection(
        routerId: widget.routerId,
        managementIp: _ip.text.trim(),
        username: _username.text.trim(),
        password: _password.text,
        serialNumber: _serial.text.trim(),
        wireguardPublicKey: _peerKey.text.trim().isEmpty
            ? null
            : _peerKey.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on OwnerRepositoryException catch (error) {
      _showError(error.messageKey);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context), t = AppStrings.of(context).text;
    return FutureBuilder<RouterConnection>(
      future: _connectionFuture,
      builder: (context, snapshot) {
        final info = snapshot.data;
        return PopScope(
          canPop: !_saving,
          child: u.page(
            u.l('Manual connection', 'Unganisha mwenyewe'),
            [
              if (widget.caption != null) ...[
                u.contextRow(widget.caption!),
                u.gap(16),
              ],
              if (snapshot.connectionState != ConnectionState.done)
                const Center(child: CircularProgressIndicator())
              else if (info == null)
                u.error(snapshot.error, retryAction: () => setState(_load))
              else ...[
                u.box(
                  Material(
                    type: MaterialType.transparency,
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      leading: u.disc(Icons.lock_outline_rounded),
                      title: u.txt(
                        u.l('Server details', 'Taarifa za seva'),
                        16,
                        u.ink,
                        bold,
                      ),
                      subtitle: u.txt('WireGuard', 13, u.muted),
                      children: [
                        u.txt(t('routerManualPrerequisite'), 14, u.muted),
                        for (final entry in {
                          'routerServerKey': info.serverPublicKey,
                          'routerServerEndpoint': info.endpointHost == null
                              ? null
                              : '${info.endpointHost}:${info.endpointPort ?? 51820}',
                          'routerServerIp': info.serverIp == null
                              ? null
                              : '${info.serverIp}/32',
                        }.entries)
                          if (entry.value != null) ...[
                            u.gap(8),
                            SelectableText('${t(entry.key)}: ${entry.value}'),
                          ],
                        u.gap(12),
                      ],
                    ),
                  ),
                  x: 14,
                  y: 0,
                ),
                u.gap(18),
                u.col([
                  u.field(
                    u.l('Serial number', 'Namba ya kifaa'),
                    _serial,
                    enabled: !_saving,
                  ),
                  u.field(
                    u.l('Router public key', 'Ufunguo wa umma'),
                    _peerKey,
                    enabled: !_saving,
                  ),
                  u.field(
                    u.l('Private address', 'Anwani binafsi'),
                    _ip,
                    enabled: !_saving,
                  ),
                  u.field(
                    u.l('API username', 'Mtumiaji wa API'),
                    _username,
                    enabled: !_saving,
                  ),
                  u.field(
                    u.l('API password', 'Nenosiri la API'),
                    _password,
                    enabled: !_saving,
                    obscure: true,
                  ),
                ]),
                if (_errorKey != null) u.txt(t(_errorKey!), 15, u.v.danger),
              ],
            ],
            actions: [
              if (info != null)
                u.primary(
                  u.l('Save connection', 'Hifadhi muunganisho'),
                  onPressed: _save,
                  loading: _saving,
                ),
            ],
          ),
        );
      },
    );
  }
}
