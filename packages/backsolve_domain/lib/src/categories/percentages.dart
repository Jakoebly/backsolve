import '../models/category_definition.dart';

/// Percentages (FR-017 position 1).
const percentagesCategory = CategoryDefinition(
  id: 'percentages',
  name: 'Percentages',
  displayOrder: 0,
  // One entry per template file in src/templates/percentages/, in the row
  // order of docs/question_templates.md (Constitution III).
  templates: [
    // L1 percentages.percent_of_easy
    // L1 percentages.what_percent_easy
    // L2 percentages.percent_of_fives
    // L2 percentages.percent_increase_round
    // L3 percentages.percent_of_any
    // L3 percentages.percent_decrease
    // L4 percentages.reverse_increase
    // L4 percentages.points_vs_percent
    // L5 percentages.reverse_discount
    // L5 percentages.net_change
  ],
);
