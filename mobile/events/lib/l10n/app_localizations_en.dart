// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Events';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to continue managing your events.';

  @override
  String get emailLabel => 'Email Address';

  @override
  String get emailHint => 'Enter your email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'Enter your password';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get or => 'OR';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get createAccount => 'Create Account';

  @override
  String get signIn => 'Sign In';

  @override
  String get signingIn => 'Signing in...';

  @override
  String get validationRequired => 'This field is required';

  @override
  String get validationEmail => 'Please enter a valid email';

  @override
  String get validationPassword => 'Password must be at least 6 characters';

  @override
  String stepXofY(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get createYourAccount => 'Create your account';

  @override
  String get signupSubtitle => 'Start managing your events with GuestFlow.';

  @override
  String get workspaceSlug => 'Workspace Slug';

  @override
  String get workspaceSlugHint => 'e.g., my-company';

  @override
  String get subdomainLabel => 'Subdomain';

  @override
  String get firstNameLabel => 'First Name';

  @override
  String get firstNameHint => 'e.g., John';

  @override
  String get lastNameLabel => 'Last Name';

  @override
  String get lastNameHint => 'e.g., Doe';

  @override
  String get checkingAvailability => 'Checking availability...';

  @override
  String get workspaceAvailable => 'Workspace is available!';

  @override
  String get workspaceTaken => 'Workspace is already taken';

  @override
  String get continueBtn => 'Continue';

  @override
  String get accountDetails => 'Account Details';

  @override
  String get accountDetailsSubtitle => 'Set up your login credentials.';

  @override
  String get phoneTab => 'Phone';

  @override
  String get emailTab => 'Email';

  @override
  String get phoneLabel => 'Phone Number';

  @override
  String get phoneHint => 'e.g., +1234567890';

  @override
  String get passwordCreateHint => 'Create a password';

  @override
  String get sendCode => 'Send Code';

  @override
  String get sendingCode => 'Sending...';

  @override
  String get verifyCode => 'Verify Code';

  @override
  String verifyCodeSubtitle(String device) {
    return 'Enter the 6-digit code sent to $device.';
  }

  @override
  String get provisioning => 'Provisioning your workspace...';

  @override
  String get didntReceiveCode => 'Didn\'t receive code?';

  @override
  String resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get resendCode => 'Resend Code';

  @override
  String get verifyAndComplete => 'Verify & Complete';

  @override
  String get onboarding1Title => 'Manage Events Seamlessly';

  @override
  String get onboarding1Desc =>
      'Create, organize, and monitor your events all in one place with powerful tools.';

  @override
  String get onboarding2Title => 'Real-time Analytics';

  @override
  String get onboarding2Desc =>
      'Track attendance, ticket sales, and engagement metrics as they happen.';

  @override
  String get onboarding3Title => 'Quick QR Check-in';

  @override
  String get onboarding3Desc =>
      'Scan guests in seconds using our lightning-fast built-in QR scanner.';

  @override
  String get nextBtn => 'Next';

  @override
  String get getStartedBtn => 'Get Started';

  @override
  String get serverError => 'Connection to server failed';

  @override
  String get loading => 'Loading...';

  @override
  String get invalidCredentials => 'Invalid username or password';

  @override
  String get validationInvalidEmail => 'Please enter a valid email';

  @override
  String get usernameLabel => 'Username';

  @override
  String get usernameHint => 'Choose a username';

  @override
  String get validationPasswordLength =>
      'Password must be at least 8 characters';

  @override
  String get confirmPasswordLabel => 'Confirm Password';

  @override
  String get confirmPasswordHint => 'Re-enter your password';

  @override
  String get validationPasswordMismatch => 'Passwords do not match';

  @override
  String get yourDevice => 'your device';

  @override
  String get provisioningWorkspace => 'Provisioning your workspace...';

  @override
  String get googleSignIn => 'Continue with Google';

  @override
  String get homeTitle => 'Home';

  @override
  String get roleLabel => 'Role';

  @override
  String get tenantLabel => 'Workspace';

  @override
  String get testApiCallBtn => 'Test Protected Call';

  @override
  String get logoutTooltip => 'Logout';

  @override
  String get toastSuccess => 'Success';

  @override
  String get toastError => 'Error';

  @override
  String get toastWarning => 'Warning';

  @override
  String get toastInfo => 'Info';
}
