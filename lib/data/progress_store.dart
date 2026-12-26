// The one shared record of how the user is doing in the Learn quizzes.
// The quiz tab writes one attempt here when a quiz ends and counts a
// mistake for every sign the user got wrong. The Progress tab reads it all
// back. Both lists are kept on the phone, so the progress figures still
// mean something after a restart.

import 'dart:async';

import 'package:final_project/data/json_read.dart';
import 'package:final_project/data/storage_service.dart';

/// One finished quiz.
class QuizAttempt {
  const QuizAttempt({
    required this.category,
    required this.difficulty,
    required this.score,
    required this.total,
  });

  /// 'alphabet', 'greetings' or 'everyday'.
  final String category;

  /// 'beginner' or 'intermediate'.
  final String difficulty;

  /// How many questions the user answered correctly.
  final int score;

  /// How many questions the quiz had.
  final int total;

  /// Turns the attempt into the map that gets saved.
  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'difficulty': difficulty,
      'score': score,
      'total': total,
    };
  }

  /// Rebuilds an attempt from a saved map.
  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    return QuizAttempt(
      category: jsonString(json, 'category', 'alphabet'),
      difficulty: jsonString(json, 'difficulty', 'beginner'),
      score: jsonInt(json, 'score', 0),
      total: jsonInt(json, 'total', 0),
    );
  }
}

/// Keeps the finished quizzes and the mistakes per sign.
class ProgressStore {
  // The one shared copy of the progress for the whole app.
  static final ProgressStore instance = ProgressStore._internal();
  ProgressStore._internal();

  /// Every quiz the user finished, oldest first.
  final List<QuizAttempt> attempts = [];

  /// How many times each sign was answered wrongly, keyed by sign id.
  final Map<String, int> mistakesBySignId = {};

  /// Reads the saved attempts and mistakes back.
  Future<void> load() async {
    StorageService storage = StorageService.instance;

    attempts.clear();
    List<dynamic> savedAttempts = storage.readJsonArray(
      StorageKeys.quizAttempts,
    );
    for (Map<String, dynamic> json in jsonObjectList(savedAttempts)) {
      attempts.add(QuizAttempt.fromJson(json));
    }

    mistakesBySignId.clear();
    Map<String, dynamic> savedMistakes = storage.readJsonObject(
      StorageKeys.signMistakes,
    );
    for (String signId in savedMistakes.keys) {
      Object? count = savedMistakes[signId];
      if (count is int) {
        mistakesBySignId[signId] = count;
      }
    }
  }

  /// Writes the attempts and the mistakes to the phone.
  Future<void> save() async {
    StorageService storage = StorageService.instance;

    List<dynamic> attemptMaps = [];
    for (QuizAttempt attempt in attempts) {
      attemptMaps.add(attempt.toJson());
    }
    await storage.writeJsonArray(StorageKeys.quizAttempts, attemptMaps);

    Map<String, dynamic> mistakeMap = {};
    for (String signId in mistakesBySignId.keys) {
      mistakeMap[signId] = mistakeCountFor(signId);
    }
    await storage.writeJsonObject(StorageKeys.signMistakes, mistakeMap);
  }

  /// Saves one finished quiz.
  void addAttempt(QuizAttempt attempt) {
    attempts.add(attempt);
    unawaited(save());
  }

  /// Counts one more wrong answer for this sign.
  void addMistake(String signId) {
    int currentCount = mistakeCountFor(signId);
    mistakesBySignId[signId] = currentCount + 1;
    unawaited(save());
  }

  /// Returns how many times this sign was answered wrongly.
  int mistakeCountFor(String signId) {
    int? count = mistakesBySignId[signId];
    if (count != null) {
      return count;
    }
    return 0;
  }

  /// Returns the best score of all attempts, or 0 when there are none.
  int bestScore() {
    int best = 0;
    for (QuizAttempt attempt in attempts) {
      if (attempt.score > best) {
        best = attempt.score;
      }
    }
    return best;
  }

  /// Returns the average accuracy over every attempt, as a percentage.
  int averageAccuracyPercent() {
    int totalScore = 0;
    int totalQuestions = 0;
    for (QuizAttempt attempt in attempts) {
      totalScore = totalScore + attempt.score;
      totalQuestions = totalQuestions + attempt.total;
    }
    if (totalQuestions == 0) {
      return 0;
    }
    return (totalScore * 100 / totalQuestions).round();
  }

  /// Returns the sign ids with the most wrong answers, worst first, at most
  /// howMany of them. A plain selection sort is used, because the list is
  /// never longer than the 46 signs of the dictionary.
  List<String> weakestSignIds(int howMany) {
    List<String> signIds = [];
    for (String signId in mistakesBySignId.keys) {
      signIds.add(signId);
    }
    for (int outer = 0; outer < signIds.length; outer++) {
      int worstIndex = outer;
      for (int inner = outer + 1; inner < signIds.length; inner++) {
        if (mistakeCountFor(signIds[inner]) >
            mistakeCountFor(signIds[worstIndex])) {
          worstIndex = inner;
        }
      }
      String moved = signIds[outer];
      signIds[outer] = signIds[worstIndex];
      signIds[worstIndex] = moved;
    }
    List<String> worst = [];
    for (int index = 0; index < signIds.length && index < howMany; index++) {
      worst.add(signIds[index]);
    }
    return worst;
  }

  /// Forgets every attempt and every mistake, on screen and on the phone.
  /// The Reset progress button on the Learn Progress tab uses this.
  void resetProgress() {
    attempts.clear();
    mistakesBySignId.clear();
    StorageService storage = StorageService.instance;
    unawaited(storage.remove(StorageKeys.quizAttempts));
    unawaited(storage.remove(StorageKeys.signMistakes));
  }

  /// Forgets everything in memory only, without touching the phone. The
  /// tests call this in setUp.
  void clearAll() {
    attempts.clear();
    mistakesBySignId.clear();
  }
}
