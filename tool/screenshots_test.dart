// Draws the README screenshots of ASL Coms without a phone:
//
//   flutter test tool/screenshots_test.dart
//
// It runs the real app in a 390 x 844 window, signed in to the storyboard
// on the in-memory server of the tests (Sara, Ayesha, Hamza, Maryam), loads
// the real Roboto and Material Icons fonts from the Flutter SDK (the test
// font would draw every letter as a box), walks through the screens and
// writes one PNG per screen into screenshots/.
//
// The camera and the microphone do not exist here, so the camera boxes
// show their "off" state, and in the call the "video" of both people is a
// letter photo from the dictionary.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/app.dart';
import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/phrase_store.dart';
import 'package:final_project/services/call_service.dart';
import 'package:final_project/services/sound_detection_service.dart';

import '../test/call_fakes.dart';
import '../test/platform_fakes.dart';
import '../test/server_harness.dart';
import '../test/test_helpers.dart';

/// Fake call media that shows letter photos instead of labelled boxes.
class ScreenshotCallMedia extends FakeCallMedia {
  @override
  Widget buildRemoteView() =>
      Image.asset('assets/signs/w.jpg', fit: BoxFit.cover);

  @override
  Widget buildLocalView() =>
      Image.asset('assets/signs/l.jpg', fit: BoxFit.cover);
}

final GlobalKey _screenKey = GlobalKey();

/// Loads a font family from the Flutter SDK's material fonts.
Future<void> loadSdkFont(String family, List<String> files) async {
  String root =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.path;
  FontLoader loader = FontLoader(family);
  for (String file in files) {
    Uint8List bytes = File('$root/bin/cache/artifacts/material_fonts/$file')
        .readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Decodes every picture on screen, so the screenshot is not missing any.
Future<void> waitForImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (Element element in find.byType(Image).evaluate()) {
      Image image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pump();
}

/// Writes what is on screen to screenshots/[name].png.
Future<void> shoot(WidgetTester tester, String name) async {
  await waitForImages(tester);
  await tester.runAsync(() async {
    RenderRepaintBoundary boundary =
        _screenKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    ui.Image image = await boundary.toImage(pixelRatio: 1.5);
    ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
    File file = File('screenshots/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(png!.buffer.asUint8List());
    image.dispose();
  });
  // ignore: avoid_print
  print('wrote screenshots/$name.png');
}

/// Pumps a few frames for screens that never settle (animations, timers).
Future<void> pumpFrames(WidgetTester tester) async {
  for (int frame = 0; frame < 6; frame++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// Closes the page on top, like the back button.
Future<void> popPage(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String tab) async {
  await tester.tap(find.text(tab).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await loadSdkFont('Roboto', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
    await loadSdkFont('MaterialIcons', ['MaterialIcons-Regular.otf']);
    // Text whose style names no font falls back to the test font, which
    // draws boxes; on a phone it falls back to Roboto, so do the same.
    for (String fallback in ['FlutterTest', 'Ahem']) {
      await loadSdkFont(fallback, [
        'Roboto-Regular.ttf',
        'Roboto-Medium.ttf',
        'Roboto-Bold.ttf',
      ]);
    }
  });

  setUp(() {
    // flutter_test_config.dart only runs for files under test/, so the
    // plugin fakes are installed by hand here.
    installPlatformFakes();
    clearAllStores();
    PlatformFakes.permissionAnswer = permissionGranted;
    CallService.instance.mediaFactory = ScreenshotCallMedia.new;
  });

  testWidgets('screenshots', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    TestServer server = TestServer();
    DemoPeople people = await signInToDemo(server);
    PhraseStore.instance.addSavedPhrase('Please write it down for me');

    await tester.pumpWidget(
      RepaintBoundary(key: _screenKey, child: const AslComsApp()),
    );
    await tester.pumpAndSettle();

    // Translate: a message spelled and confirmed, ready to speak or share.
    await tester.enterText(find.byType(TextField).first, 'HELLO I AM DEAF');
    await tester.pumpAndSettle();
    await shoot(tester, '01_translate');

    await openTab(tester, 'Dictionary');
    await shoot(tester, '02_dictionary');

    await tester.enterText(find.byType(TextField).first, 'K');
    await tester.pumpAndSettle();
    await tester.tap(find.text('K').last);
    await tester.pumpAndSettle();
    await shoot(tester, '03_sign_detail');
    await popPage(tester);
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();

    await openTab(tester, 'Learn');
    await shoot(tester, '04_learn');

    await openTab(tester, 'Connect');
    await shoot(tester, '05_connect');

    await tester.tap(find.text('Sara'));
    await tester.pumpAndSettle();
    await shoot(tester, '06_chat');

    // A video call: Sara answers, speaks, and the user shares signs.
    await tester.tap(find.byTooltip('Video call'));
    await tester.pumpAndSettle();
    Map<String, dynamic> offer = Map<String, dynamic>.from(
      people.sara.events('signal').last['data'] as Map,
    );
    void saraSignals(Map<String, dynamic> data) {
      people.sara.request('signal', {
        'to': AuthStore.instance.userId,
        'data': {...data, 'callId': offer['callId']},
      });
    }

    saraSignals({
      'kind': 'answer',
      'sdp': {'sdp': 'x', 'type': 'answer'},
    });
    await tester.pumpAndSettle();
    CallService.instance.sendCaption('HELLO', source: captionFromSigns);
    saraSignals({
      'kind': 'caption',
      'id': 'v1',
      'source': 'speech',
      'text': 'Hi Aaiz! Shall we meet at three?',
      'final': true,
    });
    await tester.pump(const Duration(seconds: 2));
    await tester.enterText(find.byType(TextField).first, 'YES');
    await tester.pumpAndSettle();
    await shoot(tester, '07_call');
    await tester.ensureVisible(find.text('Live captions'));
    await tester.pumpAndSettle();
    await shoot(tester, '07b_call_captions');
    await tester.ensureVisible(find.text('End call'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End call'));
    await tester.pumpAndSettle();
    await popPage(tester);

    // Sara calls back while the user is on the SOS tab.
    await openTab(tester, 'SOS');
    await shoot(tester, '09_sos');
    people.sara.request('signal', {
      'to': AuthStore.instance.userId,
      'data': {
        'kind': 'offer',
        'callId': 'call-back',
        'isVideo': true,
        'sdp': {'sdp': 'x', 'type': 'offer'},
      },
    });
    await pumpFrames(tester);
    await shoot(tester, '08_incoming_call');
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    // Alerts, listening, with some sound on the meter.
    await openTab(tester, 'Alerts');
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    // The meter takes at most ~12 levels a second by the real clock, so the
    // chunks are played with real pauses between them.
    for (double loudness in [
      0.02,
      0.05,
      0.1,
      0.3,
      0.6,
      0.4,
      0.8,
      0.5,
      0.2,
      0.7,
      0.9,
      0.4,
      0.15,
      0.5,
      0.3,
      0.6,
      0.2,
      0.1,
      0.05,
      0.3,
    ]) {
      PlatformFakes.microphone.play(seconds: 0.1, loudness: loudness);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 90)),
      );
      await tester.pump();
    }
    await tester.pump();
    // Let the bars finish easing to the new levels.
    await tester.pump(const Duration(milliseconds: 500));
    await shoot(tester, '10_alerts');

    // The flashing alert itself.
    await tester.ensureVisible(find.text('Test alert').last);
    await tester.tap(find.text('Test alert').last);
    await pumpFrames(tester);
    await shoot(tester, '11_alert');
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();

    await SoundDetectionService.instance.stop();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
