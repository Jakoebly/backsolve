import '../models/category_definition.dart';
import '../templates/percentages/l1_percent_of_easy.dart';
import '../templates/percentages/l1_what_percent_easy.dart';
import '../templates/percentages/l2_percent_of_fives.dart';
import '../templates/percentages/l2_whole_from_part.dart';
import '../templates/percentages/l3_percent_of_any.dart';
import '../templates/percentages/l3_percent_decrease.dart';
import '../templates/percentages/l4_reverse_increase.dart';
import '../templates/percentages/l4_points_vs_percent.dart';
import '../templates/percentages/l5_reverse_discount.dart';
import '../templates/percentages/l5_net_change.dart';

/// Percentages (position 1).
///
/// Planned: fraction → percent questions, since the "Fractions to %"
/// category was folded in here (2026-12-19) before it had any. Two or so
/// more templates, harder with the level: halves, quarters, fifths and
/// tenths at L1 (1/4 → 25 %), eighths and thirds at L2–L3 (3/8 → 37.5 %,
/// 2/3 → 66.7 %), sevenths, ninths and sixteenths at L4–L5 (3/7 → 42.9 %,
/// 5/16 → 31.3 %). Each is one file in `src/templates/percentages/` plus a
/// row in `docs/question_templates.md` and an entry below.
const percentagesCategory = CategoryDefinition(
  id: 'percentages',
  name: 'Percentages',
  displayOrder: 0,
  // One entry per template file in src/templates/percentages/, in the row
  // order of docs/question_templates.md (Constitution III).
  templates: [
    percentOfEasyTemplate,
    whatPercentEasyTemplate,
    percentOfFivesTemplate,
    wholeFromPartTemplate,
    percentOfAnyTemplate,
    percentDecreaseTemplate,
    reverseIncreaseTemplate,
    pointsVsPercentTemplate,
    reverseDiscountTemplate,
    netChangeTemplate,
  ],
);
