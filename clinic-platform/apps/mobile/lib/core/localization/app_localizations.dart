import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'localization/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Clinic'**
  String get appTitle;

  /// No description provided for @chooseClinic.
  ///
  /// In en, this message translates to:
  /// **'Choose your clinic'**
  String get chooseClinic;

  /// No description provided for @chooseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Care you can trust. Find the right place for your health.'**
  String get chooseSubtitle;

  /// No description provided for @clinicSelect.
  ///
  /// In en, this message translates to:
  /// **'Select clinic'**
  String get clinicSelect;

  /// No description provided for @ourClinics.
  ///
  /// In en, this message translates to:
  /// **'OUR CLINICS'**
  String get ourClinics;

  /// No description provided for @switchClinic.
  ///
  /// In en, this message translates to:
  /// **'Switch clinic'**
  String get switchClinic;

  /// No description provided for @clinicIllustration.
  ///
  /// In en, this message translates to:
  /// **'Medical center illustration'**
  String get clinicIllustration;

  /// No description provided for @demoContent.
  ///
  /// In en, this message translates to:
  /// **'Demonstration clinic'**
  String get demoContent;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @doctors.
  ///
  /// In en, this message translates to:
  /// **'Doctors'**
  String get doctors;

  /// No description provided for @specialties.
  ///
  /// In en, this message translates to:
  /// **'Specialties'**
  String get specialties;

  /// No description provided for @appointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get appointments;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get language;

  /// No description provided for @russian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get russian;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @noClinics.
  ///
  /// In en, this message translates to:
  /// **'No clinics available yet'**
  String get noClinics;

  /// No description provided for @noDoctors.
  ///
  /// In en, this message translates to:
  /// **'No doctors have been added'**
  String get noDoctors;

  /// No description provided for @noSpecialties.
  ///
  /// In en, this message translates to:
  /// **'No specialties have been added'**
  String get noSpecialties;

  /// No description provided for @noAppointments.
  ///
  /// In en, this message translates to:
  /// **'Your appointments will appear here'**
  String get noAppointments;

  /// No description provided for @noAppointmentsBody.
  ///
  /// In en, this message translates to:
  /// **'You have no appointments at this clinic yet.'**
  String get noAppointmentsBody;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your phone'**
  String get login;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your appointments and personal information, always within reach.'**
  String get loginSubtitle;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phone;

  /// No description provided for @countryCode.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get countryCode;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'999 123 45 67'**
  String get phoneHint;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send verification code'**
  String get sendCode;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid international phone number'**
  String get phoneInvalid;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your number'**
  String get otpTitle;

  /// No description provided for @otpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the SMS code sent to'**
  String get otpSubtitle;

  /// No description provided for @otpCode.
  ///
  /// In en, this message translates to:
  /// **'SMS code'**
  String get otpCode;

  /// No description provided for @otpInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get otpInvalidInput;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @resend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resend;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend available in'**
  String get resendIn;

  /// No description provided for @seconds.
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get seconds;

  /// No description provided for @changePhone.
  ///
  /// In en, this message translates to:
  /// **'Change phone number'**
  String get changePhone;

  /// No description provided for @completeProfile.
  ///
  /// In en, this message translates to:
  /// **'Let’s get acquainted'**
  String get completeProfile;

  /// No description provided for @completeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What should we call you? Add your name for future appointments.'**
  String get completeSubtitle;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @nameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name between 2 and 120 characters'**
  String get nameInvalid;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get email;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get emailInvalid;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get logout;

  /// No description provided for @logoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get logoutTitle;

  /// No description provided for @logoutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to sign in again to access your appointments.'**
  String get logoutBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Care for your health'**
  String get welcome;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find your doctor and get to know your clinic.'**
  String get welcomeSubtitle;

  /// No description provided for @clinicInformation.
  ///
  /// In en, this message translates to:
  /// **'About the clinic'**
  String get clinicInformation;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact details'**
  String get contact;

  /// No description provided for @workingHours.
  ///
  /// In en, this message translates to:
  /// **'Working hours'**
  String get workingHours;

  /// No description provided for @timezone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get timezone;

  /// No description provided for @weekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get weekdays;

  /// No description provided for @browseDoctors.
  ///
  /// In en, this message translates to:
  /// **'Find a doctor'**
  String get browseDoctors;

  /// No description provided for @exploreSpecialties.
  ///
  /// In en, this message translates to:
  /// **'Explore specialties'**
  String get exploreSpecialties;

  /// No description provided for @personalCare.
  ///
  /// In en, this message translates to:
  /// **'YOUR HEALTH, IN GOOD HANDS'**
  String get personalCare;

  /// No description provided for @signInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to view your appointments'**
  String get signInRequired;

  /// No description provided for @signInProfile.
  ///
  /// In en, this message translates to:
  /// **'Your personal account'**
  String get signInProfile;

  /// No description provided for @signInProfileBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your profile and view appointments.'**
  String get signInProfileBody;

  /// No description provided for @developmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Development mode · SMS is not configured'**
  String get developmentTitle;

  /// No description provided for @developmentBody.
  ///
  /// In en, this message translates to:
  /// **'Clinic browsing is available. Code verification and session creation are disabled.'**
  String get developmentBody;

  /// No description provided for @browseGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue without signing in'**
  String get browseGuest;

  /// No description provided for @authUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is temporarily unavailable. Please contact the clinic.'**
  String get authUnavailable;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get networkError;

  /// No description provided for @timeoutError.
  ///
  /// In en, this message translates to:
  /// **'The response is taking longer than usual. Please try again.'**
  String get timeoutError;

  /// No description provided for @sessionError.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get sessionError;

  /// No description provided for @forbiddenError.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this information.'**
  String get forbiddenError;

  /// No description provided for @validationError.
  ///
  /// In en, this message translates to:
  /// **'Please check your information.'**
  String get validationError;

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'The service is temporarily unavailable. Please try later.'**
  String get serverError;

  /// No description provided for @notFoundError.
  ///
  /// In en, this message translates to:
  /// **'This information is no longer available.'**
  String get notFoundError;

  /// No description provided for @conflictError.
  ///
  /// In en, this message translates to:
  /// **'This time is already booked. Choose another slot.'**
  String get conflictError;

  /// No description provided for @responseError.
  ///
  /// In en, this message translates to:
  /// **'Information could not be loaded. Please try again.'**
  String get responseError;

  /// No description provided for @otpExpiredError.
  ///
  /// In en, this message translates to:
  /// **'The code expired or is invalid. Request a new code.'**
  String get otpExpiredError;

  /// No description provided for @otpInvalidError.
  ///
  /// In en, this message translates to:
  /// **'Incorrect code. Check your SMS and try again.'**
  String get otpInvalidError;

  /// No description provided for @rateLimitError.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait and try again.'**
  String get rateLimitError;

  /// No description provided for @storageError.
  ///
  /// In en, this message translates to:
  /// **'Settings could not be saved on this device.'**
  String get storageError;

  /// No description provided for @unknownError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get unknownError;

  /// No description provided for @profileRetry.
  ///
  /// In en, this message translates to:
  /// **'Your profile could not be loaded'**
  String get profileRetry;

  /// No description provided for @bookLater.
  ///
  /// In en, this message translates to:
  /// **'Online booking is coming in a subsequent phase. You can contact the clinic in the meantime.'**
  String get bookLater;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @confirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get confirmed;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @noShow.
  ///
  /// In en, this message translates to:
  /// **'No show'**
  String get noShow;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @healthCare.
  ///
  /// In en, this message translates to:
  /// **'Care close to you'**
  String get healthCare;

  /// No description provided for @bookingDetails.
  ///
  /// In en, this message translates to:
  /// **'Dates and times are shown in the clinic’s time zone.'**
  String get bookingDetails;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @guestGreeting.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get guestGreeting;

  /// No description provided for @services.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get services;

  /// No description provided for @promotions.
  ///
  /// In en, this message translates to:
  /// **'Clinic programs'**
  String get promotions;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @featuredDoctors.
  ///
  /// In en, this message translates to:
  /// **'Meet our specialists'**
  String get featuredDoctors;

  /// No description provided for @popularServices.
  ///
  /// In en, this message translates to:
  /// **'Popular services'**
  String get popularServices;

  /// No description provided for @popularSpecialties.
  ///
  /// In en, this message translates to:
  /// **'Medical specialties'**
  String get popularSpecialties;

  /// No description provided for @bookAppointment.
  ///
  /// In en, this message translates to:
  /// **'Book an appointment'**
  String get bookAppointment;

  /// No description provided for @viewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get viewProfile;

  /// No description provided for @searchDoctors.
  ///
  /// In en, this message translates to:
  /// **'Search doctors by name'**
  String get searchDoctors;

  /// No description provided for @searchSpecialties.
  ///
  /// In en, this message translates to:
  /// **'Search specialties'**
  String get searchSpecialties;

  /// No description provided for @searchServices.
  ///
  /// In en, this message translates to:
  /// **'Search services'**
  String get searchServices;

  /// No description provided for @allSpecialties.
  ///
  /// In en, this message translates to:
  /// **'All specialties'**
  String get allSpecialties;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortLabel;

  /// No description provided for @sortFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get sortFeatured;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get sortName;

  /// No description provided for @sortPriceAsc.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get sortPriceAsc;

  /// No description provided for @sortPriceDesc.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get sortPriceDesc;

  /// No description provided for @sortExperience.
  ///
  /// In en, this message translates to:
  /// **'Most experienced'**
  String get sortExperience;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noSearchResults;

  /// No description provided for @searchEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Try changing your search or filters.'**
  String get searchEmptyBody;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @professionalTitle.
  ///
  /// In en, this message translates to:
  /// **'Professional title'**
  String get professionalTitle;

  /// No description provided for @experience.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get experience;

  /// No description provided for @education.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get education;

  /// No description provided for @qualifications.
  ///
  /// In en, this message translates to:
  /// **'Qualifications'**
  String get qualifications;

  /// No description provided for @biography.
  ///
  /// In en, this message translates to:
  /// **'About the doctor'**
  String get biography;

  /// No description provided for @spokenLanguages.
  ///
  /// In en, this message translates to:
  /// **'Spoken languages'**
  String get spokenLanguages;

  /// No description provided for @doctorServices.
  ///
  /// In en, this message translates to:
  /// **'Services with this doctor'**
  String get doctorServices;

  /// No description provided for @scheduleOverview.
  ///
  /// In en, this message translates to:
  /// **'Schedule overview'**
  String get scheduleOverview;

  /// No description provided for @scheduleDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Working hours do not indicate free slots. Availability will be shown during booking.'**
  String get scheduleDisclaimer;

  /// No description provided for @serviceDetails.
  ///
  /// In en, this message translates to:
  /// **'About this service'**
  String get serviceDetails;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @doctorsOffering.
  ///
  /// In en, this message translates to:
  /// **'Doctors offering this service'**
  String get doctorsOffering;

  /// No description provided for @contactClinic.
  ///
  /// In en, this message translates to:
  /// **'Contact the clinic'**
  String get contactClinic;

  /// No description provided for @contactFailed.
  ///
  /// In en, this message translates to:
  /// **'The calling app could not be opened. You can copy the number from contact details.'**
  String get contactFailed;

  /// No description provided for @bookingEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Prepare your appointment'**
  String get bookingEntryTitle;

  /// No description provided for @bookingEntryBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a doctor, service, date and available time. Your appointment is created only after the server confirms it.'**
  String get bookingEntryBody;

  /// No description provided for @selectDoctor.
  ///
  /// In en, this message translates to:
  /// **'Choose a doctor'**
  String get selectDoctor;

  /// No description provided for @selectService.
  ///
  /// In en, this message translates to:
  /// **'Choose a service'**
  String get selectService;

  /// No description provided for @selectionSummary.
  ///
  /// In en, this message translates to:
  /// **'Your selection'**
  String get selectionSummary;

  /// No description provided for @noPromotions.
  ///
  /// In en, this message translates to:
  /// **'No active programs right now'**
  String get noPromotions;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get noNotifications;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// No description provided for @noSchedule.
  ///
  /// In en, this message translates to:
  /// **'Contact the clinic for working hours'**
  String get noSchedule;

  /// No description provided for @demoAvatar.
  ///
  /// In en, this message translates to:
  /// **'Demonstration doctor illustration'**
  String get demoAvatar;

  /// No description provided for @promotionalIllustration.
  ///
  /// In en, this message translates to:
  /// **'Clinic program illustration'**
  String get promotionalIllustration;

  /// No description provided for @filterSpecialty.
  ///
  /// In en, this message translates to:
  /// **'Specialty'**
  String get filterSpecialty;

  /// No description provided for @relatedServices.
  ///
  /// In en, this message translates to:
  /// **'Services in this specialty'**
  String get relatedServices;

  /// No description provided for @relatedDoctors.
  ///
  /// In en, this message translates to:
  /// **'Specialists in this field'**
  String get relatedDoctors;

  /// No description provided for @moreDetails.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get moreDetails;

  /// No description provided for @selectedClinic.
  ///
  /// In en, this message translates to:
  /// **'Your clinic'**
  String get selectedClinic;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get resetFilters;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}!'**
  String greeting(String name);

  /// No description provided for @yearsExperience.
  ///
  /// In en, this message translates to:
  /// **'Experience: {years} years'**
  String yearsExperience(int years);

  /// No description provided for @priceFrom.
  ///
  /// In en, this message translates to:
  /// **'From {price}'**
  String priceFrom(String price);

  /// No description provided for @serviceDuration.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String serviceDuration(int minutes);

  /// No description provided for @specialtyDoctorCount.
  ///
  /// In en, this message translates to:
  /// **'Doctors: {count}'**
  String specialtyDoctorCount(int count);

  /// No description provided for @availableTimes.
  ///
  /// In en, this message translates to:
  /// **'Available times'**
  String get availableTimes;

  /// No description provided for @clinicTimezone.
  ///
  /// In en, this message translates to:
  /// **'Clinic timezone'**
  String get clinicTimezone;

  /// No description provided for @noAvailableTimes.
  ///
  /// In en, this message translates to:
  /// **'No available times on this day. Choose another date.'**
  String get noAvailableTimes;

  /// No description provided for @confirmBooking.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get confirmBooking;

  /// No description provided for @signInToBook.
  ///
  /// In en, this message translates to:
  /// **'Sign in to book'**
  String get signInToBook;

  /// No description provided for @refreshAvailability.
  ///
  /// In en, this message translates to:
  /// **'Refresh available times'**
  String get refreshAvailability;

  /// No description provided for @bookingSuccess.
  ///
  /// In en, this message translates to:
  /// **'Appointment booked successfully'**
  String get bookingSuccess;

  /// No description provided for @bookingReference.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get bookingReference;

  /// No description provided for @cancelAppointment.
  ///
  /// In en, this message translates to:
  /// **'Cancel appointment'**
  String get cancelAppointment;

  /// No description provided for @rescheduleAppointment.
  ///
  /// In en, this message translates to:
  /// **'Reschedule appointment'**
  String get rescheduleAppointment;

  /// No description provided for @noticeMinutes.
  ///
  /// In en, this message translates to:
  /// **'Changes require at least {minutes} minutes before your appointment. The clinic validates your request when you confirm.'**
  String noticeMinutes(int minutes);

  /// No description provided for @nearestAvailable.
  ///
  /// In en, this message translates to:
  /// **'Find the nearest appointment'**
  String get nearestAvailable;

  /// No description provided for @nearestHelp.
  ///
  /// In en, this message translates to:
  /// **'Search the next 14 days by specialty. Times are checked again when you book.'**
  String get nearestHelp;

  /// No description provided for @searchedUntil.
  ///
  /// In en, this message translates to:
  /// **'Searched through'**
  String get searchedUntil;

  /// No description provided for @searchLimited.
  ///
  /// In en, this message translates to:
  /// **'Results cover up to 200 doctor/service combinations. Narrow your specialty filter.'**
  String get searchLimited;

  /// No description provided for @waitlist.
  ///
  /// In en, this message translates to:
  /// **'My waitlist'**
  String get waitlist;

  /// No description provided for @waitlistHelp.
  ///
  /// In en, this message translates to:
  /// **'We will notify you here when a time opens on this day. No time is reserved automatically.'**
  String get waitlistHelp;

  /// No description provided for @waitlistEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no waitlist requests.'**
  String get waitlistEmpty;

  /// No description provided for @waitlistWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for availability'**
  String get waitlistWaiting;

  /// No description provided for @waitlistNotified.
  ///
  /// In en, this message translates to:
  /// **'Availability notification sent; check current times'**
  String get waitlistNotified;

  /// No description provided for @joinWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Notify me when a time opens'**
  String get joinWaitlist;

  /// No description provided for @leaveWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Leave waitlist'**
  String get leaveWaitlist;

  /// No description provided for @waitlistJoined.
  ///
  /// In en, this message translates to:
  /// **'You joined the waitlist'**
  String get waitlistJoined;

  /// No description provided for @markRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markRead;

  /// No description provided for @readNotification.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readNotification;

  /// No description provided for @policyCutoff.
  ///
  /// In en, this message translates to:
  /// **'The clinic notice period has passed. Contact the clinic to change this appointment.'**
  String get policyCutoff;

  /// No description provided for @slotsAvailable.
  ///
  /// In en, this message translates to:
  /// **'A time is already available. Refresh and choose it to book.'**
  String get slotsAvailable;

  /// No description provided for @arrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived at clinic'**
  String get arrived;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for consultation'**
  String get waiting;

  /// No description provided for @inConsultation.
  ///
  /// In en, this message translates to:
  /// **'In consultation'**
  String get inConsultation;

  /// No description provided for @familyMembers.
  ///
  /// In en, this message translates to:
  /// **'My family'**
  String get familyMembers;

  /// No description provided for @familyMembersHelp.
  ///
  /// In en, this message translates to:
  /// **'Add relatives to book appointments for them from your account.'**
  String get familyMembersHelp;

  /// No description provided for @noFamilyMembers.
  ///
  /// In en, this message translates to:
  /// **'No family members yet'**
  String get noFamilyMembers;

  /// No description provided for @addFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Add family member'**
  String get addFamilyMember;

  /// No description provided for @editFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Edit family member'**
  String get editFamilyMember;

  /// No description provided for @removeFamilyMember.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeFamilyMember;

  /// No description provided for @removeFamilyMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove family member?'**
  String get removeFamilyMemberTitle;

  /// No description provided for @removeFamilyMemberBody.
  ///
  /// In en, this message translates to:
  /// **'Existing appointments stay unchanged, but you will no longer be able to book for this person.'**
  String get removeFamilyMemberBody;

  /// No description provided for @relationship.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get relationship;

  /// No description provided for @relationChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get relationChild;

  /// No description provided for @relationSpouse.
  ///
  /// In en, this message translates to:
  /// **'Spouse'**
  String get relationSpouse;

  /// No description provided for @relationParent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get relationParent;

  /// No description provided for @relationSibling.
  ///
  /// In en, this message translates to:
  /// **'Brother or sister'**
  String get relationSibling;

  /// No description provided for @relationOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get relationOther;

  /// No description provided for @dateOfBirthOptional.
  ///
  /// In en, this message translates to:
  /// **'Date of birth (optional)'**
  String get dateOfBirthOptional;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDate;

  /// No description provided for @bookingFor.
  ///
  /// In en, this message translates to:
  /// **'Who is this appointment for?'**
  String get bookingFor;

  /// No description provided for @myself.
  ///
  /// In en, this message translates to:
  /// **'Myself'**
  String get myself;

  /// No description provided for @appointmentFor.
  ///
  /// In en, this message translates to:
  /// **'For: {name}'**
  String appointmentFor(String name);

  /// No description provided for @familyLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 10 family members.'**
  String get familyLimitReached;

  /// No description provided for @addToCalendar.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get addToCalendar;

  /// No description provided for @calendarUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not open the calendar on this device.'**
  String get calendarUnavailable;

  /// No description provided for @calendarEventTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointment: {doctor}'**
  String calendarEventTitle(String doctor);

  /// No description provided for @medicalDocuments.
  ///
  /// In en, this message translates to:
  /// **'Medical documents'**
  String get medicalDocuments;

  /// No description provided for @noDocuments.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s reports and test results will appear here'**
  String get noDocuments;

  /// No description provided for @allDocuments.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allDocuments;

  /// No description provided for @docReport.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s report'**
  String get docReport;

  /// No description provided for @docLabResult.
  ///
  /// In en, this message translates to:
  /// **'Lab results'**
  String get docLabResult;

  /// No description provided for @docImaging.
  ///
  /// In en, this message translates to:
  /// **'Imaging'**
  String get docImaging;

  /// No description provided for @docPrescription.
  ///
  /// In en, this message translates to:
  /// **'Prescription'**
  String get docPrescription;

  /// No description provided for @docOther.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get docOther;

  /// No description provided for @openDocument.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openDocument;

  /// No description provided for @documentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not open the document. Try again.'**
  String get documentUnavailable;

  /// No description provided for @demoPhoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Local test account: +1 2025550123 · code 123456. No SMS is sent.'**
  String get demoPhoneHelp;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get dateOfBirth;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit my details'**
  String get editProfile;

  /// No description provided for @saveAndAddFamily.
  ///
  /// In en, this message translates to:
  /// **'Save and add a family member'**
  String get saveAndAddFamily;

  /// No description provided for @registrationFamilyHelp.
  ///
  /// In en, this message translates to:
  /// **'You can add relatives after saving your details and book appointments for them.'**
  String get registrationFamilyHelp;

  /// No description provided for @heroTitle.
  ///
  /// In en, this message translates to:
  /// **'Book a doctor online'**
  String get heroTitle;

  /// No description provided for @heroBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a specialist and a convenient time — no calls and no queues.'**
  String get heroBody;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get chooseDate;

  /// No description provided for @chooseTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get chooseTime;

  /// No description provided for @morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morning;

  /// No description provided for @afternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get afternoon;

  /// No description provided for @evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get evening;

  /// No description provided for @otherDate.
  ///
  /// In en, this message translates to:
  /// **'Other date'**
  String get otherDate;

  /// No description provided for @yourChoice.
  ///
  /// In en, this message translates to:
  /// **'Your choice'**
  String get yourChoice;

  /// No description provided for @appointmentDetails.
  ///
  /// In en, this message translates to:
  /// **'Appointment details'**
  String get appointmentDetails;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @doctorNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Doctor not selected'**
  String get doctorNotSelected;

  /// No description provided for @serviceNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Service not selected'**
  String get serviceNotSelected;

  /// No description provided for @doctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get doctor;

  /// No description provided for @service.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get service;

  /// No description provided for @clinic.
  ///
  /// In en, this message translates to:
  /// **'Clinic'**
  String get clinic;

  /// No description provided for @familyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add children, parents or a spouse to book appointments and keep their medical documents in one account.'**
  String get familyEmptyBody;

  /// No description provided for @yearsOld.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, =1{1 year old} other{{years} years old}}'**
  String yearsOld(int years);

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @appearanceAndLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get appearanceAndLanguage;

  /// No description provided for @currentClinic.
  ///
  /// In en, this message translates to:
  /// **'Current clinic'**
  String get currentClinic;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get aboutApp;

  /// No description provided for @aboutAppBody.
  ///
  /// In en, this message translates to:
  /// **'Online booking, medical documents and family profile for clinic patients.'**
  String get aboutAppBody;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get settingsSaved;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @noUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming appointments'**
  String get noUpcoming;

  /// No description provided for @noUpcomingBody.
  ///
  /// In en, this message translates to:
  /// **'Book a doctor online — it takes less than a minute.'**
  String get noUpcomingBody;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'Past and cancelled appointments will appear here'**
  String get noHistory;

  /// No description provided for @nextAppointment.
  ///
  /// In en, this message translates to:
  /// **'Next appointment'**
  String get nextAppointment;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @inDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{In 1 day} other{In {days} days}}'**
  String inDays(int days);

  /// No description provided for @waitlistShort.
  ///
  /// In en, this message translates to:
  /// **'Waitlist requests and offers'**
  String get waitlistShort;

  /// No description provided for @newNotifications.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newNotifications;

  /// No description provided for @earlierNotifications.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get earlierNotifications;

  /// No description provided for @noNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmations, reminders and new documents will appear here.'**
  String get noNotificationsBody;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @documentsIntro.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s reports, test results and imaging from the clinic, for you and your family.'**
  String get documentsIntro;

  /// No description provided for @esiaLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Gosuslugi'**
  String get esiaLogin;

  /// No description provided for @soon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get soon;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @esiaSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Gosuslugi'**
  String get esiaSoonTitle;

  /// No description provided for @esiaSoonBody.
  ///
  /// In en, this message translates to:
  /// **'Soon you will be able to sign in with your Gosuslugi (ESIA) account — no SMS code and with verified personal details. For now, please sign in with your phone number.'**
  String get esiaSoonBody;

  /// No description provided for @gotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
