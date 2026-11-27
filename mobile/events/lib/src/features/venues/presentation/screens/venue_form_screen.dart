import 'package:events/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_error_parser.dart';
import '../../../../core/network/connectivity/action_policy.dart';
import '../../../../core/network/connectivity/connectivity_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../home/data/models/venue_model.dart';
import '../../../home/presentation/providers/dashboard_provider.dart';
import '../../../onboarding/presentation/widgets/wizard_step_scaffold.dart';
import '../widgets/venue_form_content.dart';

class VenueFormScreen extends StatefulWidget {
  final VenueModel? initialVenue;
  final bool isWizardStep;
  final int wizardCurrentStep;
  final int wizardTotalSteps;
  final String? wizardTitle;
  final String? wizardSubtitle;
  final bool isSkippable;
  final VoidCallback? onWizardSkip;
  final VoidCallback? onWizardBack;
  final String? submitButtonLabel;
  final ValueChanged<VenueModel>? onVenueSaved;
  final Future<VenueModel> Function({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    String? city,
    int? capacity,
    String? contactPhone,
    String? placeId,
    String? mapsSourceUrl,
    String locationSource,
    String? description,
  })?
  onCustomCreate;

  const VenueFormScreen({
    super.key,
    this.initialVenue,
    this.isWizardStep = false,
    this.wizardCurrentStep = 0,
    this.wizardTotalSteps = 4,
    this.wizardTitle,
    this.wizardSubtitle,
    this.isSkippable = false,
    this.onWizardSkip,
    this.onWizardBack,
    this.submitButtonLabel,
    this.onVenueSaved,
    this.onCustomCreate,
  });

  static Future<VenueModel?> push(BuildContext context, {VenueModel? venue}) {
    return Navigator.of(context).push<VenueModel>(
      MaterialPageRoute(builder: (_) => VenueFormScreen(initialVenue: venue)),
    );
  }

  @override
  State<VenueFormScreen> createState() => _VenueFormScreenState();
}

class _VenueFormScreenState extends State<VenueFormScreen> {
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  double? _selectedLat;
  double? _selectedLng;
  String _locationSource = 'pin';
  String? _placeId;
  String? _mapsSourceUrl;

  bool _isSubmitting = false;

  bool get isEdit => widget.initialVenue != null;

  @override
  void initState() {
    super.initState();
    final v = widget.initialVenue;
    if (v != null) {
      _nameCtrl.text = v.name;
      _addressCtrl.text = v.address;
      _cityCtrl.text = v.city;
      if (v.capacity != null && v.capacity! > 0) {
        _capacityCtrl.text = v.capacity.toString();
      }
      _phoneCtrl.text = v.contactPhone;
      _descriptionCtrl.text = v.description;
      _selectedLat = v.latitude;
      _selectedLng = v.longitude;
      _placeId = v.placeId.isNotEmpty ? v.placeId : null;
      _mapsSourceUrl = v.mapsSourceUrl.isNotEmpty ? v.mapsSourceUrl : null;
      _locationSource = v.locationSource.isNotEmpty ? v.locationSource : 'pin';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _capacityCtrl.dispose();
    _phoneCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);

    // 1. Validate Venue Name
    final nameError = Validators.validateName(
      _nameCtrl.text,
      requiredMessage: l10n?.venueNameValidation ?? 'Venue name is required',
    );
    if (nameError != null) {
      AppToast.error(context, nameError);
      return;
    }
    final name = _nameCtrl.text.trim();

    // 2. Validate City
    final city = _cityCtrl.text.trim();
    if (widget.isWizardStep && city.isEmpty) {
      AppToast.error(context, l10n?.cityValidation ?? 'City is required');
      return;
    }

    // 3. Validate Address
    final addressError = Validators.validateAddress(
      _addressCtrl.text,
      requiredMessage: l10n?.addressValidation ?? 'Address is required',
    );
    if (addressError != null) {
      AppToast.error(context, addressError);
      return;
    }
    final address = _addressCtrl.text.trim();

    // 4. Validate Coordinates
    final coordError = Validators.validateCoordinates(
      latitude: _selectedLat,
      longitude: _selectedLng,
      missingMessage:
          l10n?.locationValidation ?? 'Location coordinates are required',
      invalidCoordinatesMessage:
          l10n?.venueCoordinatesValidation ?? 'Invalid coordinates',
    );
    if (coordError != null) {
      AppToast.error(context, coordError);
      return;
    }

    // 5. Validate Guest Capacity (Optional)
    final capacityError = Validators.validateCapacity(
      _capacityCtrl.text,
      isRequired: false,
      invalidMessage: l10n?.capacityValidation ?? 'Invalid capacity',
    );
    if (capacityError != null) {
      AppToast.error(context, capacityError);
      return;
    }
    int? cap;
    if (_capacityCtrl.text.trim().isNotEmpty) {
      cap = int.parse(_capacityCtrl.text.trim());
    }

    // 6. Validate Contact Phone (Optional)
    final phoneError = Validators.validatePhone(
      _phoneCtrl.text,
      isRequired: false,
      invalidMessage: l10n?.phoneValidation ?? 'Invalid phone number format',
    );
    if (phoneError != null) {
      AppToast.error(context, phoneError);
      return;
    }
    final cleanedPhone = Validators.cleanPhone(_phoneCtrl.text);

    if (!isEdit) {
      final allowed = await ConnectivityGate.ensureActionAllowed(
        context,
        action: AppAction.createVenue,
      );
      if (!allowed || !mounted) return;
    }

    setState(() => _isSubmitting = true);

    try {
      VenueModel saved;

      if (widget.onCustomCreate != null) {
        saved = await widget.onCustomCreate!(
          name: name,
          address: address,
          latitude: _selectedLat!,
          longitude: _selectedLng!,
          city: city.isNotEmpty ? city : null,
          capacity: cap,
          contactPhone: cleanedPhone.isNotEmpty ? cleanedPhone : null,
          placeId: _placeId,
          mapsSourceUrl: _mapsSourceUrl,
          locationSource: _locationSource,
          description: _descriptionCtrl.text.trim().isNotEmpty
              ? _descriptionCtrl.text.trim()
              : null,
        );
      } else {
        final dashProvider = context.read<DashboardProvider>();
        if (isEdit) {
          saved = await dashProvider.repository
              .updateVenue(widget.initialVenue!.id, {
                'name': name,
                'address': address,
                'city': city,
                'latitude': _selectedLat,
                'longitude': _selectedLng,
                'capacity': cap,
                'contact_phone': cleanedPhone,
                'description': _descriptionCtrl.text.trim(),
                'location_source': _locationSource,
                if (_placeId != null) 'place_id': _placeId,
                if (_mapsSourceUrl != null) 'maps_source_url': _mapsSourceUrl,
              });
        } else {
          saved = await dashProvider.createVenue(
            name: name,
            address: address,
            latitude: _selectedLat,
            longitude: _selectedLng,
            city: city.isNotEmpty ? city : null,
            capacity: cap,
            contactPhone: cleanedPhone.isNotEmpty ? cleanedPhone : null,
            placeId: _placeId,
            mapsSourceUrl: _mapsSourceUrl,
            locationSource: _locationSource,
            description: _descriptionCtrl.text.trim().isNotEmpty
                ? _descriptionCtrl.text.trim()
                : null,
          );
        }
      }

      if (mounted) {
        AppToast.success(
          context,
          l10n?.venueSaveSuccess(saved.name) ??
              'Venue ${saved.name} saved successfully',
        );
        widget.onVenueSaved?.call(saved);
        if (!widget.isWizardStep) {
          Navigator.of(context).pop(saved);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        final errorMsg = ApiErrorParser.extractMessage(
          e,
          defaultMessage: l10n?.venueSaveError ?? 'Failed to save venue',
          locale: Localizations.localeOf(context).languageCode,
        );
        AppToast.error(context, errorMsg);
      }
    }
  }

  Widget _buildFormContent() {
    return VenueFormContent(
      nameController: _nameCtrl,
      cityController: _cityCtrl,
      capacityController: _capacityCtrl,
      addressController: _addressCtrl,
      phoneController: _phoneCtrl,
      descriptionController: _descriptionCtrl,
      initialLatitude: _selectedLat,
      initialLongitude: _selectedLng,
      onLocationSelected:
          ({
            required double latitude,
            required double longitude,
            required String source,
            String? placeId,
            String? mapsSourceUrl,
          }) {
            _selectedLat = latitude;
            _selectedLng = longitude;
            _locationSource = source;
            _placeId = placeId;
            _mapsSourceUrl = mapsSourceUrl;
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? AppColors.darkScaffold
        : AppColors.lightScaffold;
    final textPrimary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;

    // Wizard Step Mode (Integrated into Onboarding Wizard)
    if (widget.isWizardStep) {
      return WizardStepScaffold(
        currentStep: widget.wizardCurrentStep,
        totalSteps: widget.wizardTotalSteps,
        title:
            widget.wizardTitle ??
            (l10n?.onboardingAddVenueTitle ?? 'Add Your First Venue'),
        subtitle:
            widget.wizardSubtitle ??
            (l10n?.onboardingAddVenueSubtitle ??
                'Enter venue location and basic capacity.'),
        isSkippable: widget.isSkippable,
        onSkipPressed: widget.onWizardSkip,
        onBackPressed: widget.onWizardBack,
        primaryButtonLabel:
            widget.submitButtonLabel ??
            (l10n?.saveVenueAndContinue ?? 'Save Venue & Continue'),
        isPrimaryLoading: _isSubmitting,
        onPrimaryPressed: _submit,
        content: _buildFormContent(),
      );
    }

    // Standalone Screen Mode (Pushed from Venues Hub, Create Event, etc.)
    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(
          isEdit
              ? (l10n?.editVenue ?? 'Edit Venue')
              : (l10n?.newVenue ?? 'New Venue'),
          style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildFormContent(),
            const SizedBox(height: 24),
            AppButton(
              label:
                  widget.submitButtonLabel ??
                  (isEdit
                      ? (l10n?.updateVenueBtn ?? 'Update Venue')
                      : (l10n?.saveVenueBtn ?? 'Save Venue')),
              icon: Icons.check_circle_rounded,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
