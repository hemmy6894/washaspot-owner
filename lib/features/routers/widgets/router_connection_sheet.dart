import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/primary_button.dart';

class RouterConnectionSheet extends StatefulWidget {
  const RouterConnectionSheet({super.key, required this.routerId});

  final String routerId;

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
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.text('routerConnectionSettings'),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: FutureBuilder<RouterConnection>(
                  future: _connectionFuture,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      final error = snapshot.error;
                      return Center(
                        child: TextButton(
                          onPressed: () => setState(_load),
                          child: Text(
                            strings.text(
                              error is OwnerRepositoryException
                                  ? error.messageKey
                                  : 'apiRequestFailed',
                            ),
                          ),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NoticeCard(
                            title: strings.text('privateConnection'),
                            message: strings.text(
                              'routerConnectionDescription',
                            ),
                            color: context.ownerColors.warning,
                            surface: context.ownerColors.warningSurface,
                            icon: Icons.lock_outline_rounded,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            strings.text('routerManualPrerequisite'),
                            style: theme.textTheme.bodySmall,
                          ),
                          if (snapshot.data?.serverPublicKey
                              case final key?) ...[
                            const SizedBox(height: 10),
                            SelectableText(
                              '${strings.text('routerServerKey')}: $key',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (snapshot.data?.endpointHost case final host?) ...[
                            const SizedBox(height: 6),
                            SelectableText(
                              '${strings.text('routerServerEndpoint')}: $host:${snapshot.data?.endpointPort ?? 51820}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          if (snapshot.data?.serverIp case final serverIp?) ...[
                            const SizedBox(height: 6),
                            SelectableText(
                              '${strings.text('routerServerIp')}: $serverIp/32',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            strings.text('serialNumber'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(controller: _serial),
                          const SizedBox(height: 15),
                          Text(
                            strings.text('routerPeerPublicKey'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _peerKey,
                            decoration: InputDecoration(
                              hintText: strings.text('routerPeerKeyHint'),
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            strings.text('routerManagementIp'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _ip,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: strings.text('routerManagementIpHint'),
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            strings.text('routerApiUsername'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(controller: _username),
                          const SizedBox(height: 15),
                          Text(
                            strings.text('routerApiPassword'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _password,
                            obscureText: true,
                            decoration: InputDecoration(
                              hintText: strings.text('routerPasswordNotShown'),
                            ),
                          ),
                          if (_errorKey case final error?) ...[
                            const SizedBox(height: 12),
                            Text(
                              strings.text(error),
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
              PrimaryButton(
                label: strings.text('saveRouterConnection'),
                enabled: !_saving,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
