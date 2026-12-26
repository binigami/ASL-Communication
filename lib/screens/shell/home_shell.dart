// The main screen of the app. It holds the six-tab bottom navigation bar
// and swaps the body when the user taps a tab. The app starts on the
// Translate tab, the front page of ASL Coms. It also lends its tab
// switching method to TabNavigator, so a pushed screen can send the user to
// another tab. And it is where a sound heard by SoundDetectionService turns
// into the flashing alert screen, and an incoming call into the ringing
// screen, whichever tab is open at the time.
//
// A tab is built the first time it is opened and then kept alive behind an
// Offstage, so coming back to it finds the scroll position and a half
// finished quiz exactly where they were left. Offstage is used instead of
// IndexedStack on purpose: IndexedStack keeps every hidden page laid out and
// painted at zero opacity, while an offstage page costs nothing until it is
// shown again.

import 'package:flutter/material.dart';

import 'package:final_project/data/tab_navigator.dart';
import 'package:final_project/data/sound_categories.dart';
import 'package:final_project/data/tap_feedback.dart';
import 'package:final_project/screens/alerts/alert_overlay_screen.dart';
import 'package:final_project/screens/alerts/sound_alerts_screen.dart';
import 'package:final_project/screens/connect/incoming_call_screen.dart';
import 'package:final_project/screens/connect/connect_screen.dart';
import 'package:final_project/screens/dictionary/dictionary_screen.dart';
import 'package:final_project/screens/learn/learn_screen.dart';
import 'package:final_project/screens/sos/sos_screen.dart';
import 'package:final_project/screens/translate/live_translator_screen.dart';
import 'package:final_project/services/call_service.dart';
import 'package:final_project/services/sound_detection_service.dart';
import 'package:final_project/services/sound_event_detector.dart';
import 'package:final_project/theme/app_colors.dart';

/// The tab the app opens on. 1 is Translate, the front page.
const int translateTabIndex = 1;

/// The app shell with the six tabs of ASL Coms.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

/// Holds which of the six tabs is open and which ones have been built.
class _HomeShellState extends State<HomeShell> {
  /// Which tab is open.
  int _selectedIndex = translateTabIndex;

  /// The tabs the user has opened at least once. Only these are built, so
  /// starting the app does not construct all six pages at once.
  final Set<int> _visitedIndexes = {translateTabIndex};

  @override
  void initState() {
    super.initState();
    // Other screens cannot reach this state object, so the tab switching
    // method is handed to TabNavigator, which every screen can read.
    TabNavigator.instance.goToTab = _onTabSelected;
    SoundDetectionService.instance.onDetection = _showSoundAlert;
    CallService.instance.attach();
    CallService.instance.onIncomingCall = _showIncomingCall;
  }

  @override
  void dispose() {
    // The method belongs to a state object that is going away, so it must
    // not be left behind in TabNavigator.
    TabNavigator.instance.goToTab = null;
    SoundDetectionService.instance.onDetection = null;
    CallService.instance.onIncomingCall = null;
    super.dispose();
  }

  /// Remembers the tab the user tapped and rebuilds the body.
  void _onTabSelected(int index) {
    if (index != _selectedIndex) {
      // A deaf user does not hear the phone's own tap sound, so the tick
      // confirms that the tab actually changed.
      tapFeedback();
    }
    setState(() {
      _selectedIndex = index;
      _visitedIndexes.add(index);
    });
  }

  /// Opens the flashing alert for a sound the microphone heard. If an alert
  /// is already on screen, the new one is not stacked on top of it.
  void _showSoundAlert(SoundDetection detection) {
    if (!mounted || AlertOverlayScreen.isShowing) {
      return;
    }
    SoundCategory? category = findSoundCategory(detection.categoryId);
    if (category == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (BuildContext routeContext) {
          return AlertOverlayScreen(category: category, isTest: false);
        },
      ),
    );
  }

  /// Opens the ringing screen for an incoming call, over any tab.
  void _showIncomingCall(ActiveCall call) {
    if (!mounted) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (BuildContext routeContext) {
          return IncomingCallScreen(call: call);
        },
      ),
    );
  }

  /// Returns the page that belongs to one tab index.
  Widget _pageForIndex(int index) {
    if (index == 0) {
      return const ConnectScreen();
    }
    if (index == 1) {
      return const LiveTranslatorScreen();
    }
    if (index == 2) {
      return const LearnScreen();
    }
    if (index == 3) {
      return const DictionaryScreen();
    }
    if (index == 4) {
      return const SosScreen();
    }
    return const SoundAlertsScreen();
  }

  /// Wraps one tab so it keeps its state while another tab is on screen.
  /// A hidden tab is taken out of the layout and its animations are stopped,
  /// but its State object, and with it the scroll position and any half
  /// finished quiz, stays alive.
  Widget _buildKeptAlivePage(int index) {
    bool isSelected = index == _selectedIndex;
    return Offstage(
      offstage: !isSelected,
      child: TickerMode(enabled: isSelected, child: _pageForIndex(index)),
    );
  }

  /// Builds the body: every tab the user has opened so far, with only the
  /// selected one on screen.
  Widget _buildBody() {
    List<Widget> pages = [];
    for (int index = 0; index < 6; index++) {
      if (_visitedIndexes.contains(index)) {
        pages.add(_buildKeptAlivePage(index));
      }
    }
    return Stack(children: pages);
  }

  /// Builds the six destinations of the bottom navigation bar.
  List<NavigationDestination> _buildDestinations() {
    return const [
      NavigationDestination(icon: Icon(Icons.forum_outlined), label: 'Connect'),
      NavigationDestination(
        icon: Icon(Icons.sign_language),
        label: 'Translate',
      ),
      NavigationDestination(icon: Icon(Icons.school_outlined), label: 'Learn'),
      NavigationDestination(
        icon: Icon(Icons.menu_book_outlined),
        label: 'Dictionary',
      ),
      // The SOS icon stays red in every state, so it is easy to find fast.
      NavigationDestination(
        icon: Icon(Icons.sos, color: AppColors.danger),
        selectedIcon: Icon(Icons.sos, color: AppColors.danger),
        label: 'SOS',
      ),
      NavigationDestination(icon: Icon(Icons.hearing), label: 'Alerts'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _buildBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onTabSelected,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: _buildDestinations(),
      ),
    );
  }
}
