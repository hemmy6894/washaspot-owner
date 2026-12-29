import '../location_layout.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_controller.dart';
import '../../../core/data/owner_repositories.dart';

class AddLocationPage extends StatefulWidget {
  const AddLocationPage({super.key, this.site});
  final OwnerSite? site;

  @override
  State<AddLocationPage> createState() => _AddLocationPageState();
}

class _AddLocationPageState extends State<AddLocationPage> {
  final _nameController = TextEditingController();
  final _guestWifiController = TextEditingController();
  String _timezone = 'Africa/Dar_es_Salaam';
  bool _isSaving = false;
  String? _errorMessage;
  bool _createdWithoutWifiName = false;
  bool _requiresReview = false;
  ({String name, String timeZone, String guestWifiName})? _submittedDetails;
  String _idempotencyKey = _newKey();

  @override
  void initState() {
    super.initState();
    final site = widget.site;
    if (site != null) {
      _nameController.text = site.name;
      _guestWifiController.text = site.guestWifiName ?? '';
      if (site.timeZone.isNotEmpty) _timezone = site.timeZone;
    }
  }

  static String _newKey() =>
      'owner-site-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(0x7fffffff)}';

  @override
  void dispose() {
    _nameController.dispose();
    _guestWifiController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(
        () => _errorMessage = AppStrings.read(context).text('siteNameRequired'),
      );
      return;
    }
    final guestWifiName = _guestWifiController.text.trim();
    if (guestWifiName.isEmpty || guestWifiName.length > 32) {
      setState(
        () => _errorMessage = AppStrings.read(context).text(
          guestWifiName.isEmpty
              ? 'siteGuestWifiRequired'
              : 'siteGuestWifiTooLong',
        ),
      );
      return;
    }
    final details = (
      name: name,
      timeZone: _timezone,
      guestWifiName: guestWifiName,
    );
    if (_submittedDetails != null && _submittedDetails != details) {
      setState(() {
        _requiresReview = true;
        _errorMessage = AppStrings.read(context).text('siteRetryReview');
      });
      return;
    }
    if (widget.site == null) _submittedDetails ??= details;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      if (widget.site != null) {
        await context.read<SiteRepository>().updateSite(
          siteId: widget.site!.siteId,
          name: name,
          timeZone: _timezone,
          guestWifiName: guestWifiName,
        );
      } else {
        await context.read<SiteRepository>().createSite(
          name: name,
          timeZone: _timezone,
          guestWifiName: guestWifiName,
          idempotencyKey: _idempotencyKey,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on OwnerRepositoryException catch (error) {
      if (mounted) {
        final isConflict = error.apiCode == 'IDEMPOTENCY_CONFLICT';
        final message = AppStrings.read(context)
            .text(isConflict ? 'siteRetryReview' : error.messageKey);
        setState(() {
          _createdWithoutWifiName = error.messageKey == 'siteGuestWifiNotSaved';
          _requiresReview = isConflict;
          if (error.apiCode == 'VALIDATION_FAILED') {
            _submittedDetails = null;
            _idempotencyKey = _newKey();
          }
          _errorMessage = message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = AppStrings.read(context).text('apiRequestFailed');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _openLocations() {
    final app = context.read<AppController>();
    Navigator.of(context).pop(_createdWithoutWifiName);
    if (!_createdWithoutWifiName && _submittedDetails != null) {
      app.requestTab(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = LocationLayout(context), t = AppStrings.of(context).text;
    final review = _createdWithoutWifiName || _requiresReview;
    return PopScope(
      canPop: !_isSaving,
      child: u.page(
        widget.site == null
            ? u.l('Add location', 'Ongeza eneo')
            : u.l('Edit location', 'Hariri eneo'),
        [
          u.field(
            t('locationName'),
            _nameController,
            enabled: !_isSaving,
            icon: Icons.place_outlined,
            hint: t('newVenue'),
          ),
          u.dropdown(
            t('timeZone'),
            _timezone,
            {
              for (final zone in {
                'Africa/Dar_es_Salaam',
                'Africa/Nairobi',
                'Africa/Kampala',
                _timezone,
              })
                zone: zone,
            },
            _isSaving
                ? null
                : (value) {
                    if (value != null) setState(() => _timezone = value);
                  },
            icon: Icons.schedule,
          ),
          u.field(
            t('guestWifiName'),
            _guestWifiController,
            icon: Icons.wifi,
            enabled: !_isSaving,
            limit: 32,
            hint: t('venueWifi'),
          ),
          u.note(
            Icons.info_outline_rounded,
            u.l(
              'Use the name guests see on their phones.',
              'Tumia jina linaloonekana kwenye simu za wageni.',
            ),
          ),
          if (_errorMessage != null) ...[
            u.gap(13),
            u.txt(_errorMessage!, 15, u.v.danger),
          ],
        ],
        actions: [
          u.primary(
            t(review ? 'openLocations' : 'saveLocation'),
            arrow: true,
            onPressed: review ? _openLocations : _save,
            loading: _isSaving,
          ),
          if (!review && _submittedDetails != null && !_isSaving)
            u.secondary(t('openLocations'), onPressed: _openLocations),
        ],
      ),
    );
  }
}
