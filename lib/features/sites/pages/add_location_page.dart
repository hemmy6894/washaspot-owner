import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_controller.dart';
import '../../../app/washaspot_theme.dart';
import '../../../core/data/owner_repositories.dart';
import '../../../shared/widgets/owner_app_bar.dart';
import '../../../shared/widgets/owner_bottom_navigation.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_text_button.dart';

class AddLocationPage extends StatefulWidget {
  const AddLocationPage({super.key});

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
    _submittedDetails ??= details;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await context.read<SiteRepository>().createSite(
        name: name,
        timeZone: _timezone,
        guestWifiName: guestWifiName,
        idempotencyKey: _idempotencyKey,
      );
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
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: OwnerAppBar(
          title: strings.text('addLocation'),
          showDivider: true,
          leading: _isSaving ? const SizedBox.shrink() : null,
        ),
        bottomNavigationBar: OwnerBottomNavigation(
          selectedIndex: 1,
          hasAccess: context.watch<AppController>().hasSubscriptionAccess,
          onDestinationSelected: (index) {
            if (_isSaving) return;
            final app = context.read<AppController>();
            Navigator.of(context).pop();
            app.requestTab(index);
          },
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 24,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.text('setUpSiteDescription'),
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            strings.text('locationName'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _nameController,
                            enabled: !_isSaving,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              hintText: strings.text('newVenue'),
                            ),
                          ),
                          const SizedBox(height: 17),
                          Text(
                            strings.text('timeZone'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          DropdownButtonFormField<String>(
                            initialValue: _timezone,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(
                                value: 'Africa/Dar_es_Salaam',
                                child: Text('Africa/Dar_es_Salaam'),
                              ),
                              DropdownMenuItem(
                                value: 'Africa/Nairobi',
                                child: Text('Africa/Nairobi'),
                              ),
                              DropdownMenuItem(
                                value: 'Africa/Kampala',
                                child: Text('Africa/Kampala'),
                              ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() => _timezone = value);
                                    }
                                  },
                          ),
                          const SizedBox(height: 17),
                          Text(
                            strings.text('guestWifiName'),
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 7),
                          TextField(
                            controller: _guestWifiController,
                            enabled: !_isSaving,
                            maxLength: 32,
                            decoration: InputDecoration(
                              hintText: strings.text('venueWifi'),
                              counterText: '',
                            ),
                          ),
                          const Spacer(),
                          if (_errorMessage case final error?) ...[
                            Text(
                              error,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                            const SizedBox(height: 8),
                          ],
                          const Divider(),
                          const SizedBox(height: 8),
                          PrimaryButton(
                            label: strings.text(
                              _createdWithoutWifiName || _requiresReview
                                  ? 'openLocations'
                                  : 'saveLocation',
                            ),
                            cornerRadius: 12,
                            onPressed:
                                _createdWithoutWifiName || _requiresReview
                                ? _openLocations
                                : _save,
                            isLoading: _isSaving,
                            enabled: !_isSaving,
                          ),
                          Center(
                            child: SecondaryTextButton(
                              foregroundColor: context.ownerColors.accent,
                              label: strings.text(
                                _submittedDetails == null
                                    ? 'cancel'
                                    : 'openLocations',
                              ),
                              onPressed: _isSaving
                                  ? null
                                  : _submittedDetails == null
                                  ? () => Navigator.of(context).pop()
                                  : _openLocations,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
