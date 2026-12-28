import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final RegExp _sisterGameId = RegExp(
  r'com\.tangleapp|\bTANGLE\b|\bTangle\b|\btangle\b',
);

void main() {
  const String bundleId = 'com.postpopapp.game';

  test('native configs keep POSTPOP identifiers and consent keys', () {
    final String plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<string>POSTPOP</string>'));
    expect(plist, contains('NSUserTrackingUsageDescription'));
    expect(plist, contains('GADApplicationIdentifier'));
    expect(plist, contains('SKAdNetworkItems'));
    expect(plist, contains('cstr6suwn9.skadnetwork'));
    expect(plist, contains('UIRequiresFullScreen'));
    expect(
      'skadnetwork'.allMatches(plist).length,
      greaterThan(10),
      reason: 'AdMob needs Google and buyer SKAdNetwork ids.',
    );

    final String pbx = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();
    expect(pbx, contains('PRODUCT_BUNDLE_IDENTIFIER = $bundleId;'));
    expect(pbx, contains('TARGETED_DEVICE_FAMILY = "1,2";'));

    final String manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:label="POSTPOP"'));
    expect(manifest, contains('android:appCategory="game"'));
    expect(manifest, contains('com.google.android.gms.ads.APPLICATION_ID'));

    final String gradle = File('android/app/build.gradle.kts')
        .readAsStringSync();
    expect(gradle, contains('applicationId = "$bundleId"'));
    expect(gradle, contains('namespace = "$bundleId"'));
  });

  test('privacy copy matches accounts, ads and leagues', () {
    final String privacy = File('PRIVACY.md').readAsStringSync();
    expect(
      privacy.toLowerCase(),
      isNot(contains('does not ask for an account')),
    );
    expect(
      privacy.toLowerCase(),
      isNot(contains('we do not collect personal data')),
    );
    expect(privacy, contains('Firebase'));
    expect(privacy, contains('AdMob'));
    expect(
      File('docs/privacy/index.html').readAsStringSync(),
      contains('Firebase'),
    );
    expect(
      File('docs/app-ads.txt').readAsStringSync(),
      contains('google.com, pub-1413290666024098, DIRECT, f08c47fec0942fa0'),
    );
  });

  test('release configs contain no leftover sister-game identifiers', () {
    const List<String> roots = <String>[
      'lib',
      'android',
      'ios',
      'fastlane',
      '.github',
      'backend',
      'docs',
    ];
    final List<String> hits = <String>[];
    for (final String root in roots) {
      for (final FileSystemEntity entity in Directory(
        root,
      ).listSync(recursive: true)) {
        if (entity is! File) {
          continue;
        }
        final String path = entity.path.replaceAll(r'\', '/');
        if (path.contains('/node_modules/') ||
            path.endsWith('.png') ||
            path.endsWith('.jar')) {
          continue;
        }
        late final String text;
        try {
          text = entity.readAsStringSync();
        } on FileSystemException {
          continue;
        } on FormatException {
          continue;
        }
        if (_sisterGameId.hasMatch(text)) {
          hits.add(path);
        }
      }
    }
    expect(hits, isEmpty, reason: hits.join(', '));
  });

  test('App Check enforcement stays off until metrics say otherwise', () {
    final String source = File('backend/functions/src/index.ts')
        .readAsStringSync();
    expect(
      source,
      contains("defineBoolean('ENFORCE_APP_CHECK', { default: false })"),
    );
  });
}
