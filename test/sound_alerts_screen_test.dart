// Widget tests for the Alerts page: the listening button and its
// permission states, the live meter, the six sound switches, the sliders,
// the flashlight, a test alert for every category, the flashing alert page
// with its vibration and torch, a real detection heard on another tab, the
// log and Clear log. The microphone, the model, the motor and the torch are
// faked in platform_fakes.dart.

import 'dart:typed_data';

import 'package:flutter/material.dart';
// SystemChannels lets the test listen for the buzz the alert asks for.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:final_project/app.dart';

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/data/sound_categories.dart';
import 'package:final_project/models/sound_event.dart';
import 'package:final_project/screens/alerts/alert_overlay_screen.dart';
import 'package:final_project/screens/alerts/sound_alerts_screen.dart';
import 'package:final_project/services/sound_detection_service.dart';
import 'package:final_project/widgets/sound_meter.dart';

import 'platform_fakes.dart';
import 'test_helpers.dart';

/// Makes the fake "model" hear a smoke alarm in every window.
void hearSmokeAlarm() {
  SoundDetectionService.instance.labelsForTests = const [
    'Silence',
    'Smoke detector, smoke alarm',
  ];
  SoundDetectionService.instance.scorerForTests = (Float32List window) async {
    return [0.05, 0.9];
  };
}

void main() {
  setUp(() {
    clearAllStores();
    AlertStore.instance.clearAll();
  });

  testWidgets('the listening button switches the status line', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Not listening'), findsOneWidget);
    expect(find.text('Preview'), findsNothing);
    expect(find.text('Start listening to see the level.'), findsOneWidget);
    expect(find.byType(SoundMeter), findsOneWidget);

    PlatformFakes.permissionAnswer = permissionGranted;
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    expect(find.text('Listening…'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Live level from the microphone.'), findsOneWidget);
    expect(AlertStore.instance.isListening, isTrue);
    expect(PlatformFakes.microphone.isOpen, isTrue);

    await tester.tap(find.text('Stop listening'));
    await tester.pumpAndSettle();
    expect(find.text('Not listening'), findsOneWidget);
    expect(AlertStore.instance.isListening, isFalse);
    expect(PlatformFakes.microphone.isOpen, isFalse);
  });

  testWidgets('a refused microphone explains itself and offers Allow', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    expect(find.text('Microphone permission needed'), findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);
    expect(PlatformFakes.microphone.isOpen, isFalse);

    // Saying yes the second time starts listening.
    PlatformFakes.permissionAnswer = permissionGranted;
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(find.text('Listening…'), findsOneWidget);
  });

  testWidgets('a microphone turned off in Settings offers Open settings', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    PlatformFakes.permissionAnswer = permissionDeniedForever;
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    expect(find.text('Microphone is turned off for ASL Coms'), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
  });

  testWidgets('the meter rises when the microphone hears something', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    PlatformFakes.permissionAnswer = permissionGranted;
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();

    PlatformFakes.microphone.play(seconds: 0.3, loudness: 0.5);
    await tester.pumpAndSettle();
    List<double> levels = SoundDetectionService.instance.levels.value;
    expect(levels.last, greaterThan(0.5));
  });

  testWidgets('every sound category has a switch that keeps its value', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    for (SoundCategory category in soundCategories) {
      expect(find.text(category.label), findsWidgets);
      expect(AlertStore.instance.isCategoryEnabled(category.id), isTrue);
    }

    await tester.tap(find.widgetWithText(SwitchListTile, 'Doorbell'));
    await tester.pumpAndSettle();
    expect(AlertStore.instance.isCategoryEnabled('doorbell'), isFalse);
    expect(AlertStore.instance.isCategoryEnabled('siren'), isTrue);
  });

  testWidgets('the sliders and the screen flash switch keep their values', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('Normal'), findsOneWidget);

    // Dragging the vibration slider to the far right makes it Strong.
    await tester.drag(find.byType(Slider).first, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Strong'), findsOneWidget);
    expect(AlertStore.instance.vibrationStrength, 1.0);

    await tester.drag(find.byType(Slider).last, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Slow'), findsOneWidget);
    expect(AlertStore.instance.flashSpeed, 0.0);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Screen flash'));
    await tester.pumpAndSettle();
    expect(AlertStore.instance.screenFlashOn, isFalse);
  });

  testWidgets('the flashlight switch works and starts switched off', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    expect(AlertStore.instance.flashlightOn, isFalse);
    expect(find.text('Blinks the torch with the screen'), findsOneWidget);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Flashlight'));
    await tester.pumpAndSettle();
    expect(AlertStore.instance.flashlightOn, isTrue);
  });

  testWidgets('a test alert for every category opens and logs an alert', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No sounds yet.'), findsOneWidget);

    int expectedEvents = 0;
    for (SoundCategory category in soundCategories) {
      await chooseTestCategory(tester, category.label);
      await tester.tap(find.text('Test alert').last);
      await tester.pumpAndSettle();

      expect(find.byType(AlertOverlayScreen), findsOneWidget);
      expect(find.text(category.label.toUpperCase()), findsOneWidget);
      expect(find.text('Test alert'), findsOneWidget);

      // The flashing keeps the page busy, so the test steps through a few
      // flashes before closing it.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expectedEvents = expectedEvents + 1;

      expect(find.byType(AlertOverlayScreen), findsNothing);
      expect(AlertStore.instance.recentEvents.length, expectedEvents);
      expect(AlertStore.instance.recentEvents[0].categoryId, category.id);
      expect(AlertStore.instance.recentEvents[0].isTest, isTrue);
    }

    expect(find.text('No sounds yet.'), findsNothing);
    expect(find.text('Test'), findsWidgets);
  });

  testWidgets('Clear log asks first and then empties the list', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    AlertStore.instance.addEvent(
      SoundEvent(
        categoryId: 'doorbell',
        isTest: true,
        time: DateTime(2026, 5, 4, 9, 5),
      ),
    );
    await tester.pumpWidget(wrapPage(const SoundAlertsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Doorbell'), findsWidgets);
    expect(find.text('09:05'), findsOneWidget);

    await tester.tap(find.text('Clear log'));
    await tester.pumpAndSettle();
    expect(find.text('Clear the log?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(AlertStore.instance.recentEvents.length, 1);

    await tester.tap(find.text('Clear log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(AlertStore.instance.recentEvents, isEmpty);
    expect(find.text('No sounds yet.'), findsOneWidget);
  });

  testWidgets('the alert page keeps one color when the flash is off', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    AlertStore.instance.screenFlashOn = false;
    SoundCategory category = soundCategories[0];

    await tester.pumpWidget(wrapPage(AlertOverlayScreen(category: category)));
    await tester.pump();

    Color firstColor = alertBackgroundColor(tester);
    await tester.pump(const Duration(milliseconds: 500));
    Color secondColor = alertBackgroundColor(tester);
    expect(firstColor, category.color);
    expect(secondColor, category.color);
  });

  testWidgets('the alert page flashes between two colors', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    SoundCategory category = soundCategories[0];

    await tester.pumpWidget(wrapPage(AlertOverlayScreen(category: category)));
    await tester.pump();

    Color firstColor = alertBackgroundColor(tester);
    await tester.pump(const Duration(milliseconds: 500));
    Color secondColor = alertBackgroundColor(tester);
    expect(firstColor == secondColor, isFalse);
  });

  testWidgets('the alert buzzes the phone as strongly as asked', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    List<String> buzzes = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          buzzes.add('${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    AlertStore.instance.vibrationStrength = 1.0;
    await tester.pumpWidget(
      wrapPage(AlertOverlayScreen(category: soundCategories[0])),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    // The fake phone has no vibration motor, so Flutter's own buzz is used.
    expect(buzzes.isNotEmpty, isTrue);
    expect(buzzes[0].contains('heavyImpact'), isTrue);
  });

  testWidgets('a phone with a motor buzzes at the slider strength', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    PlatformFakes.hasVibrator = true;
    AlertStore.instance.vibrationStrength = 1.0;
    await tester.pumpWidget(
      wrapPage(AlertOverlayScreen(category: soundCategories[0])),
    );
    await tester.pump(const Duration(milliseconds: 100));

    MethodCall vibrate = PlatformFakes.vibrationCalls.firstWhere(
      (MethodCall call) => call.method == 'vibrate',
    );
    expect((vibrate.arguments as Map)['amplitude'], 255);
  });

  testWidgets('the torch blinks with the flash and goes off at the end', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    AlertStore.instance.flashlightOn = true;
    await tester.pumpWidget(
      wrapPage(AlertOverlayScreen(category: soundCategories[0])),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    List<String> torch = PlatformFakes.torchCalls
        .map((MethodCall call) => call.method)
        .toList();
    expect(torch, contains('enable_torch'));
    expect(torch, contains('disable_torch'));

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(PlatformFakes.torchCalls.last.method, 'disable_torch');
  });

  testWidgets('a sound heard on another tab opens the alert and is logged', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    PlatformFakes.permissionAnswer = permissionGranted;
    hearSmokeAlarm();
    await tester.pumpWidget(const AslComsApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();

    // The user goes to another tab; the listening carries on.
    await tester.tap(find.text('Dictionary'));
    await tester.pumpAndSettle();
    PlatformFakes.microphone.play(seconds: 2.5);
    await tester.pump();
    // The alert page slides in. Its first frame is built offstage, and the
    // flashing never settles, so the test pumps a few frames by hand
    // instead of pumpAndSettle.
    await pumpAlertIn(tester);

    expect(find.byType(AlertOverlayScreen), findsOneWidget);
    expect(find.text('SMOKE / FIRE ALARM'), findsOneWidget);
    expect(find.text('Heard by the microphone'), findsOneWidget);
    expect(AlertStore.instance.recentEvents.first.isTest, isFalse);

    // The alarm keeps ringing, but one alert is enough.
    PlatformFakes.microphone.play(seconds: 2.5);
    await tester.pump();
    await pumpAlertIn(tester);
    expect(find.byType(AlertOverlayScreen), findsOneWidget);
    expect(AlertStore.instance.recentEvents.length, 1);

    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    expect(find.text('Sound'), findsOneWidget);
    expect(find.text('No sounds yet.'), findsNothing);
  });

  testWidgets('a switched-off sound never opens an alert', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    PlatformFakes.permissionAnswer = permissionGranted;
    AlertStore.instance.setCategoryEnabled('smoke', false);
    hearSmokeAlarm();
    await tester.pumpWidget(const AslComsApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();

    PlatformFakes.microphone.play(seconds: 2.5);
    await tester.pump();
    await pumpAlertIn(tester);
    expect(find.byType(AlertOverlayScreen), findsNothing);
    expect(AlertStore.instance.recentEvents, isEmpty);
  });

  testWidgets('the settings are still there after leaving the tab', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    PlatformFakes.permissionAnswer = permissionGranted;
    await tester.pumpWidget(const AslComsApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SwitchListTile, 'Doorbell'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider).first, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Strong'), findsOneWidget);

    await tester.tap(find.text('Dictionary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();

    expect(find.text('Listening…'), findsOneWidget);
    expect(find.text('Strong'), findsOneWidget);
    expect(AlertStore.instance.isCategoryEnabled('doorbell'), isFalse);
  });

  testWidgets('the log keeps at most fifty sounds', (
    WidgetTester tester,
  ) async {
    useTallTestScreen(tester);
    for (int index = 0; index < 55; index++) {
      AlertStore.instance.addEvent(
        SoundEvent(
          categoryId: 'siren',
          isTest: true,
          time: DateTime(2026, 5, 4, 9, 5),
        ),
      );
    }

    expect(AlertStore.instance.recentEvents.length, maximumLoggedEvents);
  });

  group('alert setting labels', () {
    test('the vibration slider has three words', () {
      expect(vibrationStrengthLabel(0.0), 'Light');
      expect(vibrationStrengthLabel(0.5), 'Medium');
      expect(vibrationStrengthLabel(1.0), 'Strong');
    });

    test('the flash slider has three words and three speeds', () {
      expect(flashSpeedLabel(0.0), 'Slow');
      expect(flashSpeedLabel(0.5), 'Normal');
      expect(flashSpeedLabel(1.0), 'Fast');
      expect(
        flashInterval(0.0).inMilliseconds > flashInterval(1.0).inMilliseconds,
        isTrue,
      );
    });

    test('a sound event shows the time with two digits', () {
      SoundEvent event = SoundEvent(
        categoryId: 'siren',
        isTest: false,
        time: DateTime(2026, 5, 4, 9, 5),
      );

      expect(event.clockTime(), '09:05');
    });
  });
}

/// Pumps the frames an alert page needs to slide fully in.
Future<void> pumpAlertIn(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 200));
}

/// Picks one category in the Test alert dropdown.
Future<void> chooseTestCategory(WidgetTester tester, String label) async {
  await tester.tap(find.byType(DropdownButton<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// Returns the background color of the flashing alert page.
Color alertBackgroundColor(WidgetTester tester) {
  Scaffold alertScaffold = tester.widget<Scaffold>(
    find.descendant(
      of: find.byType(AlertOverlayScreen),
      matching: find.byType(Scaffold),
    ),
  );
  Color? color = alertScaffold.backgroundColor;
  if (color == null) {
    return Colors.transparent;
  }
  return color;
}
