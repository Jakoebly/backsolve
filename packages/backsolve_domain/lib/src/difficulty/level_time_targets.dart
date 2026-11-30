import '../models/difficulty_level.dart';

/// The adaptive time target per level: an answer counts toward moving up
/// only when it is correct and submitted within its level's target,
/// inclusive (FR-030, research R-03).
///
/// This map is THE one named place for the five values (FR-031): retune
/// them here and nothing else changes. The time is the question's answering
/// time, which excludes the end-session sheet and the app in the background
/// (research R-07).
const Map<DifficultyLevel, Duration> levelTimeTargets = {
  DifficultyLevel.l1: Duration(seconds: 10),
  DifficultyLevel.l2: Duration(seconds: 15),
  DifficultyLevel.l3: Duration(seconds: 20),
  DifficultyLevel.l4: Duration(seconds: 25),
  DifficultyLevel.l5: Duration(seconds: 30),
};
