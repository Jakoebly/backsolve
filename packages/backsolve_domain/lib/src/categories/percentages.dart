import '../models/category_definition.dart';
import '../templates/percentages/l1_percent_of_easy.dart';
import '../templates/percentages/l1_what_percent_easy.dart';
import '../templates/percentages/l2_percent_of_fives.dart';
import '../templates/percentages/l2_percent_increase_round.dart';
import '../templates/percentages/l3_percent_of_any.dart';
import '../templates/percentages/l3_percent_decrease.dart';
import '../templates/percentages/l4_reverse_increase.dart';
import '../templates/percentages/l4_points_vs_percent.dart';
import '../templates/percentages/l5_reverse_discount.dart';
import '../templates/percentages/l5_net_change.dart';

/// Percentages (FR-017 position 1).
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
    percentIncreaseRoundTemplate,
    percentOfAnyTemplate,
    percentDecreaseTemplate,
    reverseIncreaseTemplate,
    pointsVsPercentTemplate,
    reverseDiscountTemplate,
    netChangeTemplate,
  ],
);
