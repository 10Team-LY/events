// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MARASEM';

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
  String get signupSubtitle => 'Start managing your events with MARASEM.';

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
  String get onboarding1Title => 'Run every event from one place';

  @override
  String get onboarding1Desc =>
      'Venues, guests and invitations, all from your phone.';

  @override
  String get onboarding2Title => 'Invite guests on WhatsApp';

  @override
  String get onboarding2Desc =>
      'Send personal invitations and get RSVPs with a QR ticket.';

  @override
  String get onboarding3Title => 'Fast check-in, even offline';

  @override
  String get onboarding3Desc =>
      'Scan QR codes at the gate. Everything syncs when you\'re back online.';

  @override
  String get intro1Title => 'Run every event from one place';

  @override
  String get intro1Subtitle =>
      'Venues, guests and invitations, all from your phone.';

  @override
  String get intro2Title => 'Invite guests on WhatsApp';

  @override
  String get intro2Subtitle =>
      'Send personal invitations and get RSVPs with a QR ticket.';

  @override
  String get intro3Title => 'Fast check-in, even offline';

  @override
  String get intro3Subtitle =>
      'Scan QR codes at the gate. Everything syncs when you\'re back online.';

  @override
  String get skip => 'Skip';

  @override
  String get alreadyHaveAccount => 'I already have an account';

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

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSubtitle => 'App preferences and workspace configuration';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get appearanceSubtitle => 'Customize how MARASEM looks on your device';

  @override
  String get themeModeLabel => 'Theme Mode';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get systemTheme => 'System';

  @override
  String get languageSection => 'Language';

  @override
  String get languageSubtitle => 'Choose your preferred display language';

  @override
  String get arabicLanguage => 'العربية';

  @override
  String get englishLanguage => 'English';

  @override
  String get workspaceSection => 'Workspace & Account';

  @override
  String get aboutSection => 'About';

  @override
  String get versionLabel => 'Version';

  @override
  String get onboardingAddVenueTitle => 'Add your venue';

  @override
  String get onboardingAddVenueSubtitle =>
      'Pinpoint your event hall or venue location on the map. This generates accurate guest directions links.';

  @override
  String get onboardingCreateEventTitle => 'Create your first event';

  @override
  String get onboardingCreateEventSubtitle =>
      'Schedule your upcoming event and link it to your newly created venue.';

  @override
  String get onboardingAddGuestsTitle => 'Add your guests';

  @override
  String get onboardingAddGuestsSubtitle =>
      'Paste names and phone numbers below. Invitations can be reviewed and sent later.';

  @override
  String get onboardingAddStaffTitle => 'Add gate staff';

  @override
  String get onboardingAddStaffSubtitle =>
      'Create accounts for gate check-in operators. They only see the QR scanner.';

  @override
  String get onboardingDoneTitle => 'Workspace Ready!';

  @override
  String get onboardingDoneSubtitle =>
      'Your venue is configured and ready to host events.';

  @override
  String get skipForNow => 'Skip for now';

  @override
  String get saveVenueAndContinue => 'Save Venue & Continue';

  @override
  String get createEventAndContinue => 'Create Event & Continue';

  @override
  String get saveGuestsAndContinue => 'Save Guests & Continue';

  @override
  String get addStaffAndFinish => 'Add Staff & Finish';

  @override
  String get goToDashboard => 'Go to Dashboard';

  @override
  String get selectLocationOnMap => 'Select Location on Map *';

  @override
  String get useCurrentLocation => 'Use Current Location';

  @override
  String get navHome => 'Home';

  @override
  String get navEvents => 'Events';

  @override
  String get navGuests => 'Guests';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navMore => 'More';

  @override
  String get navProfile => 'Profile';

  @override
  String get navHelp => 'Help & Support';

  @override
  String get navStaff => 'Staff Management';

  @override
  String get navAnalytics => 'Analytics';

  @override
  String get navSettings => 'Settings';

  @override
  String get logOut => 'Log Out';

  @override
  String get workspace => 'Workspace';

  @override
  String get quickActions => 'Quick Actions';

  @override
  String get createVenue => 'Create Venue';

  @override
  String get createEvent => 'Create Event';

  @override
  String get scanTicket => 'Scan Ticket';

  @override
  String get gateLookup => 'Gate Lookup';

  @override
  String get addTask => 'Add Task';

  @override
  String get venueInfo => 'Venue Info';

  @override
  String get eventLiveNow => '🔴 EVENT LIVE NOW • Gates Open';

  @override
  String get startsToday => 'Starts Today';

  @override
  String startsInDays(int days) {
    return 'Starts in $days days';
  }

  @override
  String get eventDashboard => 'Event Dashboard';

  @override
  String get postEventWrapUp => 'Post-Event Wrap-up & Attendance';

  @override
  String get needsAttention => 'Needs Attention';

  @override
  String get allClear => 'All Clear';

  @override
  String alertsPending(int count) {
    return '$count alerts pending →';
  }

  @override
  String get noPendingAlerts => 'No pending alerts';

  @override
  String get teamTasks => 'Team Tasks';

  @override
  String get activeShiftView => 'Active Shift • View →';

  @override
  String get viewDuties => 'View Duties →';

  @override
  String get arrivedBreakdown => 'Arrived • Breakdown →';

  @override
  String get venueTbd => 'Venue TBD';

  @override
  String get detailsArrow => 'Details →';

  @override
  String get step1CreateFirstVenue => 'Step 1: Create First Venue';

  @override
  String get step1CreateFirstVenueDesc =>
      'Before creating your events, set up your first venue or event hall. Add your first venue now to get started.';

  @override
  String get createFirstVenueBtn => 'Create First Venue';

  @override
  String get step2CreateFirstEvent => 'Step 2: Create First Event';

  @override
  String get step2CreateFirstEventDesc =>
      'Your venue is ready! Create your first event to organize guest invitations, tables, and gate check-ins.';

  @override
  String get createFirstEventBtn => 'Create First Event';

  @override
  String get noAssignedEventsStaff =>
      'You have not been assigned to any events yet. Pull down to refresh or contact your organizer.';

  @override
  String get pullToRefresh => 'Pull down to refresh';

  @override
  String get setupAddGuestsTitle => 'Setup: Add your guests';

  @override
  String get setupAddGuestsDesc =>
      'Your event is ready! Add your guest list to start tracking invitations and RSVPs.';

  @override
  String get addGuestsBtn => 'Add Guests';

  @override
  String get setupReadyToInviteTitle => 'Setup: Ready to invite';

  @override
  String setupReadyToInviteDesc(int count) {
    return 'You have $count guests ready. Review tickets and dispatch invitations.';
  }

  @override
  String get sendInvitesBtn => 'Send Invites';

  @override
  String get scanTicketTooltip =>
      'Tap: Scan QR Code | Long-press: Manual Lookup';

  @override
  String get eventsHeader => 'Events';

  @override
  String get createEventTooltip => 'Create Event';

  @override
  String get noEventsTitle => 'No Events Found';

  @override
  String get noEventsDesc =>
      'No events created yet. Start by creating your first event.';

  @override
  String get guestsHeader => 'Guests';

  @override
  String get exportGuestsTooltip => 'Export Guests (Owner)';

  @override
  String get exportingGuestsToast => 'Exporting guest list...';

  @override
  String get tasksHeader => 'Tasks & Duties';

  @override
  String get noTasksAssigned => 'No Tasks Assigned';

  @override
  String get noTasksAssignedDesc =>
      'All duties are currently up to date. Pull down to refresh if new tasks are assigned.';

  @override
  String get refreshTasksBtn => 'Refresh Tasks';

  @override
  String get scanTicketsHeader => 'Scan Tickets';

  @override
  String get alignQrCodeInstruction =>
      'Align the QR code within the frame to verify attendance';

  @override
  String get guestCheckedInTitle => 'Guest Checked In';

  @override
  String tableLabel(String table) {
    return 'Table: $table';
  }

  @override
  String get allowedCompanionsLabel => 'Allowed Companions';

  @override
  String get confirmCheckInBtn => 'Confirm Check-in';

  @override
  String get invalidTicketMsg => 'Invalid ticket';

  @override
  String get venueNameValidation => 'Please enter the venue name';

  @override
  String get cityValidation => 'Please enter the city';

  @override
  String get addressValidation => 'Please enter the venue address';

  @override
  String get locationValidation => 'Pick the venue location on the map.';

  @override
  String get eventTitleValidation => 'Please enter the event title';

  @override
  String get staffFieldsValidation =>
      'Please complete all staff fields or tap Skip.';

  @override
  String get venueCreatedSuccess => 'Venue created successfully!';

  @override
  String get eventScheduledSuccess => 'Event scheduled successfully!';

  @override
  String guestsAddedSuccess(int count) {
    return 'Added $count guests successfully!';
  }

  @override
  String get staffCreatedSuccess => 'Staff account created!';

  @override
  String get assignToCurrentEvent => 'Assign to this event';

  @override
  String staffCanScanSubtitle(String event) {
    return 'Staff can immediately scan tickets for \"$event\"';
  }

  @override
  String get createNewEventTitle => 'Create New Event';

  @override
  String get eventTitleLabel => 'Event Title *';

  @override
  String get eventTitleHint => 'e.g. Annual Tech Gala 2026';

  @override
  String get venueHallLabel => 'Venue / Hall *';

  @override
  String get addNewVenueAction => '+ Add New Venue';

  @override
  String get selectDateLabel => 'Date *';

  @override
  String get selectTimeLabel => 'Time *';

  @override
  String get createEventSubmitBtn => 'Create Event';

  @override
  String get createVenueTitle => 'Create Venue';

  @override
  String get venueHallNameLabel => 'Venue / Hall Name *';

  @override
  String get venueHallNameHint => 'e.g. Corinthia Grand Ballroom Tripoli';

  @override
  String get cityLabel => 'City *';

  @override
  String get cityHint => 'e.g. Tripoli';

  @override
  String get capacityLabel => 'Capacity (seats)';

  @override
  String get capacityHint => 'e.g. 500';

  @override
  String get streetAddressLabel => 'Street Address *';

  @override
  String get streetAddressHint => 'e.g. King Fahd Road, Al Olaya';

  @override
  String get contactPhoneOptional => 'Contact Phone (Optional)';

  @override
  String get saveVenueBtn => 'Save Venue';

  @override
  String get cancelBtn => 'Cancel';

  @override
  String get pickVenueLocationTitle => 'Pick Venue Location';

  @override
  String get confirmLocationBtn => 'Confirm Location';

  @override
  String get streetAddressOptionalHint => 'Street address (optional)';

  @override
  String get searchPlacesHint => 'Search places, venues, or landmarks...';

  @override
  String get myVenuesHeader => 'My Venues';

  @override
  String get placesHeader => 'Places';

  @override
  String get offlineLocationModeTitle => 'Offline Location Mode';

  @override
  String get offlineLocationModeDesc =>
      'Map preview is unavailable, but you can still record your location.';

  @override
  String get useCurrentGpsBtn => 'Use My Current GPS Position';

  @override
  String get latitudeLabel => 'Latitude *';

  @override
  String get longitudeLabel => 'Longitude *';

  @override
  String get confirmCoordinatesBtn => 'Confirm Coordinates';

  @override
  String get pasteGoogleMapsLink => 'Or paste a Google Maps link...';

  @override
  String get resolveLink => 'Resolve';

  @override
  String get getDirections => 'Get Directions:';

  @override
  String get phoneValidation =>
      'Invalid phone format. Must be a valid phone number (e.g. +218927633595 or 0927633595).';

  @override
  String get capacityValidation =>
      'Please enter a valid guest capacity number (greater than 0).';

  @override
  String get venueSelectValidation => 'Please select or create a venue first';

  @override
  String get venueCoordinatesValidation =>
      'Invalid coordinates (0, 0). Please pick the venue location on the map.';

  @override
  String venueSaveSuccess(String name) {
    return 'Venue \"$name\" saved successfully!';
  }

  @override
  String get venueSaveError => 'Failed to save venue';

  @override
  String get eventCreateError => 'Failed to create event';

  @override
  String get venuesAndHalls => 'Venues & Halls';

  @override
  String get newVenue => 'New Venue';

  @override
  String get editVenue => 'Edit Venue';

  @override
  String get deleteVenue => 'Delete Venue';

  @override
  String get archiveVenue => 'Archive Venue';

  @override
  String get restoreVenue => 'Restore to Active';

  @override
  String get venueInUseTitle => 'Venue In Use';

  @override
  String venueInUseDesc(String name, int count) {
    return 'Cannot delete \"$name\" because it is linked to $count event(s).\n\nWould you like to archive it instead?';
  }

  @override
  String get searchVenuesTooltip => 'Search Venues';

  @override
  String get closeSearchTooltip => 'Close Search';

  @override
  String get collapseSearchTooltip => 'Collapse Search';

  @override
  String get searchVenuesPlaceholder =>
      'Search venues by name, city, address...';

  @override
  String get allFilter => 'All';

  @override
  String get withEventsFilter => 'With Events';

  @override
  String get noEventsFilter => 'No Events';

  @override
  String get activeFilter => 'Active';

  @override
  String get archivedFilter => 'Archived';

  @override
  String get needsPinFilter => 'Needs Pin';

  @override
  String unlocatedVenuesWarning(int count) {
    return '$count venue(s) have no map location pin.';
  }

  @override
  String get noVenuesFoundTitle => 'No venues found';

  @override
  String get noVenuesFoundDesc =>
      'Try adjusting your search query or filter to find what you\'re looking for.';

  @override
  String get clearFiltersBtn => 'Clear Filters';

  @override
  String get createFirstVenue => 'Create First Venue';

  @override
  String get createFirstVenueDesc =>
      'Start by adding your first venue or hall to schedule events.';

  @override
  String get myLocationTooltip => 'My Location';

  @override
  String get fitAllVenuesTooltip => 'Fit All Venues';

  @override
  String get zoomInTooltip => 'Zoom In';

  @override
  String get zoomOutTooltip => 'Zoom Out';

  @override
  String get legendLive => 'Live Now';

  @override
  String get legendUpcoming => 'Upcoming';

  @override
  String get legendNoEvents => 'No Events';

  @override
  String get legendSelected => 'Selected';

  @override
  String get legendArchived => 'Archived';

  @override
  String get venueDetailsTitle => 'Venue Details';

  @override
  String get totalEventsLabel => 'Total Events';

  @override
  String get liveNowLabel => 'Live Now';

  @override
  String get upcomingLabel => 'Upcoming';

  @override
  String get capacityMetricLabel => 'Capacity';

  @override
  String get liveEventsSection => 'Live Events';

  @override
  String get upcomingEventsSection => 'Upcoming Events';

  @override
  String get pastEventsSection => 'Past Events';

  @override
  String get noEventsScheduled => 'No events scheduled yet';

  @override
  String get createEventHere => 'Create event here';

  @override
  String get showMoreBtn => 'Show more';

  @override
  String get missingLocationNotice => 'This venue has no map location pin.';

  @override
  String get addLocationBtn => 'Add Location';

  @override
  String get directionsBtn => 'Directions';

  @override
  String get shareBtn => 'Share';

  @override
  String get editBtn => 'Edit';

  @override
  String get venueFormBasicInfo => 'Basic Info';

  @override
  String get venueFormCapacityContact => 'Capacity & Contact';

  @override
  String get venueFormLocation => 'Map Location';

  @override
  String get venueFormDescription => 'Description (Optional)';

  @override
  String get venueFormDescriptionHint => 'Add any notes or facilities...';

  @override
  String get tapToPickLocation => 'Tap to select location on map';

  @override
  String get locationSelectedBadge => 'Location Selected';

  @override
  String get updateVenueBtn => 'Update Venue';

  @override
  String get venueArchivedToast => 'Venue archived.';

  @override
  String get venueRestoredToast => 'Venue restored to active.';

  @override
  String get venueDeletedToast => 'Venue deleted.';

  @override
  String get dragDownToViewMap => 'Drag down to view map';

  @override
  String get dragUpForList => 'Drag up for list';

  @override
  String get eventsAtVenue => 'Events at this venue';

  @override
  String get finishedLabel => 'Finished';

  @override
  String get eventsCountLabel => 'Events Attended:';

  @override
  String get noPinLabel => 'No Pin';

  @override
  String get shareDirections => 'Share Directions';

  @override
  String get scheduleNextEventHere =>
      'Schedule your next event here with one tap.';

  @override
  String get optionsTooltip => 'Options';

  @override
  String get locationPermissionDenied => 'Location permission denied';

  @override
  String get movedToCurrentLocation => 'Moved to current location';

  @override
  String get deleteBtn => 'Delete';

  @override
  String get retryBtn => 'Retry';

  @override
  String get legendVenue => 'Venue';

  @override
  String get deleteVenueConfirm =>
      'Are you sure you want to permanently delete this venue? This action cannot be undone.';

  @override
  String get deleteVenueFailed => 'Failed to delete venue';

  @override
  String get shareViaWhatsApp => 'Share via WhatsApp';

  @override
  String get copyDirectionsLink => 'Copy Directions Link';

  @override
  String get openInNavApp => 'OPEN IN NAVIGATION APP';

  @override
  String get directionsCopiedToast => 'Venue details and directions copied!';

  @override
  String get locationServicesDisabled =>
      'Location services are disabled on your device.';

  @override
  String get locationPermissionsDenied => 'Location permissions are denied.';

  @override
  String get locationPermissionsPermanentlyDenied =>
      'Location permissions are permanently denied. Please enable them in system settings.';

  @override
  String couldNotDetermineGps(String error) {
    return 'Could not determine GPS position: $error';
  }

  @override
  String get offlineLocationTitle => 'Offline Location';

  @override
  String get tryMapBtn => 'Try Map';

  @override
  String get switchToOfflineModeTooltip => 'Switch to offline mode';

  @override
  String get searchVenuesOrPlaces => 'Search venues, places or addresses...';

  @override
  String get myVenuesSection => 'MY VENUES';

  @override
  String get placesAndAddressesSection => 'PLACES & ADDRESSES';

  @override
  String get startTypingToSearch => 'Start typing to search venues or places';

  @override
  String get noMatchingPlacesFound => 'No matching venues or places found';

  @override
  String get newEventBtn => 'New Event';

  @override
  String get statusUpcoming => 'Upcoming';

  @override
  String get statusLive => 'Live';

  @override
  String get statusFinished => 'Finished';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get searchEventsHint => 'Search events by title or venue...';

  @override
  String get clearFilter => 'Clear Filter';

  @override
  String get noFilteredEvents => 'No events found matching this filter.';

  @override
  String expectedGuestsFormat(int actual, int expected) {
    return '$actual / $expected expected';
  }

  @override
  String guestsSimpleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      few: '$count guests',
      two: '2 guests',
      one: '1 guest',
      zero: '0 guests',
    );
    return '$_temp0';
  }

  @override
  String get editEventAction => 'Edit';

  @override
  String get duplicateEventAction => 'Duplicate';

  @override
  String get cancelEventAction => 'Cancel Event';

  @override
  String get deleteEventAction => 'Delete Event';

  @override
  String get addGuestsAction => 'Add Guests';

  @override
  String get confirmCancelEventTitle => 'Cancel Event?';

  @override
  String get confirmCancelEventDesc =>
      'This event will be marked as cancelled. All guests and invitations will be kept.';

  @override
  String get cancelReasonLabel => 'Cancellation Reason (optional)';

  @override
  String get cancelEventConfirmBtn => 'Yes, Cancel Event';

  @override
  String get confirmDeleteEventTitle => 'Delete Event?';

  @override
  String get confirmDeleteEventDesc =>
      'Are you sure you want to permanently delete this event? This action cannot be undone.';

  @override
  String eventDetailsChangedWarning(int count) {
    return '$count guests were already invited. Changing date, time, or venue will not notify them automatically.';
  }

  @override
  String get continueAndUpdateBtn => 'Continue & Save';

  @override
  String get guestsNeedUpdate => 'Guests need an update';

  @override
  String get eventDetailsHeader => 'Event Details';

  @override
  String get overviewTab => 'Overview';

  @override
  String get totalGuestsKpi => 'Total Guests';

  @override
  String get confirmedKpi => 'Confirmed';

  @override
  String get declinedKpi => 'Declined';

  @override
  String get noReplyKpi => 'No Reply';

  @override
  String get checkedInKpi => 'Checked In';

  @override
  String get sendInvitationsPlaceholder => 'Send Invitations';

  @override
  String get comingNextBadge => 'Coming next';

  @override
  String get shareDirectionsBtn => 'Share Directions';

  @override
  String get filterAll => 'All';

  @override
  String get filterAccepted => 'Accepted';

  @override
  String get filterDeclined => 'Declined';

  @override
  String get filterNoReply => 'No Reply';

  @override
  String get searchGuestsHint => 'Search guests by name or phone...';

  @override
  String get callGuestTooltip => 'Call';

  @override
  String get whatsAppGuestTooltip => 'WhatsApp';

  @override
  String get whatsAppCallGuestTooltip => 'WhatsApp Call';

  @override
  String get setRsvpManually => 'Set RSVP Manually';

  @override
  String get addGuestsSheetTitle => 'Add Guests';

  @override
  String get pickFromContacts => 'Pick from Phone Contacts';

  @override
  String get pasteList => 'Paste a List';

  @override
  String get quickAdd => 'Quick Add Form';

  @override
  String get pasteListHint =>
      'Paste lines: Name Phone +Companions\ne.g. Ahmed 0501234567 +1';

  @override
  String get validateAndPreview => 'Validate & Preview';

  @override
  String get addAnotherBtn => 'Add Another';

  @override
  String get noGuestsYet => 'No guests yet';

  @override
  String get noGuestsYetDesc =>
      'Add guests from phone contacts, paste a list, or add one by one.';

  @override
  String get offlineBanner => 'Offline Mode · Viewing cached data';

  @override
  String get onlineOnlyAction =>
      'This action requires an active internet connection.';

  @override
  String get expectedGuestsLabel => 'Expected Guests (Optional)';

  @override
  String get expectedGuestsHelper => 'You can skip this and add guests later';

  @override
  String get duplicateSuffix => '(copy)';

  @override
  String get guestsTitle => 'Guests';

  @override
  String get allEventsOption => 'All Events';

  @override
  String get selectEventPrompt => 'Please select an event to add guests';

  @override
  String get filterCheckedIn => 'Checked In';

  @override
  String get needsAttentionTitle => 'Needs Attention';

  @override
  String unassignedConfirmedAlert(int count) {
    return '$count confirmed without table';
  }

  @override
  String noReply3dAlert(int count) {
    return '$count no reply for 3+ days';
  }

  @override
  String failedInvitesAlert(int count) {
    return '$count failed WhatsApp delivery';
  }

  @override
  String invalidPhoneAlert(int count) {
    return '$count invalid phone numbers';
  }

  @override
  String peopleTotalsSummary(int invited, int confirmed) {
    return 'Invited $invited · Confirmed $confirmed';
  }

  @override
  String get filtersTitle => 'Filter & Sort';

  @override
  String get rsvpStatusLabel => 'RSVP Status';

  @override
  String get inviteStatusLabel => 'Invite Status';

  @override
  String get tableFilterLabel => 'Table';

  @override
  String get companionsFilterLabel => 'Companions';

  @override
  String get checkInStatusLabel => 'Check-in Status';

  @override
  String get issuesLabel => 'Issues';

  @override
  String get sortOrderLabel => 'Sort By';

  @override
  String get applyFiltersBtn => 'Apply Filters';

  @override
  String get resetFiltersBtn => 'Reset';

  @override
  String get allTables => 'All Tables';

  @override
  String get assignedOnly => 'Assigned to a table';

  @override
  String get unassignedOnly => 'Without table';

  @override
  String get withCompanions => 'With companions';

  @override
  String get withoutCompanions => 'Solo only';

  @override
  String get checkedInOnly => 'Checked-in only';

  @override
  String get notCheckedInOnly => 'Not checked-in';

  @override
  String get sortNameAsc => 'Name (A to Z)';

  @override
  String get sortNameDesc => 'Name (Z to A)';

  @override
  String get sortNewest => 'Newest added';

  @override
  String get sortOldest => 'Oldest added';

  @override
  String get sortTableNumber => 'Table number';

  @override
  String selectedCountLabel(int count) {
    return '$count selected';
  }

  @override
  String get selectAllBtn => 'Select All';

  @override
  String get deselectAllBtn => 'Deselect All';

  @override
  String get assignTableAction => 'Assign Table';

  @override
  String get bulkDeleteTitle => 'Delete Selected Guests?';

  @override
  String bulkDeleteConfirm(int count) {
    return 'Are you sure you want to delete $count selected guests? This action cannot be undone.';
  }

  @override
  String get sendReminderAction => 'Send Reminder';

  @override
  String get exportCsvAction => 'Export to CSV';

  @override
  String get tablesTitle => 'Tables';

  @override
  String get manageTablesBtn => 'Manage Tables';

  @override
  String get generateTablesTitle => 'Batch Generate Tables';

  @override
  String get addTableBtn => 'Add Table';

  @override
  String get editTableBtn => 'Edit Table';

  @override
  String get deleteTableBtn => 'Delete Table';

  @override
  String get tableNumberLabel => 'Table Name / Number';

  @override
  String get seatedCountLabel => 'Seated';

  @override
  String availableSeatsLabel(int count) {
    return '$count seats left';
  }

  @override
  String get tableFullBadge => 'Full';

  @override
  String get generateTablesPrefix => 'Prefix (e.g. Table, VIP)';

  @override
  String get generateTablesCount => 'Number of tables to create';

  @override
  String get generateTablesStartNumber => 'Starting number';

  @override
  String get tableHasGuestsConflict =>
      'Cannot delete table with seated guests. Reassign guests first.';

  @override
  String get tableAssignedSuccess => 'Table assigned successfully';

  @override
  String get unassignedTable => 'No Table';

  @override
  String get copyFromEventTitle => 'Copy Guests from Event';

  @override
  String get sourceEventLabel => 'Source Event';

  @override
  String get targetEventLabel => 'Target Event';

  @override
  String get includeCompanionsLabel => 'Include allowed companions';

  @override
  String copyGuestsSuccess(int copied, int skipped) {
    return 'Copied $copied guests ($skipped skipped duplicates)';
  }

  @override
  String get guestDetailsTitle => 'Guest Details';

  @override
  String get companionsCountLabel => 'Companions';

  @override
  String get tableAssignedLabel => 'Assigned Table';

  @override
  String get changeTableBtn => 'Change Table';

  @override
  String get timelineTitle => 'Activity Timeline';

  @override
  String get addedAtLabel => 'Added';

  @override
  String get invitedAtLabel => 'Invitation Sent';

  @override
  String get repliedAtLabel => 'RSVP Replied';

  @override
  String get checkedInAtLabel => 'Checked In';

  @override
  String deleteGuestConfirm(String name) {
    return 'Remove $name from this event?';
  }

  @override
  String get tableCapacityExceeded =>
      'Table capacity exceeded for this party size';

  @override
  String get exportingCsv => 'Exporting CSV...';

  @override
  String get groupsTitle => 'Groups & Tags';

  @override
  String get addGroup => 'Add Group';

  @override
  String get createGroup => 'Create New Group';

  @override
  String get editGroup => 'Edit Group';

  @override
  String get groupName => 'Group Name *';

  @override
  String get colorTag => 'Color Tag';

  @override
  String get noGroupsYet => 'No groups yet';

  @override
  String get noGroupsDesc =>
      'Organize your guests into groups like VIP, Family, Media';

  @override
  String get membersCount => 'members';

  @override
  String get groupCreatedSuccess => 'Group created successfully';

  @override
  String get groupUpdatedSuccess => 'Group updated successfully';

  @override
  String get groupDeletedSuccess => 'Group deleted successfully';

  @override
  String get deleteGroupConfirmTitle => 'Delete Group?';

  @override
  String get deleteGroupConfirmDesc =>
      'Deleting a group will not delete its guests. They will only be untagged from this group.';

  @override
  String get selectGuestsTitle => 'Add Guests to Event';

  @override
  String get selectGuestsSubtitle =>
      'Select from directory, groups, or previous events';

  @override
  String get newContact => 'New Contact';

  @override
  String get directoryGuestsTab => 'Directory';

  @override
  String get groupsTab => 'Groups';

  @override
  String get previousEventTab => 'Previous Event';

  @override
  String get alreadyInEvent => 'Already in event';

  @override
  String get onlyConfirmedGuests => 'Confirmed guests only';

  @override
  String get onlyConfirmedDesc =>
      'Import only confirmed guests from that event';

  @override
  String get addSelectedToEvent => 'Add to Event';

  @override
  String get dedupeAutoNote =>
      'Already added guests will be skipped automatically';

  @override
  String get noOtherEvents => 'No previous events to import from';

  @override
  String get guestUpdatedSuccess => 'Guest updated successfully';

  @override
  String get deleteGuestConfirmTitle => 'Delete Guest from Directory?';

  @override
  String get deleteGuestConfirmDesc =>
      'The contact will be removed from the global directory. Past event attendance records remain safe.';

  @override
  String get guestDeletedSuccess => 'Guest deleted successfully';

  @override
  String get defaultCompanions => 'Default Companions';

  @override
  String get defaultCompanionsDesc =>
      'Usual companions count when inviting this guest';

  @override
  String get assignGroups => 'Assigned Groups';

  @override
  String get noGroupsCreatedYet => 'No groups created yet';

  @override
  String get eventsCountShort => 'events';

  @override
  String get addGuestsToDirectoryHint =>
      'Add contacts to the global directory to invite them to any event easily';

  @override
  String get exportCsvSuccess => 'Guests CSV exported successfully';

  @override
  String get addedToGroupSuccess => 'Guests added to group successfully';

  @override
  String get selectedCount => 'selected';

  @override
  String get manageGroupMembers => 'Manage Group Guests';

  @override
  String manageGroupMembersSubtitle(String group) {
    return 'Select guests to include in $group';
  }

  @override
  String saveMembersCount(int count) {
    return 'Save ($count)';
  }

  @override
  String get groupMembersUpdatedSuccess => 'Group members updated successfully';

  @override
  String get deselectAll => 'Deselect All';

  @override
  String selectedOfTotal(int selected, int total) {
    return '$selected of $total selected';
  }

  @override
  String get noGuestsInDirectory => 'No guests found in directory';

  @override
  String get staffManagement => 'Staff Management';

  @override
  String get addStaff => 'Add Staff';

  @override
  String get inviteStaff => 'Invite Staff';

  @override
  String get editStaff => 'Edit Staff';

  @override
  String get staffDetails => 'Staff Details';

  @override
  String get staffMembers => 'Staff Members';

  @override
  String get staffName => 'Full Name';

  @override
  String get staffPhone => 'Phone Number';

  @override
  String get staffEmail => 'Email Address';

  @override
  String get staffStatusActive => 'Active';

  @override
  String get staffStatusInvited => 'Invited';

  @override
  String get staffStatusDisabled => 'Disabled';

  @override
  String get staffFilterAll => 'All';

  @override
  String get staffFilterActive => 'Active';

  @override
  String get staffFilterInvited => 'Invited';

  @override
  String get staffFilterDisabled => 'Disabled';

  @override
  String get assignedEvents => 'Assigned Events';

  @override
  String assignedEventsCount(int count) {
    return '$count events assigned';
  }

  @override
  String get noAssignedEvents => 'No events assigned';

  @override
  String get noStaffYet => 'No staff members yet';

  @override
  String get noStaffDesc =>
      'Add gate staff to manage check-ins and scan tickets.';

  @override
  String get searchStaffHint => 'Search staff by name or phone...';

  @override
  String get resetPassword => 'Reset Password';

  @override
  String get resetPasswordConfirmTitle => 'Reset Staff Password?';

  @override
  String get resetPasswordConfirmDesc =>
      'A new temporary password will be generated and their active sessions will be revoked.';

  @override
  String get deactivateStaff => 'Deactivate Account';

  @override
  String get activateStaff => 'Activate Account';

  @override
  String get deactivateStaffConfirmTitle => 'Deactivate Staff Account?';

  @override
  String get deactivateStaffConfirmDesc =>
      'This staff member will immediately be logged out and cannot scan tickets until reactivated.';

  @override
  String get deleteStaff => 'Delete Staff';

  @override
  String get deleteStaffConfirmTitle => 'Delete Staff Member?';

  @override
  String get deleteStaffConfirmDesc =>
      'Are you sure you want to delete this staff member? This cannot be undone.';

  @override
  String get staffHasHistoryTitle => 'Cannot Delete Staff';

  @override
  String get staffHasHistoryDesc =>
      'This staff member has previous check-in records or event activity. To revoke access, deactivate their account instead.';

  @override
  String get deactivateInstead => 'Deactivate Instead';

  @override
  String get credentialsTitle => 'Staff Credentials';

  @override
  String get credentialsSubtitle =>
      'Share these credentials with the staff member.';

  @override
  String get tempPassword => 'Temporary Password';

  @override
  String get tempPasswordWarning =>
      'This temporary password is shown only once and will not be displayed again. Please copy or share it now.';

  @override
  String get copyCredentials => 'Copy Credentials';

  @override
  String get credentialsCopied => 'Credentials copied to clipboard!';

  @override
  String get sendViaWhatsApp => 'Send via WhatsApp';

  @override
  String get changePasswordTitle => 'Change Password';

  @override
  String get changePasswordSubtitle =>
      'Please choose a secure new password for your account.';

  @override
  String get currentPassword => 'Current (Temporary) Password';

  @override
  String get newPassword => 'New Password';

  @override
  String get confirmNewPassword => 'Confirm New Password';

  @override
  String get passwordChangedSuccess => 'Password updated successfully!';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters';

  @override
  String get selectStaff => 'Select Staff';

  @override
  String get assignStaff => 'Assign Staff';

  @override
  String get manageStaff => 'Manage Staff';

  @override
  String get staffPickerEmpty => 'No active staff found';

  @override
  String get moreMenuVenuesSubtitle => 'Manage event halls, gates & locations';

  @override
  String get moreMenuStaffSubtitle => 'Manage gate check-in operators';

  @override
  String get moreMenuProfileSubtitle => 'View and edit your profile details';

  @override
  String get moreMenuHelpSubtitle => 'FAQs, contact support & guides';

  @override
  String get moreMenuAnalyticsSubtitle => 'Reports, numbers & event metrics';

  @override
  String get moreMenuSettingsSubtitle => 'Preferences, security & app options';

  @override
  String get assignedGateStaff => 'Assigned Gate Staff';

  @override
  String get noStaffAssignedToEvent => 'No staff assigned to this event';

  @override
  String get staffAssignedUpdatedSuccess =>
      'Assigned staff updated successfully';

  @override
  String get staffAccessRestricted =>
      'Access restricted to organizers and workspace owners.';

  @override
  String get noMatchingStaffFound => 'No matching staff members found';

  @override
  String get callAction => 'Call';

  @override
  String get whatsAppAction => 'WhatsApp';

  @override
  String get whatsAppCallAction => 'WA Call';

  @override
  String get resetPasswordAction => 'Reset Password';

  @override
  String get invitedPendingLogin => 'Invited (Pending First Login)';

  @override
  String get assignedEventsUpper => 'ASSIGNED EVENTS';

  @override
  String get accountManagementUpper => 'ACCOUNT MANAGEMENT';

  @override
  String get noEventsAssignedToStaff =>
      'No events currently assigned to this staff member.';

  @override
  String get venuePending => 'Venue pending';

  @override
  String get deactivateStaffSubtitle =>
      'Revokes active sessions and prevents check-in scanning';

  @override
  String get activateStaffSubtitle =>
      'Restores staff login and scanning capabilities';

  @override
  String get deleteStaffSubtitle =>
      'Only permitted if this staff member has never logged in or scanned tickets';

  @override
  String resetPasswordConfirmBody(String name) {
    return 'This will generate a new 10-character temporary password and immediately revoke all active sessions for $name.';
  }

  @override
  String deactivateStaffConfirmBody(String name) {
    return '$name will immediately be logged out and unable to scan tickets until reactivated.';
  }

  @override
  String activateStaffConfirmBody(String name) {
    return '$name will regain access to their account and assigned events.';
  }

  @override
  String deleteStaffConfirmBody(String name) {
    return 'Are you sure you want to delete $name? Accounts with check-in history cannot be deleted and must be deactivated instead.';
  }

  @override
  String get couldNotLaunchPhone => 'Could not launch phone dialer.';

  @override
  String get couldNotOpenWhatsApp => 'Could not open WhatsApp.';

  @override
  String get staffDeactivatedSuccess => 'Staff member deactivated';

  @override
  String get staffActivatedSuccess => 'Staff member activated';

  @override
  String get staffDeletedSuccess => 'Staff member deleted';

  @override
  String get staffNotFound => 'Staff member not found';

  @override
  String get staffInfoUpper => 'STAFF INFORMATION';

  @override
  String get staffNameHint => 'e.g. Ahmad Al-Mansoor';

  @override
  String get fullNameRequired => 'Full name is required';

  @override
  String get nameMinLength => 'Name must be at least 2 characters';

  @override
  String get staffPhoneHint => '09xxxxxxxx or +2189xxxxxxxx';

  @override
  String get phoneRequired => 'Phone number is required';

  @override
  String get invalidPhone => 'Please enter a valid phone number';

  @override
  String get staffEmailHint => 'staff@example.com';

  @override
  String get invalidEmail => 'Invalid email address';

  @override
  String get assignToEventsUpper => 'ASSIGN TO EVENTS';

  @override
  String selectedEventsCount(int count) {
    return '$count selected';
  }

  @override
  String get assignEventsDescription =>
      'Staff will only be able to scan tickets and view attendee lists for assigned events.';

  @override
  String get noUpcomingEventsToAssign =>
      'No upcoming events available to assign.';

  @override
  String get saveChangesBtn => 'Save Changes';

  @override
  String get createStaffSubmitBtn => 'Create Staff & Generate Credentials';

  @override
  String get staffUpdatedSuccess => 'Staff details updated successfully';

  @override
  String shareCredentialsWith(String name) {
    return 'Share these login credentials with $name to enable gate check-in.';
  }

  @override
  String get loginIdentifierUpper => 'LOGIN IDENTIFIER';

  @override
  String get tempPasswordUpper => 'TEMPORARY PASSWORD';

  @override
  String get doneBtn => 'Done';

  @override
  String get noActiveStaffToAssign =>
      'Add your first gate staff member to assign them to events.';

  @override
  String confirmSelectionCount(int count) {
    return 'Confirm ($count)';
  }

  @override
  String get tempPasswordInputHint =>
      'Enter your 10-character temporary password';

  @override
  String get tempPasswordRequired => 'Temporary password is required';

  @override
  String get newPasswordInputHint =>
      'Minimum 8 characters with letters & numbers';

  @override
  String get newPasswordRequired => 'New password is required';

  @override
  String get confirmPasswordInputHint => 'Re-enter your new password';

  @override
  String get setPasswordAndAccessGate => 'Set Password & Access Gate';

  @override
  String get contactSupport => 'Contact Support';

  @override
  String get contactSupportDesc =>
      'Need help? Reach out directly to our dedicated support team.';

  @override
  String get contactViaWhatsApp => 'WhatsApp';

  @override
  String get contactViaPhone => 'Phone Call';

  @override
  String get contactViaEmail => 'Email Support';

  @override
  String get faqSectionTitle => 'Frequently Asked Questions';

  @override
  String get faqOfflineCheckinTitle => 'How does offline gate check-in work?';

  @override
  String get faqOfflineCheckinDesc =>
      'MARASEM uses a local-first SQLite database. You can continue scanning tickets seamlessly even if the internet drops. Scans are queued securely and automatically synchronize when connectivity is restored.';

  @override
  String get faqStaffManagementTitle =>
      'How do I invite and manage gate staff?';

  @override
  String get faqStaffManagementDesc =>
      'From the More menu, open Staff Management. Tap \'+ Invite Staff\', fill in their details, assign them to events, and share the generated temporary credentials. On their first login, they will be prompted to set a permanent password.';

  @override
  String get faqVenueMapTitle => 'How do I set up venues and map locations?';

  @override
  String get faqVenueMapDesc =>
      'Open Venues & Halls from the More menu. Tap \'New Venue\', enter capacity and contact info, and pinpoint the location on the vector map or use the GPS button to capture exact coordinates.';

  @override
  String get faqGuestsRsvpTitle => 'How do I manage guest lists and RSVPs?';

  @override
  String get faqGuestsRsvpDesc =>
      'Navigate to the Guests tab to view your global directory. You can add guests, organize them into groups, and track WhatsApp confirmation and check-in statuses in real time.';

  @override
  String get legalAndPolicies => 'Legal & Policies';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get openExternalLinkError => 'Could not open external link';

  @override
  String get appVersionLabel => 'MARASEM Platform';

  @override
  String get appVersionBuild => 'Version 1.0.0 (Build 1)';

  @override
  String get profileTitle => 'My Profile';

  @override
  String get personalInfo => 'Personal Information';

  @override
  String get organizationDetails => 'Organization Details';

  @override
  String get roleAndPermissions => 'Role & Capabilities';

  @override
  String get accountSecurity => 'Account Security';

  @override
  String get changePassword => 'Change Password';

  @override
  String get changePasswordDesc => 'Update your account password';

  @override
  String get activeSession => 'Active Session';

  @override
  String get activeSessionDesc => 'Signed in securely with JWT token';

  @override
  String get sqliteLocalFirstReady => 'SQLite Local-First Ready';

  @override
  String get logoutConfirmTitle => 'Confirm Logout';

  @override
  String get logoutConfirmMessage =>
      'Are you sure you want to sign out from MARASEM?';

  @override
  String get analyticsTitle => 'Analytics & Reports';

  @override
  String get analyticsOverview => 'Overview';

  @override
  String get activeVenuesLabel => 'Active Venues';

  @override
  String get totalInvitedGuests => 'Total Invited';

  @override
  String get totalAttendedGuests => 'Total Attended';

  @override
  String get checkInRate => 'Check-in Rate';

  @override
  String get rsvpDistribution => 'RSVP Distribution';

  @override
  String get confirmedGuests => 'Confirmed';

  @override
  String get pendingGuests => 'Pending';

  @override
  String get declinedGuests => 'Declined';

  @override
  String get gateOperations => 'Gate Operations';

  @override
  String get scannerPerformance => 'High-speed offline scanner active';

  @override
  String get filterAllEvents => 'All Events';

  @override
  String get analyticsEmptySubtitle =>
      'Create events and invite guests to see attendance trends and metrics.';

  @override
  String get bulkDeleteStaffTitle => 'Delete Selected Staff?';

  @override
  String bulkDeleteStaffConfirm(int count) {
    return 'Are you sure you want to delete $count selected staff members?';
  }

  @override
  String get bulkDeleteVenuesTitle => 'Delete Selected Venues?';

  @override
  String bulkDeleteVenuesConfirm(int count) {
    return 'Are you sure you want to delete $count selected venues? This action cannot be undone.';
  }

  @override
  String get venuesDeletedSuccess => 'Selected venues deleted successfully';

  @override
  String get guestsDeletedSuccess => 'Selected guests deleted successfully';

  @override
  String get connectivityOffline =>
      'You\'re offline. Your changes are saved locally.';

  @override
  String get connectivityReconnecting => 'Reconnecting to network...';

  @override
  String get connectivityOnline => 'You\'re back online.';

  @override
  String get connectivitySyncing => 'Synchronizing pending changes...';

  @override
  String get noInternetError =>
      'No internet connection. Please check your connection and try again.';

  @override
  String get serverUnreachableError =>
      'Unable to reach the server. Please try again later.';

  @override
  String get requestTimeoutError =>
      'Unable to reach the server. Please try again later.';

  @override
  String get saveGuestBtn => 'Save Guest';

  @override
  String saveAllGuestsBtn(int count) {
    return 'Save All ($count)';
  }

  @override
  String get guestPhoneAlreadyExists =>
      'This phone number already exists in your directory.';

  @override
  String get guestNameRequired => 'Guest name is required';

  @override
  String get guestPhoneRequired => 'Guest phone is required';

  @override
  String guestsAddedWithDuplicates(int created, int duplicates) {
    return '$created guests added ($duplicates duplicates skipped)';
  }

  @override
  String get noGuestsToAdd =>
      'Please enter guest details or queue guests to save';

  @override
  String get guestNameHint => 'Guest Full Name';

  @override
  String get queuedGuestsCount => 'Queued Guests';

  @override
  String get changesSavedOffline =>
      'Changes saved locally and will sync when internet is available.';

  @override
  String get reconnectRequiredTitle => 'Session Verification Required';

  @override
  String get reconnectRequiredDesc =>
      'Your offline grace period has expired. Please connect to the internet to verify your account and continue.';

  @override
  String get retryVerification => 'Retry Verification';

  @override
  String get setupRequiredTitle => 'First-Time Setup Required';

  @override
  String get setupRequiredDesc =>
      'An internet connection is required to download your organization data before working offline.';

  @override
  String get retrySetup => 'Retry Setup';

  @override
  String get initialDownloadIncomplete =>
      'Initial download incomplete. Some data may be missing.';

  @override
  String get retryDownload => 'Retry Download';

  @override
  String actionRequiresInternet(String action) {
    return 'This action requires an internet connection: $action';
  }

  @override
  String get actionWifiSignInRequired => 'Wi-Fi requires sign-in';

  @override
  String get actionWifiSignInDesc =>
      'You are connected to a Wi-Fi network that requires sign-in. Please log in to the network to continue.';

  @override
  String get openSignInPage => 'Open Sign-In Page';

  @override
  String get promptOfflineTitle => 'Working Offline';

  @override
  String get promptOfflineDesc =>
      'You are currently offline. Do you want to save this change locally and sync later, or wait for an internet connection?';

  @override
  String get proceedOffline => 'Proceed Offline';

  @override
  String get waitForConnection => 'Wait for Connection';

  @override
  String get retryConnection => 'Check Connection';

  @override
  String get connectionChecking => 'Checking connection...';

  @override
  String get connectionStillOffline =>
      'Still offline. Please check your internet connection.';

  @override
  String get actionCreateEvent => 'Create Event';

  @override
  String get actionCreateVenue => 'Create Venue';

  @override
  String get actionCreateStaff => 'Add Staff Member';

  @override
  String get actionCreateTask => 'Create Task';

  @override
  String get actionCreateGuest => 'Add Guest';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionSendInvitations => 'Send Invitations';

  @override
  String get actionCopyFromEvent => 'Copy from Event';

  @override
  String get actionExportData => 'Export Data';

  @override
  String get actionChangePassword => 'Change Password';

  @override
  String get actionLogoutAll => 'Sign Out All Devices';

  @override
  String get actionDeleteAccount => 'Delete Account';

  @override
  String get actionResetPassword => 'Reset Password';

  @override
  String get actionManualSync => 'Manual Sync';

  @override
  String get actionBulkImport => 'Bulk Import';

  @override
  String get actionCompleteTask => 'Complete Task';

  @override
  String get actionReopenTask => 'Reopen Task';

  @override
  String get actionEditTask => 'Edit Task';

  @override
  String get actionChangeRsvp => 'Change RSVP';

  @override
  String get actionAssignTable => 'Assign Table';

  @override
  String get actionEditCompanions => 'Edit Companions';

  @override
  String get actionEditGuest => 'Edit Guest';

  @override
  String get actionGroupMembership => 'Group Membership';

  @override
  String get actionEditEvent => 'Edit Event';

  @override
  String get actionCheckInScan => 'Check-In Scan';

  @override
  String get connectivityCaptivePortal => 'Wi-Fi requires sign-in';

  @override
  String get connectivityBackendUnreachable =>
      'Server is unreachable. Changes are saved locally.';

  @override
  String get syncAndOfflineTitle => 'Sync & Offline Storage';

  @override
  String get syncStatusTitle => 'Sync Status';

  @override
  String get pendingOutboxChanges => 'Pending changes to sync';

  @override
  String get allChangesSynced => 'All changes are synced';

  @override
  String get syncNow => 'Sync Now';

  @override
  String lastSyncedAt(String time) {
    return 'Last synced $time';
  }

  @override
  String lastOnlineAt(String time) {
    return 'Last online $time';
  }

  @override
  String get databaseStorage => 'Local Database';

  @override
  String cachedRecords(int count) {
    return 'Cached records: $count';
  }

  @override
  String get importFromContacts => 'Import from Contacts';

  @override
  String get importFromVcf => 'Import from VCF File';

  @override
  String get importContactsTitle => 'Import Contacts';

  @override
  String get chooseImportMethod => 'Choose Import Method';

  @override
  String get phoneContactsDesc =>
      'Select contacts directly from your phone address book';

  @override
  String get vcfFileDesc => 'Import contacts from a vCard (.vcf) file';

  @override
  String get contactsPermissionRequired => 'Contacts Permission Required';

  @override
  String get contactsPermissionRequiredDesc =>
      'MARASEM needs permission to access your contacts to import them. Please enable contacts permission in your device settings.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get selectPhoneTitle => 'Select Phone Number';

  @override
  String get selectPhoneDesc =>
      'This contact has multiple phone numbers. Choose the number to import:';

  @override
  String get selectAll => 'Select All';

  @override
  String get validFilter => 'Valid';

  @override
  String get duplicatesFilter => 'Duplicates';

  @override
  String get invalidFilter => 'Invalid';

  @override
  String importSummary(int selected, int duplicates, int invalid) {
    return '$selected selected · $duplicates duplicates · $invalid invalid';
  }

  @override
  String importGuestsBtn(int count) {
    return 'Import $count Guests';
  }

  @override
  String importStaffBtn(int count) {
    return 'Import $count Staff';
  }

  @override
  String get duplicateBadge => 'Duplicate';

  @override
  String get missingInfoBadge => 'Missing Info';

  @override
  String get noContactsFound => 'No contacts found';

  @override
  String get noContactsFoundDesc =>
      'Try searching with a different name or number.';

  @override
  String get noVcfContactsFound => 'No contacts in file';

  @override
  String get noVcfContactsFoundDesc =>
      'The selected VCF file contains no valid contact entries.';

  @override
  String get importingContacts => 'Importing contacts...';

  @override
  String staffImportSuccess(int count) {
    return 'Successfully imported $count staff member(s)';
  }

  @override
  String guestsImportSuccess(int count) {
    return 'Successfully imported $count guest(s)';
  }

  @override
  String get calendarView => 'Calendar';

  @override
  String get listView => 'List';

  @override
  String get monthView => 'Month';

  @override
  String get dayView => 'Day';

  @override
  String get today => 'Today';

  @override
  String get allVenues => 'All Venues';

  @override
  String get noEventsOnDay => 'No events on this day';

  @override
  String get scheduleEventHere => 'Schedule Event';

  @override
  String get openDayTimeline => 'Open Day Timeline';

  @override
  String get createEventAtSlot => 'Create Event';

  @override
  String get slotConflictAlert => 'Venue is already booked at this time';

  @override
  String get rangeNotDownloaded => 'Offline: Range not downloaded';

  @override
  String get selectTimeSlot => 'Select an available time slot';

  @override
  String get dragToAdjustDuration => 'Tap duration chips to adjust slot time';

  @override
  String get calendarOverviewTitle => 'Calendar Overview';

  @override
  String get viewFullCalendar => 'View Calendar';

  @override
  String eventsCountThisMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events this month',
      one: '1 event this month',
      zero: 'No events this month',
    );
    return '$_temp0';
  }

  @override
  String get noUpcomingEventsScheduled => 'No upcoming events scheduled';

  @override
  String get tapFabToCreateEventOnDay =>
      'Use the action button below to create an event on this date';

  @override
  String monthStatusEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
      zero: 'No events',
    );
    return '$_temp0';
  }

  @override
  String monthStatusUpcoming(int count) {
    return '$count upcoming';
  }

  @override
  String monthStatusVenues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count venues',
      one: '1 venue',
      zero: 'No venues',
    );
    return '$_temp0';
  }

  @override
  String get filterUnread => 'Unread';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String unreadNotificationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread',
      one: '1 unread',
    );
    return '$_temp0';
  }

  @override
  String get markAllReadAction => 'Mark all read';

  @override
  String get noUnreadNotificationsTitle => 'All caught up!';

  @override
  String get noNotificationsTitle => 'No notifications yet';

  @override
  String get noUnreadNotificationsDesc =>
      'You have read all your notifications.';

  @override
  String get noNotificationsDesc =>
      'When events, staff assignments, or RSVPs occur, you will see them here.';

  @override
  String get dayToday => 'Today';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get dayOlder => 'Older';

  @override
  String get notificationStaffAssignedTitle => 'New Event Assignment';

  @override
  String get notificationEventUpdatedTitle => 'Event Details Updated';

  @override
  String get notificationEventCancelledTitle => 'Event Cancelled';

  @override
  String get notificationRsvpDigestTitle => 'RSVP Activity Digest';

  @override
  String notificationStaffAssignedBody(String eventTitle) {
    return 'You have been assigned to event: $eventTitle';
  }

  @override
  String notificationEventUpdatedBody(String eventTitle) {
    return 'Date, time, or venue updated for: $eventTitle';
  }

  @override
  String notificationEventCancelledWithReason(
    String eventTitle,
    String reason,
  ) {
    return 'Event $eventTitle was cancelled: $reason';
  }

  @override
  String notificationEventCancelledBody(String eventTitle) {
    return 'Event $eventTitle has been cancelled';
  }

  @override
  String notificationRsvpDigestBody(
    String eventTitle,
    int confirmed,
    int declined,
  ) {
    return '$confirmed confirmed, $declined declined for $eventTitle';
  }

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(int minutes) {
    return '${minutes}m ago';
  }

  @override
  String timeHoursAgo(int hours) {
    return '${hours}h ago';
  }

  @override
  String get timeYesterday => 'Yesterday';

  @override
  String get notificationPreferencesTitle => 'Notification Preferences';

  @override
  String get notificationPreferencesDesc =>
      'Choose which notifications you want to receive';

  @override
  String get prefEventsTitle => 'Events & Schedules';

  @override
  String get prefEventsDesc =>
      'Assignments, date updates, and cancellations (Critical)';

  @override
  String get prefGateTitle => 'Gate Check-in';

  @override
  String get prefGateDesc => 'Capacity warnings and operational alerts';

  @override
  String get prefGuestsTitle => 'Guest RSVPs';

  @override
  String get prefGuestsDesc =>
      'Periodic digest of guest confirmations and declines';

  @override
  String get prefSystemTitle => 'System Alerts';

  @override
  String get prefSystemDesc => 'Platform maintenance and workspace updates';

  @override
  String get prefCannotMute => 'Critical notifications cannot be muted';

  @override
  String get roleSupervisor => 'Supervisor';

  @override
  String get roleGateScanner => 'Gate Scanner';

  @override
  String get roleReception => 'Reception';

  @override
  String get roleUsher => 'Usher';

  @override
  String get supervisorDescription =>
      'Supervisors can create their own events, manage attendees, gates, and operational tasks';

  @override
  String get pendingScansWarningTitle => 'Pending Scans Alert';

  @override
  String pendingScansWarningDesc(int count) {
    return 'There are $count pending scans waiting to upload. Logging out now may cause data loss.';
  }

  @override
  String get undoCheckIn => 'Undo Check-In';

  @override
  String get ticketAlreadyScannedTitle => 'Ticket Already Scanned!';

  @override
  String scanGateInfo(String gate) {
    return 'Gate: $gate';
  }

  @override
  String scanStaffInfo(String staff) {
    return 'Staff: $staff';
  }

  @override
  String get staffTab => 'Staff';

  @override
  String get cantMakeIt => 'Can\'t make it';

  @override
  String get declineBlockedLiveTitle => 'Decline Blocked';

  @override
  String get declineBlockedLiveBody =>
      'The event is already live or finished. Please contact your organizer directly.';

  @override
  String get contactOrganizer => 'Contact Organizer';

  @override
  String get readinessChecklist => 'Readiness Checklist';

  @override
  String get cameraAccessReady => 'Camera Scanner Ready';

  @override
  String get cameraAccessPending => 'Camera Permission Required';

  @override
  String guestDataDownloaded(int count) {
    return '$count guests cached offline';
  }

  @override
  String tablesDataLoaded(int count) {
    return '$count tables loaded';
  }

  @override
  String get instructionsReadToggle => 'I have read shift instructions';

  @override
  String get scanningOpensAtStart => 'Scanning opens at event start';

  @override
  String get supervisorEarlyScan => 'Supervisor: Start Early Scan';

  @override
  String get arrivalRate15m => 'Arrivals (last 15m)';

  @override
  String get recentArrivals => 'Recent Arrivals';

  @override
  String get noRecentArrivals => 'No arrivals yet';

  @override
  String get summaryWrapUp => 'Event Wrap-Up Summary';

  @override
  String get totalArrived => 'Total Arrived';

  @override
  String get noShows => 'No-Shows';

  @override
  String get scansByMe => 'Scans by Me';

  @override
  String get tasksDone => 'Tasks Done';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabGuests => 'Guests';

  @override
  String get tabTasks => 'Tasks';

  @override
  String get tabTeam => 'Team';

  @override
  String get guestFilterAll => 'All';

  @override
  String get guestFilterArrived => 'Arrived';

  @override
  String get guestFilterNotArrived => 'Not Arrived';

  @override
  String get guestFilterConfirmed => 'Confirmed';

  @override
  String get myGate => 'My Gate';

  @override
  String get noAssignedTasks => 'No tasks assigned for this event';

  @override
  String get accessModePassName => 'Shared Entry Pass';

  @override
  String get accessModeInvitesName => 'Personal Invitations';

  @override
  String get passEntrySheetTitle => 'Event Pass Check-In';

  @override
  String passEnteredProgress(int entered, int quota) {
    return '$entered / $quota entered';
  }

  @override
  String passEnteredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people entered',
      one: '1 person entered',
      zero: '0 entered',
    );
    return '$_temp0';
  }

  @override
  String get passQuotaAlertTitle => 'Alert: Quota Reached';

  @override
  String passQuotaAlertBody(int entered, int quota) {
    return 'Entered headcount ($entered) has reached or exceeded quota ($quota). Confirm to admit anyway.';
  }

  @override
  String get passRevokedTitle => 'Pass Revoked';

  @override
  String get passRevokedBody => 'This pass is no longer valid for entry.';

  @override
  String get passReplacedTitle => 'Pass Replaced';

  @override
  String get passReplacedBody => 'Please use the latest rotated pass QR code.';

  @override
  String get passOutsideWindowWarning =>
      'Warning: Current time is outside the pass validity window.';

  @override
  String get partySizeLabel => 'Party Size';

  @override
  String get walkInsBtn => 'Walk-ins';

  @override
  String get selectPassTitle => 'Select Event Pass';

  @override
  String get noActivePassesAvailable =>
      'No active passes available for this event';

  @override
  String get confirmEntryBtn => 'Confirm Entry';

  @override
  String get confirmOverQuotaBtn => 'Admit Despite Quota';

  @override
  String passEntrySuccessMsg(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Checked in $count people',
      one: 'Checked in 1 person',
    );
    return '$_temp0';
  }

  @override
  String get passWrongEventError => 'This pass belongs to a different event';

  @override
  String get passNotFoundError => 'Event pass not found';

  @override
  String get passDefaultLabel => 'General Pass';

  @override
  String get actionDesignInvitation => 'Design Invitation';

  @override
  String get accessModeSectionTitle => 'How will you invite guests?';

  @override
  String get accessModePassSubtitle =>
      'One pass for the event—give it to the host to forward to their guests. No guest list or seating needed.';

  @override
  String get accessModePassBestFor => 'Great for weddings and family occasions';

  @override
  String get accessModeInvitesSubtitle =>
      'Add your guest list and we send each guest a personal card and QR on WhatsApp, with RSVP tracking and table seating.';

  @override
  String get accessModeInvitesBestFor =>
      'Great for conferences, corporate and formal events';

  @override
  String get switchModeWithGuestsTitle => 'Switch to Shared Entry Pass?';

  @override
  String get switchModeWithGuestsBody =>
      'Your guests and seating will be hidden, not deleted. Switch back to Personal Invitations anytime to restore them.';

  @override
  String get switchModeConfirmBtn => 'Switch method';

  @override
  String get wizardStepHostPassTitle => 'Host & Pass';

  @override
  String get wizardStepHostPassSubtitle =>
      'Add host contacts, configure pass quota, and design the invitation.';

  @override
  String get hostsSectionTitle => 'Event Hosts';

  @override
  String get addHostBtn => 'Add Host';

  @override
  String get pickHostFromContactsBtn => 'Pick from Contacts';

  @override
  String get hostNameLabel => 'Host Name';

  @override
  String get hostNotesLabel => 'Notes (optional)';

  @override
  String get passQuotaLabel => 'Soft Entry Quota';

  @override
  String get passQuotaUnlimitedHint => 'Leave blank for unlimited';

  @override
  String passQuotaAboveCapacityWarning(int quota, int capacity) {
    return 'Warning: Quota ($quota) exceeds venue capacity ($capacity)';
  }

  @override
  String get advancedPassSettingsTitle => 'Advanced Pass Settings';

  @override
  String get validityWindowLabel => 'Scanning Validity Window';

  @override
  String get validFromLabel => 'Valid From';

  @override
  String get validUntilLabel => 'Valid Until';

  @override
  String get separatePassPerHostLabel => 'Separate pass per host';

  @override
  String get separatePassPerHostDesc =>
      'Tracks entry headcounts separately per host';

  @override
  String get designInvitationCardTitle => 'Design the Invitation';

  @override
  String designInvitationCardConfigured(String template) {
    return 'Selected template: $template';
  }

  @override
  String get designInvitationCardUnconfigured =>
      'Choose template, palette colors, and invitation message';

  @override
  String get noHostAddedWarning =>
      'No host contact added yet to send the invitation card to.';

  @override
  String get sendCardToHostBtn => 'Send Card to Host';

  @override
  String get openPassTabBtn => 'Open Pass';

  @override
  String get personalInvitesSendingComingNext =>
      'Direct WhatsApp invitation sending coming next';

  @override
  String get invitationDesignerTitle => 'Invitation Designer';

  @override
  String get designerTabDesign => 'Design & Fields';

  @override
  String get designerTabMessage => 'Invitation Message';

  @override
  String get categoryLabel => 'Category';

  @override
  String get templateGalleryLabel => 'Templates';

  @override
  String get paletteLabel => 'Color Palette';

  @override
  String get fieldsSectionLabel => 'Card Details';

  @override
  String get sampleGuestPreviewLabel => 'Preview guest name';

  @override
  String get previewThrottleWarning =>
      'Too many preview requests — cooling down briefly...';

  @override
  String get messageLanguageLabel => 'Message Language';

  @override
  String get insertPlaceholderLabel => 'Insert Placeholder';

  @override
  String get liveMessagePreviewLabel => 'Live Message Preview';

  @override
  String get saveInvitationDesignBtn => 'Save Design';

  @override
  String get cardAlreadySentTitle => 'Invitation Already Sent';

  @override
  String get cardAlreadySentBody =>
      'An invitation card has already been sent. Save the updated design anyway?';

  @override
  String get didYouSendCardTitle => 'Did you send it?';

  @override
  String get didYouSendCardBody =>
      'Confirm if you completed sending the card to mark this pass as sent.';

  @override
  String get markAsSentBtn => 'Yes, Mark Sent';

  @override
  String get notSentYetBtn => 'Not Yet';

  @override
  String get passMarkedSentSuccess => 'Pass marked as sent';

  @override
  String get tabPass => 'Pass';

  @override
  String get invitationQuickAction => 'Invitation';

  @override
  String get editQuotaTitle => 'Edit Pass Quota';

  @override
  String get editValidityTitle => 'Edit Validity Window';

  @override
  String get rotatePassTitle => 'Rotate Pass QR?';

  @override
  String get rotatePassBody =>
      'The previous QR code will stop working immediately and a new QR will be issued.';

  @override
  String get rotatePassBtn => 'Rotate Pass';

  @override
  String get revokePassTitle => 'Revoke This Pass?';

  @override
  String get revokePassBody =>
      'No entries will be accepted on this pass once revoked.';

  @override
  String get revokePassBtn => 'Revoke Pass';

  @override
  String get entryStatsTitle => 'Live Entry Stats';

  @override
  String get last15MinRateLabel => 'Last 15 min';

  @override
  String get hourlyTimelineLabel => 'Hourly Entry Timeline';

  @override
  String get passActiveLabel => 'Active';

  @override
  String get passRevokedBadge => 'Revoked';

  @override
  String get passSentBadge => 'Sent';

  @override
  String get perPassBreakdownTitle => 'Entries by Pass';

  @override
  String get setupChecklistTitle => 'Event Setup Checklist';

  @override
  String get checklistCreateEvent => 'Create event';

  @override
  String get checklistAddHost => 'Add host';

  @override
  String get checklistDesignInvitation => 'Design invitation';

  @override
  String get checklistSendCard => 'Send card';

  @override
  String get placeholderEventTitle => 'Event title';

  @override
  String get placeholderGuestName => 'Guest name';

  @override
  String get placeholderDate => 'Date';

  @override
  String get placeholderTime => 'Time';

  @override
  String get placeholderVenueName => 'Venue';

  @override
  String get placeholderAddress => 'Address';

  @override
  String get placeholderLocationLink => 'Map link';

  @override
  String get placeholderHostNames => 'Host names';

  @override
  String get passRotatedSuccess =>
      'Pass QR rotated — previous code deactivated';

  @override
  String get passRevokedSuccess => 'Pass revoked permanently';

  @override
  String get fieldRequiredError => 'This field is required';

  @override
  String get offlineModeTitle => 'You are offline';

  @override
  String get offlineModeSubtitle =>
      'Connect to the internet to preview and save invitation card designs.';

  @override
  String get venueLocationMissingError =>
      'Venue map coordinates are not set yet — location link will be omitted.';

  @override
  String get yesLabel => 'Yes';

  @override
  String get sendInvitationsBtn => 'Send Invitations';

  @override
  String get sendInvitationsTitle => 'Send WhatsApp Invitations';

  @override
  String get sendInvitationsSubtitle =>
      'Queue personalized invitation templates for selected recipients.';

  @override
  String get sendFilterUnsent => 'Unsent';

  @override
  String get sendFilterFailed => 'Failed';

  @override
  String get sendFilterAll => 'All Pending';

  @override
  String sendInvitationsQueuedSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitations queued',
      one: '1 invitation queued',
      zero: 'No invitations queued',
    );
    return '$_temp0';
  }

  @override
  String get whatsappSandboxNotice =>
      'Placeholder Sandbox active — messages are simulated until WAAPI or WhatsApp Cloud API credentials are assigned.';

  @override
  String get waStatusNotSent => 'Not Sent';

  @override
  String get waStatusQueued => 'Queued';

  @override
  String get waStatusSent => 'Sent';

  @override
  String get waStatusDelivered => 'Delivered';

  @override
  String get waStatusFailed => 'Failed';

  @override
  String get resendInvitationBtn => 'Resend Invitation';

  @override
  String get sandboxTestingTitle => 'Sandbox Webhook Test';

  @override
  String get simulateAcceptBtn => 'Simulate Accept';

  @override
  String get simulateDeclineBtn => 'Simulate Decline';

  @override
  String get simulateDeliveredBtn => 'Simulate Delivered';

  @override
  String get whatsappDeliveryStatsTitle => 'Invitation Delivery Status';

  @override
  String get personalInvitesDispatchReady =>
      'Design your card and queue WhatsApp invitations (Sandbox mode ready for WAAPI)';

  @override
  String get tabInvitations => 'Invitations';

  @override
  String get waStatusRead => 'Read';

  @override
  String get rsvpAcceptedLabel => 'Accepted';

  @override
  String get rsvpDeclinedLabel => 'Declined';

  @override
  String get rsvpNoReplyLabel => 'No Reply';

  @override
  String get sendFilterNoReply => 'No Reply';

  @override
  String sendFilterSelected(int count) {
    return 'Selected ($count)';
  }

  @override
  String get readinessChecklistTitle => 'Messaging Readiness';

  @override
  String estimatedCompletionLabel(String duration) {
    return 'Estimated time: ~$duration';
  }

  @override
  String get sampleGuestCardPreviewTitle => 'Sample Invitation Preview';

  @override
  String get sendConsentLabel =>
      'I confirm recipients consented to receive WhatsApp invitations for this event.';

  @override
  String get sendConsentRequiredError =>
      'Please confirm recipient consent before sending or scheduling.';

  @override
  String get sendNowBtn => 'Send Now';

  @override
  String get scheduleSendBtn => 'Schedule';

  @override
  String get saveDraftCampaignBtn => 'Save for Later';

  @override
  String get campaignScheduledSuccess => 'Campaign scheduled successfully';

  @override
  String get campaignDraftSavedSuccess => 'Campaign saved as draft';

  @override
  String get openSendInvitationsBtn => 'Open Invitations Center';

  @override
  String get activeCampaignLabel => 'Campaign';

  @override
  String get campaignStatusSending => 'Sending';

  @override
  String get campaignStatusPaused => 'Paused';

  @override
  String get campaignStatusScheduled => 'Scheduled';

  @override
  String get campaignStatusDraft => 'Draft';

  @override
  String get campaignStatusCompleted => 'Completed';

  @override
  String get campaignStatusCancelled => 'Cancelled';

  @override
  String get campaignStatusFailed => 'Failed';

  @override
  String get pauseCampaignBtn => 'Pause';

  @override
  String get resumeCampaignBtn => 'Resume';

  @override
  String get cancelCampaignBtn => 'Cancel';

  @override
  String get cancelCampaignConfirmBody =>
      'Pending queued invitations will be cancelled and reverted to Not Sent.';

  @override
  String retryFailedBulkBtn(int count) {
    return 'Retry Failed ($count)';
  }

  @override
  String resendNoReplyBulkBtn(int count) {
    return 'Resend No Reply ($count)';
  }

  @override
  String get shareManuallyBtn => 'Share Manually';

  @override
  String get viewGuestCardBtn => 'View Card';

  @override
  String guestCardTitle(String name) {
    return '$name\'s Card';
  }

  @override
  String get invitationsCenterEmpty => 'No guests match this filter.';

  @override
  String get launchCampaignBtn => 'Prepare & Send';

  @override
  String get declinedGuestAlertTitle => 'Guest Declined';

  @override
  String declinedGuestAlertBody(String name) {
    return '$name previously declined this invitation. Confirm entry anyway?';
  }

  @override
  String get confirmDeclinedEntryBtn => 'Confirm Entry';

  @override
  String tableBadgeLabel(String table) {
    return 'Table $table';
  }

  @override
  String get statSent => 'Sent';

  @override
  String get checklistAddGuests => 'Add guests';

  @override
  String get checklistAssignSeating => 'Assign seating';

  @override
  String get checklistSendInvites => 'Send invitations';

  @override
  String get deliveryTimelineTitle => 'WhatsApp Delivery Timeline';

  @override
  String get deliveredAtLabel => 'Delivered at';

  @override
  String get readAtLabel => 'Read at';

  @override
  String get failedAtLabel => 'Failed at';

  @override
  String get rsvpSourceLabel => 'RSVP Source';

  @override
  String get rsvpSourceWhatsapp => 'WhatsApp';

  @override
  String get rsvpSourceManual => 'Manual';

  @override
  String get rsvpSourcePublicLink => 'Invitation Link';

  @override
  String get doNotMessageLabel => 'Do not message via WhatsApp';

  @override
  String get doNotMessageSubtitle =>
      'Exclude this guest from WhatsApp invitations and reminders';

  @override
  String get optedOutBadge => 'Opted Out';

  @override
  String get campaignKindInitial => 'Initial Invite';

  @override
  String get campaignKindNoReply => 'No-Reply Reminder';

  @override
  String get campaignKindDayBefore => 'Day-Before Reminder';

  @override
  String quietHoursNotice(String window) {
    return 'Outside send window ($window). Messages will be scheduled for morning.';
  }

  @override
  String dailyCapNotice(int remaining, int cap) {
    return 'Daily quota: $remaining of $cap remaining today. Overflow auto-schedules tomorrow.';
  }

  @override
  String optedOutExcludedNote(int count) {
    return '$count opted-out guests excluded automatically.';
  }

  @override
  String estimatedCostLabel(String cost) {
    return 'Est. messaging cost: $cost';
  }

  @override
  String get wizardVenueDefaultPreviousBadge => 'From previous event';

  @override
  String staffImportBatchLimitError(int maxCount) {
    return 'You can import up to $maxCount staff accounts at a time.';
  }

  @override
  String get sendPassToRecipientWhatsAppBtn => 'WhatsApp Guest / Host';

  @override
  String sendViaWhatsAppToHostBtn(String hostName) {
    return 'WhatsApp $hostName';
  }

  @override
  String get pickWhatsAppRecipientTitle => 'Send via WhatsApp';

  @override
  String get pickWhatsAppRecipientSubtitle =>
      'Choose a host, saved guest, or enter a number';

  @override
  String get whatsappDirectTextNotice =>
      'Opens WhatsApp chat with event details. Use Share Card above to attach the QR image.';

  @override
  String get customRecipientPhoneLabel => 'Or enter phone number';

  @override
  String get sendWhatsAppNowBtn => 'Open WhatsApp';

  @override
  String get directoryGuestsSectionTitle => 'Saved Guests';

  @override
  String get dangerZoneSectionTitle => 'Danger zone';

  @override
  String get deleteMyAccountTitle => 'Delete my account';

  @override
  String get deleteMyAccountSubtitle =>
      'Permanently delete workspace and all data';

  @override
  String get deleteAccountScreenTitle => 'Delete account';

  @override
  String get deleteAccountWarningTitle =>
      'This will delete your entire workspace';

  @override
  String deleteAccountWarningBody(int graceDays) {
    return 'All sessions will be signed out immediately. Your workspace will be disabled and permanently deleted after $graceDays days unless you cancel by logging in.';
  }

  @override
  String get deleteAccountImmediateWarningBody =>
      'All sessions will be signed out immediately and your workspace will be permanently deleted right away. This cannot be undone.';

  @override
  String get deleteAccountImpactTitle => 'What will be permanently deleted';

  @override
  String deleteCountEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
      zero: 'No events',
    );
    return '$_temp0';
  }

  @override
  String deleteCountGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved guests',
      one: '1 saved guest',
      zero: 'No saved guests',
    );
    return '$_temp0';
  }

  @override
  String deleteCountInvitations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count event invitations',
      one: '1 event invitation',
      zero: 'No event invitations',
    );
    return '$_temp0';
  }

  @override
  String deleteCountVenues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count venues',
      one: '1 venue',
      zero: 'No venues',
    );
    return '$_temp0';
  }

  @override
  String deleteCountStaff(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count staff accounts',
      one: '1 staff account',
      zero: 'No staff accounts',
    );
    return '$_temp0';
  }

  @override
  String deleteCountCheckIns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count check-in logs',
      one: '1 check-in log',
      zero: 'No check-in logs',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccountLiveEventBlocker =>
      'A live event is currently in progress. End the live event before deleting your account.';

  @override
  String get exportGuestsCsvFirstBtn => 'Export guests CSV first';

  @override
  String get exportGuestsCsvDone => 'Guests list exported';

  @override
  String get deleteAccountVerifyIdentityTitle => 'Verify your identity';

  @override
  String get deleteAccountPasswordLabel => 'Current password';

  @override
  String get deleteAccountGoogleVerifyBtn => 'Verify with Google';

  @override
  String get deleteAccountGoogleVerified => 'Google account verified';

  @override
  String deleteAccountConfirmWordPrompt(String word) {
    return 'Type $word to confirm';
  }

  @override
  String get deleteAccountConfirmWordValue => 'DELETE';

  @override
  String get deleteAccountUnderstandCheckbox =>
      'I understand my workspace and all data will be permanently deleted.';

  @override
  String get deleteAccountSubmitBtn => 'Delete my account';

  @override
  String get deleteAccountConfirmDialogTitle => 'Confirm workspace deletion';

  @override
  String get deleteAccountConfirmDialogBody =>
      'All active owner and staff sessions will end immediately. Continue?';

  @override
  String get deleteAccountSuccessSnack => 'Account scheduled for deletion';

  @override
  String get pendingDeletionScreenTitle => 'Deletion Scheduled';

  @override
  String get pendingDeletionHeadline =>
      'Your workspace is scheduled for deletion';

  @override
  String pendingDeletionScheduledDate(String date) {
    return 'Permanent deletion date: $date';
  }

  @override
  String get pendingDeletionDescription =>
      'Verify your identity to cancel the deletion request and restore access to your workspace.';

  @override
  String get cancelDeletionRestoreBtn => 'Cancel deletion & restore workspace';

  @override
  String get cancelDeletionGoogleBtn => 'Cancel deletion with Google';

  @override
  String get backToLoginBtn => 'Back to sign in';

  @override
  String get workspaceUnavailableMessage =>
      'This workspace is currently unavailable. Please contact your organizer.';

  @override
  String get deletionCancelledSuccess =>
      'Workspace deletion cancelled. Welcome back!';
}
