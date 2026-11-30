/// How answers are judged (FR-016): [exact] against the expected answer
/// rounded to its displayed precision, [estimation] within
/// `estimationTolerance` (±2 %) of the unrounded value. The rules live in
/// `judge` (`questions/judging.dart`); the enum carries no tolerance value.
enum AnswerMode { exact, estimation }
