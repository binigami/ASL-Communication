// The Alerts tab: the listening switch, the live level meter, the six
// sound switches, the alert style settings, the Test alert button and the
// log of recent alerts.
//
// The listening itself lives in SoundDetectionService, not on this page,
// so it carries on while the user is on another tab. This page only starts
// and stops it and shows what it is doing.

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:final_project/data/alert_store.dart';
import 'package:final_project/data/profile_store.dart';
import 'package:final_project/data/sound_categories.dart';
import 'package:final_project/models/sound_event.dart';
import 'package:final_project/screens/alerts/alert_overlay_screen.dart';
import 'package:final_project/services/sound_detection_service.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/theme/app_theme.dart';
import 'package:final_project/widgets/app_card.dart';
import 'package:final_project/widgets/asl_header.dart';
import 'package:final_project/widgets/outlined_action_button.dart';
import 'package:final_project/widgets/section_label.dart';
import 'package:final_project/widgets/sound_meter.dart';
import 'package:final_project/widgets/tag_pill.dart';

/// The Sound Alerts page.
class SoundAlertsScreen extends StatefulWidget {
  const SoundAlertsScreen({super.key});

  @override
  State<SoundAlertsScreen> createState() => _SoundAlertsScreenState();
}

/// Holds which test sound is chosen and redraws the page after a change.
class _SoundAlertsScreenState extends State<SoundAlertsScreen> {
  /// Which category the Test alert button will show.
  String _testCategoryId = soundCategories[0].id;

  /// Switches listening on and off.
  void _toggleListening() {
    SoundDetectionService service = SoundDetectionService.instance;
    bool turnOn = !service.isWanted;
    setState(() {
      AlertStore.instance.isListening = turnOn;
    });
    if (turnOn) {
      service.start();
    } else {
      service.stop();
    }
  }

  /// Switches the blinking torch on and off.
  void _onFlashlightToggled(bool isOn) {
    setState(() {
      AlertStore.instance.setFlashlightOn(isOn);
    });
  }

  /// Switches one sound category on or off.
  void _onCategoryToggled(String categoryId, bool isEnabled) {
    setState(() {
      AlertStore.instance.setCategoryEnabled(categoryId, isEnabled);
    });
  }

  /// Keeps the vibration strength the slider was moved to.
  void _onVibrationChanged(double strength) {
    setState(() {
      AlertStore.instance.setVibrationStrength(strength);
    });
  }

  /// Keeps the flash speed the slider was moved to.
  void _onFlashSpeedChanged(double speed) {
    setState(() {
      AlertStore.instance.setFlashSpeed(speed);
    });
  }

  /// Switches the screen flash on and off.
  void _onScreenFlashToggled(bool isOn) {
    setState(() {
      AlertStore.instance.setScreenFlashOn(isOn);
    });
  }

  /// Switches the category of the Test alert menu.
  void _onTestCategoryChanged(String? categoryId) {
    if (categoryId == null) {
      return;
    }
    setState(() {
      _testCategoryId = categoryId;
    });
  }

  /// Opens the flashing alert page, then refreshes the log underneath.
  Future<void> _openTestAlert() async {
    SoundCategory? category = findSoundCategory(_testCategoryId);
    if (category == null) {
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (BuildContext routeContext) {
          // category is not null here, because of the check above.
          return AlertOverlayScreen(category: category);
        },
      ),
    );
    if (!mounted) {
      return;
    }
    // The alert page added a line to the log, so the list is redrawn.
    setState(() {});
  }

  /// Asks the user to confirm before the log is emptied.
  void _confirmClearLog() {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Clear the log?'),
          content: const Text('This removes every sound from the list.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => _clearLog(dialogContext),
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
  }

  /// Closes the dialog and empties the log.
  void _clearLog(BuildContext dialogContext) {
    Navigator.pop(dialogContext);
    AlertStore.instance.clearLog();
    // The list reads the store, so an empty setState redraws it.
    setState(() {});
  }

  /// Returns the status line under the listening button.
  String _listeningStatus(SoundListeningStatus status) {
    switch (status) {
      case SoundListeningStatus.starting:
        return 'Starting the microphone…';
      case SoundListeningStatus.listening:
        return 'Listening…';
      case SoundListeningStatus.paused:
        return 'Paused while another feature uses the microphone';
      case SoundListeningStatus.denied:
        return 'Microphone permission needed';
      case SoundListeningStatus.deniedForever:
        return 'Microphone is turned off for ASL Coms';
      case SoundListeningStatus.unavailable:
        return 'The microphone is not available on this device';
      case SoundListeningStatus.off:
        return 'Not listening';
    }
  }

  /// Returns the line under the status, which explains what to do next.
  String _listeningHint(SoundListeningStatus status) {
    if (status == SoundListeningStatus.denied) {
      return 'ASL Coms listens for alarms, sirens and the doorbell. '
          'Nothing is recorded or sent anywhere.';
    }
    if (status == SoundListeningStatus.deniedForever) {
      return 'Turn the microphone on in Settings, then come back.';
    }
    return 'Works on every tab while ASL Coms is open. '
        'Nothing is recorded or sent anywhere.';
  }

  /// Returns the extra button for a refused permission, or null.
  Widget? _permissionAction(SoundListeningStatus status) {
    if (status == SoundListeningStatus.denied) {
      return TextButton(
        onPressed: SoundDetectionService.instance.start,
        child: const Text('Allow'),
      );
    }
    if (status == SoundListeningStatus.deniedForever) {
      return TextButton(
        onPressed: () => openAppSettings(),
        child: const Text('Open settings'),
      );
    }
    return null;
  }

  /// Builds the big listening button and the line that says what the
  /// microphone is doing.
  Widget _buildListeningCard() {
    return ValueListenableBuilder<SoundListeningStatus>(
      valueListenable: SoundDetectionService.instance.status,
      builder: (BuildContext context, SoundListeningStatus status, Widget? _) {
        bool isWanted = SoundDetectionService.instance.isWanted;
        bool isLive = status == SoundListeningStatus.listening;
        Widget? action = _permissionAction(status);
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: SectionLabel(text: 'Sound detection')),
                  if (isLive) const TagPill(text: 'Live'),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _toggleListening,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isWanted
                        ? AppColors.primaryDark
                        : AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 64),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: appFontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: Icon(isWanted ? Icons.hearing_disabled : Icons.hearing),
                  label: Text(isWanted ? 'Stop listening' : 'Start listening'),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _listeningStatus(status),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _listeningHint(status),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              ?action,
            ],
          ),
        );
      },
    );
  }

  /// Builds the level meter card. Only the meter rebuilds when a new level
  /// arrives, about twelve times a second, not the whole page.
  Widget _buildMeterCard() {
    SoundDetectionService service = SoundDetectionService.instance;
    bool showDetails = ProfileStore.instance.currentProfile.developerMode;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel(text: 'Sound level'),
          const SizedBox(height: 10),
          ValueListenableBuilder<List<double>>(
            valueListenable: service.levels,
            builder: (BuildContext context, List<double> levels, Widget? _) {
              return SoundMeter(levels: levels);
            },
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<SoundListeningStatus>(
            valueListenable: service.status,
            builder:
                (BuildContext context, SoundListeningStatus status, Widget? _) {
                  String text = 'Start listening to see the level.';
                  if (status == SoundListeningStatus.listening) {
                    text = 'Live level from the microphone.';
                  }
                  return Text(
                    text,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  );
                },
          ),
          // Developers tuning the thresholds want to see what YAMNet hears.
          if (showDetails)
            ValueListenableBuilder<String>(
              valueListenable: service.loudestSound,
              builder: (BuildContext context, String sound, Widget? _) {
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    sound.isEmpty ? 'Hearing: —' : 'Hearing: $sound',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  /// Builds one switch row of the category list.
  Widget _buildCategorySwitch(SoundCategory category) {
    return SwitchListTile(
      value: AlertStore.instance.isCategoryEnabled(category.id),
      onChanged: (bool isEnabled) => _onCategoryToggled(category.id, isEnabled),
      title: Text(category.label),
      secondary: Icon(category.icon, color: category.color),
      contentPadding: EdgeInsets.zero,
    );
  }

  /// Builds the card with one switch per sound category.
  Widget _buildCategoriesCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel(text: 'Sounds to watch'),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: soundCategories.length,
            itemBuilder: (BuildContext listContext, int index) {
              return _buildCategorySwitch(soundCategories[index]);
            },
          ),
        ],
      ),
    );
  }

  /// Builds one labelled slider of the alert style card.
  Widget _buildSliderRow(
    String title,
    String valueLabel,
    double value,
    void Function(double) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              valueLabel,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Slider(value: value, onChanged: onChanged),
      ],
    );
  }

  /// Builds the alert style card with the sliders and the two switches.
  Widget _buildAlertStyleCard() {
    AlertStore store = AlertStore.instance;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel(text: 'Alert style'),
          const SizedBox(height: 6),
          _buildSliderRow(
            'Vibration strength',
            vibrationStrengthLabel(store.vibrationStrength),
            store.vibrationStrength,
            _onVibrationChanged,
          ),
          _buildSliderRow(
            'Flash speed',
            flashSpeedLabel(store.flashSpeed),
            store.flashSpeed,
            _onFlashSpeedChanged,
          ),
          SwitchListTile(
            value: store.screenFlashOn,
            onChanged: _onScreenFlashToggled,
            title: const Text('Screen flash'),
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            value: store.flashlightOn,
            onChanged: _onFlashlightToggled,
            title: const Text('Flashlight'),
            subtitle: const Text('Blinks the torch with the screen'),
            contentPadding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  /// Builds the menu entries of the Test alert dropdown.
  List<DropdownMenuItem<String>> _buildTestCategoryItems() {
    List<DropdownMenuItem<String>> items = [];
    for (SoundCategory category in soundCategories) {
      items.add(
        DropdownMenuItem<String>(
          value: category.id,
          child: Text(category.label),
        ),
      );
    }
    return items;
  }

  /// Builds the Test alert card.
  Widget _buildTestAlertCard() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel(text: 'Test alert'),
          const SizedBox(height: 4),
          const Text(
            'See and feel what an alert looks like before you need it.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButton<String>(
              value: _testCategoryId,
              onChanged: _onTestCategoryChanged,
              items: _buildTestCategoryItems(),
              isExpanded: true,
              underline: const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedActionButton(
              label: 'Test alert',
              icon: Icons.notifications_active_outlined,
              onPressed: _openTestAlert,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds one line of the recent sounds log.
  Widget _buildLogRow(SoundEvent event) {
    SoundCategory? category = findSoundCategory(event.categoryId);
    IconData icon = Icons.volume_up_outlined;
    Color color = AppColors.textMuted;
    if (category != null) {
      // The category is known, so its own icon and color are used.
      icon = category.icon;
      color = category.color;
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(soundCategoryLabel(event.categoryId)),
      subtitle: Text(event.clockTime()),
      trailing: _buildLogTag(event),
    );
  }

  /// Builds the small tag that says a line came from a test alert.
  Widget _buildLogTag(SoundEvent event) {
    if (event.isTest) {
      return const TagPill(text: 'Test');
    }
    return const TagPill(text: 'Sound');
  }

  /// Builds the recent sounds log card.
  Widget _buildLogCard() {
    List<SoundEvent> events = AlertStore.instance.recentEvents;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel(text: 'Recent sounds'),
          const SizedBox(height: 4),
          if (events.isEmpty)
            const Text(
              'No sounds yet.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          if (events.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: events.length,
              separatorBuilder: (BuildContext listContext, int index) {
                return const Divider();
              },
              itemBuilder: (BuildContext listContext, int index) {
                return _buildLogRow(events[index]);
              },
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedActionButton(
              label: 'Clear log',
              icon: Icons.delete_outline,
              onPressed: _confirmClearLog,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the scrolling body under the page header.
  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildListeningCard(),
          const SizedBox(height: 12),
          _buildMeterCard(),
          const SizedBox(height: 12),
          _buildCategoriesCard(),
          const SizedBox(height: 12),
          _buildAlertStyleCard(),
          const SizedBox(height: 12),
          _buildTestAlertCard(),
          const SizedBox(height: 12),
          _buildLogCard(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Reading the route makes this page rebuild when an alert page on top
    // of it closes, so an alert heard on another tab is already in the log.
    ModalRoute.of(context);
    return Column(
      children: [
        const AslHeader(title: 'Sound Alerts', pageKey: 'alerts'),
        Expanded(child: _buildBody()),
      ],
    );
  }
}
