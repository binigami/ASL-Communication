// Turns YAMNet's 521 scores into "the doorbell rang". YAMNet knows the
// AudioSet sounds by name ("Smoke detector, smoke alarm", "Ding-dong", …);
// each of our six categories listens to a few of those names.
//
// A category only fires when its score is high enough in enough windows in
// a row, so a single loud clatter does not set off a siren alert, and after
// it fires it waits [cooldown] before firing again, so a ringing alarm does
// not open a new alert every half second.
//
// Plain Dart, unit tested in test/sound_detection_test.dart.

/// Which AudioSet names belong to one of our categories, and how sure
/// YAMNet must be before an alert opens.
class SoundRule {
  const SoundRule({
    required this.categoryId,
    required this.labels,
    required this.threshold,
    required this.requiredHits,
  });

  /// One of the ids in sound_categories.dart, for example 'doorbell'.
  final String categoryId;

  /// The AudioSet display names that count as this sound.
  final List<String> labels;

  /// The score, from 0 to 1, a window must reach.
  final double threshold;

  /// How many windows in a row must reach it. Windows are half a second
  /// apart, so 2 means the sound lasted about 1.5 seconds.
  final int requiredHits;
}

/// The rules for the six categories. Long sounds (alarms, sirens, crying,
/// shouting) need two windows; short ones (a ding-dong, a knock) need one,
/// with a slightly higher score instead.
const List<SoundRule> soundRules = [
  SoundRule(
    categoryId: 'smoke',
    labels: ['Smoke detector, smoke alarm', 'Fire alarm'],
    threshold: 0.30,
    requiredHits: 2,
  ),
  SoundRule(
    categoryId: 'siren',
    labels: [
      'Siren',
      'Civil defense siren',
      'Police car (siren)',
      'Ambulance (siren)',
      'Fire engine, fire truck (siren)',
      'Emergency vehicle',
    ],
    threshold: 0.30,
    requiredHits: 2,
  ),
  SoundRule(
    categoryId: 'doorbell',
    labels: ['Doorbell', 'Ding-dong'],
    threshold: 0.35,
    requiredHits: 1,
  ),
  SoundRule(
    categoryId: 'knocking',
    labels: ['Knock'],
    threshold: 0.40,
    requiredHits: 1,
  ),
  SoundRule(
    categoryId: 'baby',
    labels: ['Baby cry, infant cry'],
    threshold: 0.35,
    requiredHits: 2,
  ),
  SoundRule(
    categoryId: 'shouting',
    labels: ['Shout', 'Yell', 'Screaming', 'Children shouting', 'Bellow'],
    threshold: 0.40,
    requiredHits: 2,
  ),
];

/// One sound the detector is sure about.
class SoundDetection {
  const SoundDetection({required this.categoryId, required this.score});

  /// Which category fired.
  final String categoryId;

  /// The category's score in the window that fired it, from 0 to 1.
  final double score;
}

/// Watches the stream of YAMNet scores and decides when to alert.
class SoundEventDetector {
  SoundEventDetector({
    required List<String> labels,
    this.rules = soundRules,
    this.cooldown = const Duration(seconds: 15),
  }) {
    for (SoundRule rule in rules) {
      List<int> indexes = [];
      for (String name in rule.labels) {
        int index = labels.indexOf(name);
        // A name the label file does not have is skipped, so a different
        // YAMNet build with renamed classes cannot crash the app.
        if (index >= 0) {
          indexes.add(index);
        }
      }
      _labelIndexes[rule.categoryId] = indexes;
    }
  }

  /// The rules being followed.
  final List<SoundRule> rules;

  /// How long one category stays quiet after it fired.
  final Duration cooldown;

  /// For each category, the positions of its labels in YAMNet's output.
  final Map<String, List<int>> _labelIndexes = {};

  /// For each category, how many windows in a row reached the threshold.
  final Map<String, int> _hits = {};

  /// For each category, when it last fired.
  final Map<String, DateTime> _lastFired = {};

  /// Returns a category's score in one window: the highest score of its
  /// labels.
  double categoryScore(String categoryId, List<double> scores) {
    double best = 0;
    for (int index in _labelIndexes[categoryId] ?? const <int>[]) {
      if (index < scores.length && scores[index] > best) {
        best = scores[index];
      }
    }
    return best;
  }

  /// Takes the scores of one window. Returns the detection to alert about,
  /// or null. [isEnabled] says which categories the user switched on; a
  /// switched-off category is ignored completely.
  SoundDetection? add(
    List<double> scores,
    DateTime now,
    bool Function(String categoryId) isEnabled,
  ) {
    SoundDetection? best;
    for (SoundRule rule in rules) {
      String id = rule.categoryId;
      double score = categoryScore(id, scores);
      if (!isEnabled(id) || score < rule.threshold) {
        _hits[id] = 0;
        continue;
      }
      int hits = (_hits[id] ?? 0) + 1;
      _hits[id] = hits;
      if (hits < rule.requiredHits) {
        continue;
      }
      DateTime? lastFired = _lastFired[id];
      if (lastFired != null && now.difference(lastFired) < cooldown) {
        continue;
      }
      if (best == null || score > best.score) {
        best = SoundDetection(categoryId: id, score: score);
      }
    }
    if (best != null) {
      _lastFired[best.categoryId] = now;
      _hits[best.categoryId] = 0;
    }
    return best;
  }

  /// Forgets the streaks and the cool-downs, for example after a restart.
  void reset() {
    _hits.clear();
    _lastFired.clear();
  }
}
