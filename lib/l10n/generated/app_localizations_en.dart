// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Real Estate App';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonClose => 'Close';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonSubmit => 'Submit';

  @override
  String get commonDone => 'Done';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonBack => 'Back';

  @override
  String get commonNext => 'Next';

  @override
  String get commonSeeAll => 'See All';

  @override
  String get commonViewAll => 'View All';

  @override
  String get commonError => 'Something went wrong';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonEgp => 'EGP';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get navChat => 'Chats';

  @override
  String get navProfile => 'Profile';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get homeGreeting => 'Find your dream home';

  @override
  String get homeCategories => 'Categories';

  @override
  String get homeHeroTitle => 'Find a place to call home';

  @override
  String get homeHeroSubtitle =>
      'A home that fits your life is just a search away.';

  @override
  String get homeSearchHint => 'Search address, city, or property...';

  @override
  String get homeFeaturedEstates => 'Featured Estates';

  @override
  String get homeExploreNearby => 'Explore Nearby Estates';

  @override
  String get homeTopAgents => 'Top Estate Agents';

  @override
  String get homeTopLocations => 'Popular Locations';

  @override
  String get homeLocationDisabledTitle => 'Location is turned off';

  @override
  String get homeLocationDisabledMessage =>
      'Enable location services to discover properties near you.';

  @override
  String get homeEnableLocation => 'Enable location';

  @override
  String get homeNoFeatured => 'No featured estates available right now.';

  @override
  String get homeNoNearby => 'No estates found near your current location.';

  @override
  String get homeNoAgents => 'No estate agents found.';

  @override
  String get homeLoading => 'Loading properties...';

  @override
  String get homeLoadError => 'Failed to load home properties.';

  @override
  String get searchTitle => 'Search properties';

  @override
  String get searchHint => 'Search estates...';

  @override
  String get searchInitialTitle => 'Find your next home';

  @override
  String get searchInitialHint =>
      'Search by keyword or use filters to explore available properties.';

  @override
  String get searchAiTitle => 'AI-powered search';

  @override
  String get searchAiHint =>
      'AI search understands everyday phrases. Try “2 bedrooms near Giza”.';

  @override
  String get searchVoiceSearch => 'Voice search';

  @override
  String get searchFilters => 'Filters';

  @override
  String get searchApplyFilters => 'Apply filters';

  @override
  String get searchClearFilters => 'Clear filters';

  @override
  String get searchPriceRange => 'Price range (EGP)';

  @override
  String get searchMinPrice => 'Minimum';

  @override
  String get searchMaxPrice => 'Maximum';

  @override
  String get searchBedrooms => 'Bedrooms';

  @override
  String get searchBathrooms => 'Bathrooms';

  @override
  String get searchFurnished => 'Furnished properties only';

  @override
  String get searchAny => 'Any';

  @override
  String get searchPropertyType => 'Property type';

  @override
  String get searchListingType => 'Listing type';

  @override
  String get searchForSale => 'For Sale';

  @override
  String get searchForRent => 'For Rent';

  @override
  String get searchNoResults => 'No estates found';

  @override
  String get searchNoResultsHint =>
      'Try adjusting your search terms or filters.';

  @override
  String get searchViewOnMap => 'View on map';

  @override
  String get listingsAllTitle => 'All Estates';

  @override
  String get listingsFeaturedTitle => 'Featured Estates';

  @override
  String get listingsCategoryTitle => 'Category Estates';

  @override
  String get listingsNearbyTitle => 'Nearby Estates';

  @override
  String get listingsEmpty => 'No properties found.';

  @override
  String get listingsResultsTitle => 'Homes to explore';

  @override
  String listingsResultsCount(int count) {
    return '$count properties selected for you';
  }

  @override
  String get listingsCategoryEmpty => 'No estates found for this category.';

  @override
  String get listingsLoading => 'Loading properties...';

  @override
  String get detailsTitle => 'Property Details';

  @override
  String detailsPricePer(String price, String period) {
    return 'EGP $price / $period';
  }

  @override
  String detailsPriceTotal(String price) {
    return 'EGP $price';
  }

  @override
  String get detailsOverview => 'Overview';

  @override
  String get detailsBedroomsLabel => 'Bedrooms';

  @override
  String get detailsBathroomsLabel => 'Bathrooms';

  @override
  String get detailsAreaLabel => 'Total area';

  @override
  String get detailsInteriorLabel => 'Interior';

  @override
  String detailsBedrooms(int count) {
    return '$count Beds';
  }

  @override
  String detailsBathrooms(int count) {
    return '$count Baths';
  }

  @override
  String detailsArea(String count) {
    return '$count sqm';
  }

  @override
  String get detailsFurnished => 'Furnished';

  @override
  String get detailsUnfurnished => 'Unfurnished';

  @override
  String get detailsAmenities => 'Amenities';

  @override
  String get detailsNoAmenities => 'No specific amenities listed.';

  @override
  String get detailsDescription => 'Description';

  @override
  String get detailsReadMore => 'Read more';

  @override
  String get detailsShowLess => 'Show less';

  @override
  String get detailsLocation => 'Location';

  @override
  String get detailsViewFullMap => 'View Full Map';

  @override
  String get detailsListingAgent => 'Listing Agent';

  @override
  String get detailsContactAgent => 'Contact Agent';

  @override
  String get detailsReviews => 'Reviews';

  @override
  String get detailsWriteReview => 'Write a Review';

  @override
  String get detailsExperiencePrompt => 'How was your experience?';

  @override
  String get detailsEditReview => 'Edit Your Review';

  @override
  String get detailsSubmitReview => 'Submit Review';

  @override
  String get detailsUpdateReview => 'Update Review';

  @override
  String detailsRatingSemantics(int rating) {
    return 'Rating: $rating out of 5';
  }

  @override
  String detailsStarRatingTooltip(int rating) {
    return 'Select a $rating-star rating';
  }

  @override
  String get detailsYourRating => 'Your Rating';

  @override
  String get detailsReviewCommentHint => 'Share details about this property...';

  @override
  String get detailsNoReviews => 'No reviews yet. Be the first to review!';

  @override
  String get detailsReviewSuccess =>
      'Your review has been submitted successfully.';

  @override
  String get detailsReviewError => 'Failed to submit review.';

  @override
  String get mapExploreTitle => 'Explore on Map';

  @override
  String get mapSearchTitle => 'Search Map';

  @override
  String get mapLoading => 'Loading properties on map...';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get mapFitAll => 'Fit all properties';

  @override
  String get mapMyLocation => 'My location';

  @override
  String get mapNoValidCoordsTitle =>
      'No properties with valid coordinates found.';

  @override
  String get mapNoValidCoordsMessage =>
      'The selected properties do not have geographic coordinates available to pin on the map.';

  @override
  String get mapLoadAllButton => 'Load All Properties';

  @override
  String get mapLoadError => 'Failed to load properties on the map.';

  @override
  String get mapClosePreview => 'Close preview';

  @override
  String get mapServicesDisabled =>
      'Location services are disabled on this device.';

  @override
  String get mapPermissionRequired =>
      'Location permission is required to center on your position.';

  @override
  String get mapLocationError => 'Could not determine location.';

  @override
  String mapLocationFailure(String error) {
    return 'Could not determine location: $error';
  }

  @override
  String get mapViewDetails => 'View details';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesEmpty => 'You have not saved any properties yet.';

  @override
  String get favoritesUnavailableNotice =>
      'Some saved properties are no longer available.';

  @override
  String get favoritesSignInPrompt =>
      'Sign in to view and save your favorite properties.';

  @override
  String get favoritesSignInButton => 'Sign in';

  @override
  String get favoritesLoadError => 'Favorites could not be loaded.';

  @override
  String get profileTitle => 'Your profile';

  @override
  String get profileEditTitle => 'Edit profile';

  @override
  String get profileEditSubtitle => 'Update your name, phone, and photo';

  @override
  String get profileSettingsTitle => 'Settings';

  @override
  String get profileSettingsSubtitle => 'Account security and app preferences';

  @override
  String get profileHelpTitle => 'Help & support';

  @override
  String get profileHelpSubtitle => 'Browse frequently asked questions';

  @override
  String get profileSignOutTitle => 'Sign out';

  @override
  String get profileSignOutSubtitle =>
      'Sign out of this account on this device';

  @override
  String get profileSignOutConfirmTitle => 'Sign out';

  @override
  String get profileSignOutConfirmMessage =>
      'Are you sure you want to sign out?';

  @override
  String get profileFavoritesSubtitle => 'Properties you have saved';

  @override
  String get profileMessagesSubtitle => 'Continue your conversations';

  @override
  String get profileEmailVerified => 'Email verified';

  @override
  String get profileEmailNotVerified => 'Email not verified';

  @override
  String get profileSignInPrompt => 'Sign in to view your profile';

  @override
  String get profileSignInSubtitle =>
      'Your saved properties and account details will be here.';

  @override
  String get profileSignOutDialogTitle => 'Sign out?';

  @override
  String get profileSignOutDialogContent =>
      'You can sign back in at any time to access your account.';

  @override
  String get profileLoadError => 'Your profile could not be loaded.';

  @override
  String get profileSectionAccount => 'YOUR ACCOUNT';

  @override
  String get profileSectionPreferences => 'PREFERENCES & SUPPORT';

  @override
  String get profileSectionSignOut => 'ACCOUNT';

  @override
  String get supportSection => 'SUPPORT';

  @override
  String get chatEmptyTitle => 'No conversations yet';

  @override
  String get chatEmptyMessage =>
      'Start a conversation with an agent from a property.';

  @override
  String get chatAuthRequired => 'Sign in to view your conversations.';

  @override
  String get chatInquiry => 'Property inquiry';

  @override
  String get chatAgentLabel => 'Agent';

  @override
  String get chatCustomerLabel => 'Customer';

  @override
  String get chatLoadError => 'Could not load conversations. Please try again.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAccountSection => 'ACCOUNT & SECURITY';

  @override
  String get settingsResetPassword => 'Reset password';

  @override
  String get settingsResetPasswordSubtitle => 'Send a password reset link';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsAppearanceSubtitle => 'Choose your preferred theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSubtitle => 'Choose between Arabic and English';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageAr => 'Arabic';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotificationsSubtitle =>
      'Notification preferences are not available yet.';

  @override
  String get settingsAddProperty => 'Add New Property';

  @override
  String get settingsAddPropertySubtitle =>
      'List a new estate in English and Arabic';

  @override
  String get addPropertyTitle => 'Add New Property';

  @override
  String get addPropertySubtitle =>
      'Enter property details in English and Arabic';

  @override
  String get addPropertyTitleEn => 'Title (English)';

  @override
  String get addPropertyTitleAr => 'Title (Arabic)';

  @override
  String get addPropertyDescEn => 'Description (English)';

  @override
  String get addPropertyDescAr => 'Description (Arabic)';

  @override
  String get addPropertyAddressEn => 'Address (English)';

  @override
  String get addPropertyAddressAr => 'Address (Arabic)';

  @override
  String get addPropertyCityEn => 'City (English)';

  @override
  String get addPropertyCityAr => 'City (Arabic)';

  @override
  String get addPropertyPrice => 'Price (EGP)';

  @override
  String get addPropertyPricePeriod => 'Price Period (e.g. monthly, total)';

  @override
  String get addPropertyCategory => 'Category';

  @override
  String get addPropertyListingType => 'Listing Type';

  @override
  String get addPropertyBedrooms => 'Bedrooms';

  @override
  String get addPropertyBathrooms => 'Bathrooms';

  @override
  String get addPropertyArea => 'Area (sqm)';

  @override
  String get addPropertyFurnished => 'Furnished';

  @override
  String get addPropertyCoverImage => 'Cover Image URL';

  @override
  String get addPropertySubmit => 'Publish Listing';

  @override
  String get addPropertySuccess => 'Property published successfully!';

  @override
  String get addPropertyError =>
      'Failed to publish property. Please check required fields.';

  @override
  String get addPropertyValidationRequired => 'This field is required';

  @override
  String get addPropertyValidationNumber => 'Please enter a valid number';

  @override
  String get authWelcome => 'Welcome';

  @override
  String get authWelcomeSubtitle => 'Find and manage properties with ease';

  @override
  String get authSignIn => 'Sign In';

  @override
  String get authSignUp => 'Sign Up';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authFullNameLabel => 'Full Name';

  @override
  String get authPhoneLabel => 'Phone Number';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authSendResetLink => 'Send reset link';

  @override
  String get authOtpTitle => 'Verification';

  @override
  String get authOtpSubtitle => 'Enter the 4-digit code sent to your email';

  @override
  String get authVerify => 'Verify';

  @override
  String get authResendOtp => 'Resend code';

  @override
  String get authOrContinue => 'Or continue with';

  @override
  String get authDontHaveAccount => 'Don\'t have an account? Sign Up';

  @override
  String get authAlreadyHaveAccount => 'Already have an account? Sign In';

  @override
  String get authEmailRequired => 'Please enter your email';

  @override
  String get authEmailInvalid => 'Please enter a valid email address';

  @override
  String get authPasswordRequired => 'Please enter your password';

  @override
  String get authPasswordTooShort => 'Password must be at least 6 characters';

  @override
  String get authContinueWithEmail => 'Continue with Email';

  @override
  String get authForgotPasswordLink => 'Forgot password?';

  @override
  String get authDontHaveAccountShort => 'Don\'t have an account? ';

  @override
  String get authAlreadyHaveAccountShort => 'Already have an account? ';

  @override
  String get authSignInLink => 'Sign In';

  @override
  String get authRegisterLink => 'Register';

  @override
  String get authLoginTitle => 'Let\'s Sign In';

  @override
  String get authLoginSubtitle => 'Welcome back! Sign in to continue.';

  @override
  String get authRegisterTitle => 'Create your account';

  @override
  String get authRegisterSubtitle => 'Join us to find your dream property.';

  @override
  String get authLoginButton => 'Login';

  @override
  String get authRegisterButton => 'Register';

  @override
  String get authPasswordRequiredField => 'Password is required';

  @override
  String get authTermsOfService =>
      'By tapping Register, you agree to our Terms of Service & Privacy Policy.';

  @override
  String get authFacebookLogin => 'Facebook Login';

  @override
  String get authFacebookLoginMessage =>
      'Facebook Login requires configuring the Facebook App ID in Firebase Console.';

  @override
  String get authFacebookDialogOk => 'OK';

  @override
  String get authReadyTo => 'Ready to ';

  @override
  String get authExplore => 'explore?';

  @override
  String get authExploreSubtitle =>
      'Find your dream house easily and experience the comfort of your future home.';

  @override
  String get authForgotPasswordSubtitle =>
      'Enter your registered email address and we will send you a link to reset your password.';

  @override
  String get authPasswordResetSent =>
      'Password reset link sent! Check your inbox and spam folder.';

  @override
  String get authResendLink => 'Resend Link';

  @override
  String get authOtpEnterAllDigits => 'Please enter all 4 digits';

  @override
  String get authOtpDispatched =>
      'A new verification code has been dispatched.';

  @override
  String get authOtpResendIn => 'Resend code in';

  @override
  String get editProfileTitle => 'Edit profile';

  @override
  String get editProfileIntro =>
      'Keep your details up to date so agents can reach you.';

  @override
  String get editProfileSection => 'Personal information';

  @override
  String get editProfileFullName => 'Full name';

  @override
  String get editProfileEmail => 'Email address';

  @override
  String get editProfileEmailHelper =>
      'Email changes require account verification and are not available here.';

  @override
  String get editProfilePhone => 'Phone number';

  @override
  String get editProfileNameRequired => 'Enter your name';

  @override
  String get editProfileSaveChanges => 'Save changes';

  @override
  String get editProfileChangePhoto => 'Change profile photo';

  @override
  String get editProfileTryAgain => 'Try again';

  @override
  String get editProfileLoadError => 'Profile details could not be loaded.';

  @override
  String get mapRefresh => 'Refresh';

  @override
  String get mapLoadAllProperties => 'Load All Properties';

  @override
  String get agentDetailsTitle => 'Agent Details';

  @override
  String get agentDetailsTryAgain => 'Try again';

  @override
  String get agentDetailsPropertiesError => 'Properties could not be loaded.';

  @override
  String get agentDetailsNoProperties =>
      'This agent has no published properties yet.';

  @override
  String get agentDetailsPropertiesTitle => 'Agent\'s Properties';

  @override
  String get agentDetailsPhone => 'Phone';

  @override
  String get agentDetailsEmail => 'Email';

  @override
  String get agentDetailsBio => 'Bio';

  @override
  String get agentDetailsPublishedEstates => 'Published estates';

  @override
  String get agentReviewSummary => 'Client rating';

  @override
  String get agentVerifiedLabel => 'Verified agent';

  @override
  String agentReviewCount(int count) {
    return '$count reviews';
  }

  @override
  String agentExperienceYears(int count) {
    return '$count years experience';
  }

  @override
  String get searchFilterPriceError =>
      'Minimum price must not exceed maximum price.';

  @override
  String get searchFilterInvalidPrice => 'Enter a valid price';

  @override
  String get searchFilterInvalidNumber => 'Enter a whole number';

  @override
  String get chatNoMessages => 'No messages yet. Start the conversation.';

  @override
  String get chatMessageHint => 'Write a message...';

  @override
  String get chatSignInToSend => 'Sign in to send a message';

  @override
  String get chatSendTooltip => 'Send message';

  @override
  String get chatSentMessageSemantics => 'Sent message';

  @override
  String get chatReceivedMessageSemantics => 'Received message';

  @override
  String get galleryViewAll => 'View all photos';

  @override
  String get galleryEmpty => 'No photos available';

  @override
  String get galleryImageLoadError => 'This photo could not be loaded.';

  @override
  String get onboarding1Title => 'Welcome to Real Estate App';

  @override
  String get onboarding1Subtitle => 'Discover your dream home with ease';

  @override
  String get onboarding2Title => 'Smart Search & Filters';

  @override
  String get onboarding2Subtitle => 'Find properties that match your criteria';

  @override
  String get onboarding3Title => 'Connect with Agents';

  @override
  String get onboarding3Subtitle => 'Chat directly with verified agents';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get faqTitle => 'Frequently Asked Questions';

  @override
  String get faqSearchHint => 'Search questions...';

  @override
  String get faqNoResults => 'No questions found matching your search.';

  @override
  String get faqExpand => 'Expand';

  @override
  String get faqCollapse => 'Collapse';

  @override
  String get commonOr => 'Or';

  @override
  String get commonBullet => ' • ';

  @override
  String get commonTermsAndPrivacy => 'Terms of Service & Privacy Policy';

  @override
  String get offlineNotice =>
      'No internet connection. Some features may be unavailable.';

  @override
  String get offlineTitle => 'You are offline';

  @override
  String get offlineDescription =>
      'Connect to the internet to continue using the app.';

  @override
  String get connectionChecking => 'Checking connection';

  @override
  String get connectionCheckingDescription =>
      'Please wait while we check your internet connection.';

  @override
  String get bookingTitle => 'Book a Visit';

  @override
  String get bookingSuccess => 'Visit booked successfully!';

  @override
  String get bookingDuplicateError =>
      'You already have an active booking for this property.';

  @override
  String get bookingError => 'Booking failed.';

  @override
  String get bookingCustomerSection => 'Your Details';

  @override
  String get bookingCustomerName => 'Full Name';

  @override
  String get bookingFieldRequired => 'Required';

  @override
  String get bookingCustomerEmail => 'Email';

  @override
  String get bookingEmailInvalid => 'Enter a valid email';

  @override
  String get bookingCustomerPhone => 'Phone Number';

  @override
  String get bookingPhoneInvalid => 'Enter a valid phone number';

  @override
  String get bookingScheduleSection => 'Visit Schedule';

  @override
  String get bookingDateLabel => 'Visit Date';

  @override
  String get bookingTimeSlotLabel => 'Time Slot';

  @override
  String get bookingNotesLabel => 'Additional Notes (optional)';

  @override
  String get bookingNotesHint =>
      'Any special requests or questions for the agent...';

  @override
  String get bookingSubmit => 'Confirm Booking';

  @override
  String get myBookingsTitle => 'My Bookings';

  @override
  String get bookingHistorySummary =>
      'Keep your property visits and requests in one place.';

  @override
  String bookingHistoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
      zero: 'No visits',
    );
    return '$_temp0';
  }

  @override
  String get myBookingsEmpty => 'No bookings yet.';

  @override
  String get myBookingsSubtitle =>
      'Book a visit to any property to get started.';

  @override
  String get bookingDetailsTitle => 'Booking Details';

  @override
  String get bookingStatusLabel => 'Status';

  @override
  String get bookingStatusPending => 'Pending';

  @override
  String get bookingStatusConfirmed => 'Confirmed';

  @override
  String get bookingStatusCancelled => 'Cancelled';

  @override
  String get bookingStatusRejected => 'Rejected';

  @override
  String get bookingStatusCompleted => 'Completed';

  @override
  String get bookingPropertySnapshot => 'Property';

  @override
  String get bookingCancelTitle => 'Cancel Booking?';

  @override
  String get bookingCancelConfirm =>
      'Are you sure you want to cancel this booking? This action cannot be undone.';

  @override
  String get bookingCancelButton => 'Cancel Booking';

  @override
  String get bookingCancelSuccess => 'Booking cancelled.';

  @override
  String get detailsBookVisit => 'Book a Visit';

  @override
  String get detailsBookVisitLoginPrompt => 'Please sign in to book a visit.';

  @override
  String get detailsEstateUnavailable =>
      'This property is currently unavailable for booking.';

  @override
  String get profileMyBookingsSubtitle => 'View and manage your tour requests';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsRecentActivity => 'Recent activity';

  @override
  String notificationsUnreadSummary(int count) {
    return '$count unread';
  }

  @override
  String get notificationsEmpty => 'No notifications yet.';

  @override
  String get notificationsEmptyDescription =>
      'You\'re all caught up. New property updates will appear here.';

  @override
  String get notificationsJustNow => 'Just now';

  @override
  String notificationsMinutesAgo(Object count) {
    return '${count}m ago';
  }

  @override
  String notificationsHoursAgo(Object count) {
    return '${count}h ago';
  }

  @override
  String get notificationsYesterday => 'Yesterday';

  @override
  String notificationsDaysAgo(Object count) {
    return '${count}d ago';
  }

  @override
  String get profileNotificationsSubtitle => 'View your activity and updates';

  @override
  String get profileYourProperties => 'Your Properties';

  @override
  String get profileYourPropertiesSubtitle =>
      'View and manage your listed properties';

  @override
  String get myPropertiesTitle => 'Your Properties';

  @override
  String get myPropertiesEmpty => 'No properties listed yet.';

  @override
  String get myPropertiesEmptySubtitle =>
      'Publish your first property to reach thousands of buyers.';

  @override
  String get myPropertiesAddNew => 'Add New Property';

  @override
  String get myPropertiesDeleteTitle => 'Delete Property?';

  @override
  String get myPropertiesDeleteMessage =>
      'Are you sure you want to permanently delete this property listing? This action cannot be undone.';

  @override
  String get myPropertiesDeleteButton => 'Delete';

  @override
  String get myPropertiesDeleteSuccess => 'Property deleted successfully.';

  @override
  String get myPropertiesDeleteError =>
      'Failed to delete property. Please try again.';

  @override
  String get myPropertiesStatusPending => 'Pending Review';

  @override
  String get myPropertiesStatusApproved => 'Approved';

  @override
  String get myPropertiesStatusActive => 'Active';

  @override
  String get myPropertiesStatusRejected => 'Rejected';

  @override
  String get myPropertiesPickImages => 'Select Images';

  @override
  String get myPropertiesCoverImageTag => 'Cover';

  @override
  String get myPropertiesSetAsCover => 'Set as cover';

  @override
  String get myPropertiesRemoveImage => 'Remove image';

  @override
  String get myPropertiesUploadProgress => 'Uploading property...';

  @override
  String get myPropertiesMinImagesError =>
      'Please select at least one property image.';

  @override
  String get myPropertiesSelectLocation => 'Pick location on map';

  @override
  String get myPropertiesLocationPicked => 'Coordinates selected';

  @override
  String get myPropertiesLocationRequired => 'Property location is required';

  @override
  String get propertyLocationPickerTitle => 'Select property location';

  @override
  String get propertyLocationPickerHint =>
      'Tap the map or move it and select its center.';

  @override
  String get propertyLocationSelectMapCenter => 'Select map center';

  @override
  String get propertyLocationSelectionReady =>
      'Location selected. Confirm to use it for this property.';

  @override
  String get propertyLocationAddressUnavailable =>
      'Address lookup is unavailable; the selected map location will still be saved.';

  @override
  String get propertyLocationConfirm => 'Confirm location';

  @override
  String get propertyMapLoadingError =>
      'Map tiles are unavailable. Check your connection or retry.';

  @override
  String get propertyMapRetry => 'Retry map';

  @override
  String get chatDeleteConversation => 'Delete conversation';

  @override
  String get chatDeleteConversationConfirm =>
      'Are you sure you want to remove this conversation from your chat list?';

  @override
  String get chatDeleteConversationButton => 'Delete';

  @override
  String get chatConversationDeleted => 'Conversation removed';

  @override
  String get chatDeleteMessage => 'Delete message';

  @override
  String get chatDeleteMessageForMe => 'Delete for me';

  @override
  String get chatDeleteMessageForMeConfirm =>
      'Remove this message from your view?';

  @override
  String get chatDeleteForEveryoneNotAllowed =>
      'Messages cannot be deleted for everyone to ensure account security and record keeping.';

  @override
  String get chatMessageDeleted => 'Message deleted';

  @override
  String get chatDeleteForMe => 'Delete for me';

  @override
  String get chatDeleteMessageConfirm =>
      'Hide this message from your chat only?';

  @override
  String get chatMessageHiddenForMe => 'Message hidden from your chat.';

  @override
  String get chatArchiveConversation => 'Archive';

  @override
  String get chatConversationArchived => 'Conversation archived.';

  @override
  String get chatArchiveFailed => 'Conversation could not be archived.';

  @override
  String get chatCopyMessage => 'Copy text';

  @override
  String get chatMessageCopied => 'Text copied to clipboard';

  @override
  String get chatPropertyInquiryPrefix => 'Inquiry regarding:';

  @override
  String get categoryApartment => 'Apartment';

  @override
  String get categoryVilla => 'Villa';

  @override
  String get categoryHouse => 'House';

  @override
  String get categoryOffice => 'Office';

  @override
  String get categoryStudio => 'Studio';

  @override
  String get categoryCommercial => 'Commercial';

  @override
  String get categoryTownhouse => 'Townhouse';

  @override
  String get categoryPenthouse => 'Penthouse';

  @override
  String get categoryLand => 'Land';

  @override
  String get categoryChalet => 'Chalet';

  @override
  String get categoryCottage => 'Cottage';

  @override
  String get supportWebsite => 'Website';

  @override
  String get supportEmailUs => 'Email Us';

  @override
  String get supportTerms => 'Terms';

  @override
  String get supportBuyer => 'Buyer';

  @override
  String get supportEstateAgent => 'Estate Agent';

  @override
  String get supportSubtitle =>
      'Find answers to common questions or reach out directly to our dedicated support team.';

  @override
  String get supportEmailCopied => 'Support email address copied';

  @override
  String get searchAiAction => 'Ask AI';

  @override
  String get searchAiOpen => 'Open AI Smart Search';

  @override
  String get searchAiModeTooltip => 'AI search mode';

  @override
  String get searchAiInputLabel => 'Describe the property you want';

  @override
  String get searchAiFilterButton => 'Review filters';

  @override
  String get searchAiInitialTitle => 'Tell us what you are looking for';

  @override
  String get searchAiInitialHint =>
      'Describe a property naturally. Review the filters before exploring matching listings.';

  @override
  String get searchAiEmptyTitle => 'No matching properties';

  @override
  String get searchAiEmptyHint =>
      'Edit your filters or try a more specific description.';

  @override
  String get searchAiRateLimitError =>
      'AI search is temporarily busy. Please wait a moment before trying again.';

  @override
  String get searchAiQuotaError =>
      'AI search has reached its current service quota. Manual search is still available.';

  @override
  String get searchAiAuthError =>
      'AI search is not authorized. Please contact support; manual search is still available.';

  @override
  String get searchAiServiceError =>
      'AI search is temporarily unavailable. Manual search is still available.';

  @override
  String get searchAiParsing => 'Understanding your query with Gemini AI...';

  @override
  String get searchAiSearching => 'Searching matching properties...';

  @override
  String get searchActiveFilters => 'Active filters';

  @override
  String get searchClearAll => 'Clear all';

  @override
  String get searchUnsupportedNote => 'Could not filter automatically:';

  @override
  String get searchAiTryExamples => 'Try Smart Search examples';

  @override
  String get searchDistrict => 'District';
}
