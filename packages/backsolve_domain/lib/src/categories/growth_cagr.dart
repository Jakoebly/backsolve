import '../models/category_definition.dart';
import '../templates/growth_cagr/l1_growth_rate_round.dart';
import '../templates/growth_cagr/l1_next_year_size.dart';
import '../templates/growth_cagr/l2_rule_of_72.dart';
import '../templates/growth_cagr/l2_two_year_value.dart';
import '../templates/growth_cagr/l3_growth_needed.dart';
import '../templates/growth_cagr/l3_two_year_total.dart';
import '../templates/growth_cagr/l4_growth_rate_decimal.dart';
import '../templates/growth_cagr/l4_cagr_exact.dart';
import '../templates/growth_cagr/l5_cagr_three_years.dart';
import '../templates/growth_cagr/l5_implied_start.dart';

/// Growth & CAGR (FR-017 position 5).
const growthCagrCategory = CategoryDefinition(
  id: 'growth_cagr',
  name: 'Growth & CAGR',
  displayOrder: 4,
  // One entry per template file in src/templates/growth_cagr/, in the row
  // order of docs/question_templates.md (Constitution III).
  templates: [
    growthRateRoundTemplate,
    nextYearSizeTemplate,
    ruleOf72Template,
    twoYearValueTemplate,
    growthNeededTemplate,
    twoYearTotalTemplate,
    growthRateDecimalTemplate,
    cagrExactTemplate,
    cagrThreeYearsTemplate,
    impliedStartTemplate,
  ],
);
