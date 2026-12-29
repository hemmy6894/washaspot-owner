import '../location_layout.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../core/data/owner_repositories.dart';
import 'access_point_detail_page.dart';

class AccessPointSetupPage extends StatefulWidget {
  const AccessPointSetupPage({super.key, required this.siteName, this.siteId});

  final String siteName;
  final String? siteId;

  @override
  State<AccessPointSetupPage> createState() => _AccessPointSetupPageState();
}

class _AccessPointSetupPageState extends State<AccessPointSetupPage> {
  final _label = TextEditingController();
  String? _deviceType;
  late String _idempotencyKey = _newKey();
  bool _saving = false;
  String? _errorKey;
  OwnerAccessPoint? _saved;
  ({String name, String deviceType})? _submittedDetails;
  bool _requiresReview = false;

  String _newKey() =>
      'ap-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${Random.secure().nextInt(0x7fffffff).toRadixString(36)}';

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _saved != null) return;
    final siteId = widget.siteId;
    if (siteId == null || siteId.isEmpty) {
      setState(() => _errorKey = 'siteDetailsNeedId');
      return;
    }
    final name = _label.text.trim();
    final deviceType = _deviceType;
    if (name.isEmpty || deviceType == null) {
      setState(() => _errorKey = 'apSetupRequired');
      return;
    }
    final details = (name: name, deviceType: deviceType);
    if (_submittedDetails != null && _submittedDetails != details) {
      setState(() {
        _requiresReview = true;
        _errorKey = 'apRetryReview';
      });
      return;
    }
    _submittedDetails ??= details;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _errorKey = null;
    });
    try {
      final result = await context.read<SiteRepository>().registerAccessPoint(
        siteId: siteId,
        name: name,
        deviceType: deviceType,
        idempotencyKey: _idempotencyKey,
      );
      if (!mounted) return;
      setState(() => _saved = result);
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          _requiresReview = error.apiCode == 'IDEMPOTENCY_CONFLICT';
          _errorKey = _requiresReview ? 'apRetryReview' : error.messageKey;
          if (error.apiCode == 'VALIDATION_FAILED') {
            _submittedDetails = null;
            _idempotencyKey = _newKey();
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'apiRequestFailed');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openDetail(OwnerAccessPoint accessPoint) async {
    final backToSite = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AccessPointDetailPage(
          siteName: widget.siteName,
          siteId: widget.siteId,
          accessPoint: accessPoint,
        ),
      ),
    );
    if (mounted && backToSite == true) Navigator.of(context).pop(true);
  }

  void _backToLocation() => Navigator.of(context).pop(true);

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context),
        t = AppStrings.of(context).text,
        saved = _saved;
    return PopScope(
      canPop: !_saving,
      child: u.page(
        u.l('Add access point', 'Ongeza kifaa cha Wi-Fi'),
        [
          if (saved == null) ...[
            u.txt(widget.siteName, 15, u.muted, bold),
            u.gap(19),
            u.field(
              u.l('Device name', 'Jina la kifaa'),
              _label,
              icon: Icons.wifi_rounded,
              enabled: !_saving,
              limit: 120,
            ),
            u.dropdown(u.l('Device type', 'Aina ya kifaa'), _deviceType, {
              'MIKROTIK_ROUTEROS': t('mikrotikApDevice'),
              'OTHER': u.l('Other', 'Nyingine'),
            }, _saving ? null : (v) => setState(() => _deviceType = v)),
            u.note(
              Icons.info_outline,
              u.l(
                'Only supported devices report uptime.',
                'Baadhi ya vifaa haviripoti muda wa huduma.',
              ),
            ),
          ] else ...[
            u.banner(
              Icons.done_rounded,
              u.l('Access point saved', 'Kifaa kimehifadhiwa'),
              '${widget.siteName}  ·  ${saved.name}',
            ),
            u.gap(18),
            u.tap(
              u.info(
                Icons.schedule_rounded,
                u.l('Monitoring unavailable', 'Ufuatiliaji haupatikani'),
                u.l(
                  'This device has no uptime reports.',
                  'Hakuna taarifa za muda wa huduma.',
                ),
                link: true,
              ),
              () => _openDetail(saved),
            ),
          ],
          if (_errorKey != null) ...[
            u.gap(12),
            u.txt(t(_errorKey!), 15, u.v.danger),
          ],
        ],
        actions: [
          if (saved != null || _requiresReview)
            u.primary(
              u.l('Back to ${widget.siteName}', 'Rudi ${widget.siteName}'),
              onPressed: _backToLocation,
            )
          else
            u.primary(
              u.l('Save access point', 'Hifadhi kifaa'),
              loading: _saving,
              onPressed: _save,
            ),
        ],
      ),
    );
  }
}
