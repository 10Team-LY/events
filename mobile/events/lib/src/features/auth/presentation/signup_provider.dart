import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/network/auth_repository.dart';
import '../../../core/utils/secure_storage_service.dart';
import '../data/dto/signup_models.dart';

enum PollingState { none, provisioning, ready, failed }

class SignupProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final SecureStorageService _secureStorage;

  SignupProvider({
    required AuthRepository authRepository,
    required SecureStorageService secureStorage,
  }) : _authRepository = authRepository,
       _secureStorage = secureStorage;

  // Wizard state
  int _currentStepIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;

  // Form Data
  String firstName = '';
  String lastName = '';
  String password = '';
  String tenantSlug = '';
  String identifier = ''; // Email or Phone
  String identifierType = 'email'; // 'email' or 'phone'

  // Step 2: Availability check
  bool _isCheckingAvailability = false;
  bool? _isAvailable;
  Timer? _debounce;

  // Step 3: OTP & Provisioning
  int _otpCountdown = 60;
  Timer? _countdownTimer;
  PollingState _pollingState = PollingState.none;
  String? _tenantSchemaName;
  String? _role;
  String? _tenantSlugResult;

  // Getters
  int get currentStepIndex => _currentStepIndex;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isCheckingAvailability => _isCheckingAvailability;
  bool? get isAvailable => _isAvailable;
  int get otpCountdown => _otpCountdown;
  PollingState get pollingState => _pollingState;
  String? get role => _role;
  String? get tenantSlugResult => _tenantSlugResult;

  void nextStep() {
    if (_currentStepIndex < 2) {
      _currentStepIndex++;
      notifyListeners();
    }
  }

  void previousStep() {
    if (_currentStepIndex > 0) {
      _currentStepIndex--;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void checkAvailability(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _isAvailable = null;
    notifyListeners();

    if (value.isEmpty) return;

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      _isCheckingAvailability = true;
      notifyListeners();

      try {
        // Mock availability check since there's no specific endpoint in AuthRepository yet.
        await Future.delayed(const Duration(milliseconds: 500));
        _isAvailable = true; // Assume available
      } catch (e) {
        _isAvailable = false;
      } finally {
        _isCheckingAvailability = false;
        notifyListeners();
      }
    });
  }

  void checkWorkspaceAvailability(String value) {
    // Currently re-using the debounce logic or similar.
    // For now we will just use it to track it, but realistically it should check the slug.
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _isAvailable = null;
    notifyListeners();

    if (value.isEmpty) return;

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      _isCheckingAvailability = true;
      notifyListeners();

      try {
        await Future.delayed(const Duration(milliseconds: 500));
        _isAvailable = true; 
      } catch (e) {
        _isAvailable = false;
      } finally {
        _isCheckingAvailability = false;
        notifyListeners();
      }
    });
  }

  Future<bool> submitStep2() async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Check availability
      final checkReq = CheckAvailabilityRequest(
        identifier: identifier,
        type: identifierType,
      );
      final checkRes = await _authRepository.checkAvailability(checkReq);

      if (!checkRes.available) {
        _errorMessage = checkRes.message.isNotEmpty ? checkRes.message : "Identifier is already registered.";
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // 2. Send OTP
      final request = SendOtpRequest(
        identifier: identifier,
      );
      final response = await _authRepository.sendOtp(request);
      if (response.success) {
        _startOtpCountdown();
        nextStep();
        return true;
      } else {
        _errorMessage = response.message;
        return false;
      }
    } on AuthException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = "An unexpected error occurred.";
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _startOtpCountdown() {
    _otpCountdown = 60;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_otpCountdown > 0) {
        _otpCountdown--;
        notifyListeners();
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> resendOtp() async {
    if (_otpCountdown > 0 || _isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final request = SendOtpRequest(
        identifier: identifier,
      );
      final response = await _authRepository.sendOtp(request);
      if (response.success) {
        _startOtpCountdown();
      } else {
        _errorMessage = response.message;
      }
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = "An unexpected error occurred.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> verifyOtp(String otpCode) async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final request = VerifyOtpRequest(
        identifier: identifier,
        otpCode: otpCode,
      );
      final response = await _authRepository.verifyOtp(request);
      
      if (response.valid) {
        // Verification successful, now trigger registration
        await _registerTenant();
      } else {
        _errorMessage = response.message.isNotEmpty ? response.message : "Invalid OTP code.";
        _isLoading = false;
        notifyListeners();
      }
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = "Invalid OTP or an unexpected error occurred.";
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _registerTenant() async {
    try {
      _pollingState = PollingState.provisioning;
      notifyListeners();

      final request = RegisterTenantRequest(
        firstName: firstName,
        lastName: lastName,
        contactEmail: identifierType == 'email' ? identifier : '',
        contactPhone: identifierType == 'phone' ? identifier : '',
        organizerPassword: password,
        // Ensure tenantSlug is used in request or wherever required by the repo
      );
      final response = await _authRepository.registerTenant(request);
      _tenantSchemaName = response.schemaName;

      if (response.provisioningStatus == 'ready' || response.provisioningStatus == 'ACTIVE') {
         await _completeLogin();
         return;
      }

      // Start polling
      _pollTenantStatus();
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _pollingState = PollingState.failed;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = "Failed to register tenant.";
      _pollingState = PollingState.failed;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _pollTenantStatus() async {
    int attempts = 0;
    const maxAttempts = 15; // 15 * 3s = 45s maximum

    while (attempts < maxAttempts &&
        _pollingState == PollingState.provisioning) {
      await Future.delayed(const Duration(seconds: 3));
      try {
        final response = await _authRepository.pollTenantStatus(
          _tenantSchemaName!,
        );
        final status = response.provisioningStatus.toLowerCase();
        
        if (status == 'ready' || status == 'active') {
          await _completeLogin();
          return;
        } else if (status == 'failed' || status == 'error') {
          _pollingState = PollingState.failed;
          _errorMessage = "Provisioning failed on the server.";
          _isLoading = false;
          notifyListeners();
          return;
        }
      } catch (e) {
        // Keep polling on temporary network errors, but increment attempt
      }
      attempts++;
    }

    if (_pollingState == PollingState.provisioning) {
      _pollingState = PollingState.failed;
      _errorMessage = "Provisioning timed out. Please try logging in later.";
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _completeLogin() async {
    try {
      final loginReq = UnifiedLoginRequest(username: identifier, password: password);
      final loginRes = await _authRepository.login(loginReq);
      
      final previousTenant = await _secureStorage.readTenantSlug();
      final isTenantChanged = previousTenant != null &&
          previousTenant.isNotEmpty &&
          loginRes.tenantSlug.isNotEmpty &&
          previousTenant != loginRes.tenantSlug;
      if (isTenantChanged) {
        await _secureStorage.clearAll();
      }

      await _secureStorage.writeAccessToken(loginRes.access);
      await _secureStorage.writeRefreshToken(loginRes.refresh);
      await _secureStorage.writeTenantSlug(loginRes.tenantSlug);
      await _secureStorage.writeUserRole(loginRes.role);
      await _secureStorage.writePermissions(loginRes.permissions.toSet());
      
      _role = loginRes.role;
      _tenantSlugResult = loginRes.tenantSlug;
      _pollingState = PollingState.ready;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _pollingState = PollingState.failed;
      _errorMessage = "Registration succeeded, but login failed. Please go to Login page.";
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }
}
