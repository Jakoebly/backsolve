import '../models/category_definition.dart';

/// Growth & CAGR (FR-017 position 5).
const growthCagrCategory = CategoryDefinition(
  id: 'growth_cagr',
  name: 'Growth & CAGR',
  displayOrder: 4,
  // One entry per template file in src/templates/growth_cagr/, in the row
  // order of docs/question_templates.md (Constitution III).
  templates: [
    // L1 growth_cagr.growth_rate_round
    // L1 growth_cagr.next_year_size
    // L2 growth_cagr.rule_of_72
    // L2 growth_cagr.two_year_value
    // L3 growth_cagr.growth_needed
    // L3 growth_cagr.two_year_total
    // L4 growth_cagr.growth_rate_decimal
    // L4 growth_cagr.cagr_exact
    // L5 growth_cagr.cagr_three_years
    // L5 growth_cagr.implied_start
  ],
);
