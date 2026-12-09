import 'package:firebase_core/firebase_core.dart';

/// Keys of the Firebase project, one app per platform.
///
/// Empty means "not configured": the game does not start Firebase and sends
/// nothing. Fill each block from the files the Firebase console gives:
///
/// * iOS, `GoogleService-Info.plist`: `API_KEY`, `GOOGLE_APP_ID`,
///   `GCM_SENDER_ID`, `PROJECT_ID`.
/// * Android, `google-services.json`: `client[0].api_key[0].current_key`,
///   `client[0].client_info.mobilesdk_app_id`, `project_info.project_number`,
///   `project_info.project_id`.
///
/// These values identify the app to Firebase. They are not secrets, and the
/// native config files are not needed because the options are passed here.
abstract final class FirebaseConfig {
  static const FirebaseKeys ios = FirebaseKeys(
    apiKey: 'AIzaSyCh4nuERdjVAq6mImjJm9IjenQp1ggA0RY',
    appId: '1:523781502886:ios:204c481472a34fb3ba4167',
    messagingSenderId: '523781502886',
    projectId: 'postpop-75a6f',
    iosBundleId: 'com.postpopapp.game',
  );

  static const FirebaseKeys android = FirebaseKeys(
    apiKey: 'AIzaSyAI9bUS90yGf_hbdXjbyNh3ev_xEPMvtNk',
    appId: '1:523781502886:android:ba0e2e8fe15e0c66ba4167',
    messagingSenderId: '523781502886',
    projectId: 'postpop-75a6f',
  );

  /// Cloud Functions region. Must match `REGION` in backend/functions.
  static const String functionsRegion = 'europe-west1';

  /// iOS OAuth client: `CLIENT_ID` in the `GoogleService-Info.plist` that the
  /// console gives after turning on Google sign-in. Its `REVERSED_CLIENT_ID`
  /// must also be a URL scheme in ios/Runner/Info.plist, or Google sign-in
  /// crashes, so the button stays hidden on iOS until both are in.
  static const String googleIosClientId =
      '523781502886-0vjser158tvlrq48bdfblh12giue193b.apps.googleusercontent.com';

  /// Web OAuth client (Authentication → Sign-in method → Google → Web SDK
  /// configuration → Web client ID). Android needs it to get an ID token.
  static const String googleWebClientId =
      '523781502886-car8mmr8hohdf2in9ubmtpoim5bnqkap.apps.googleusercontent.com';

  /// Sign in with Apple on iOS. The Runner entitlement and the App Store
  /// profile must include com.apple.developer.applesignin.
  static const bool appleSignInReady = true;

  /// Apple on Android uses the Services ID `com.postpopapp.game.signin` through
  /// Firebase's web handler. The iOS app still signs in natively; Firebase
  /// accepts that token because the provider lists bundle id `com.postpopapp.game`.
  static const bool appleSignInAndroidReady = true;
}

class FirebaseKeys {
  const FirebaseKeys({
    required this.apiKey,
    required this.appId,
    required this.messagingSenderId,
    required this.projectId,
    this.iosBundleId,
  });

  final String apiKey;
  final String appId;
  final String messagingSenderId;
  final String projectId;
  final String? iosBundleId;

  bool get isComplete =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  /// Null until every key is filled in.
  FirebaseOptions? get options => isComplete
      ? FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          iosBundleId: iosBundleId,
        )
      : null;
}
