import '../models/category_definition.dart';
import '../templates/margins_breakeven/l1_margin_easy.dart';
import '../templates/margins_breakeven/l1_profit_from_margin.dart';
import '../templates/margins_breakeven/l2_breakeven_units_easy.dart';
import '../templates/margins_breakeven/l2_gross_margin.dart';
import '../templates/margins_breakeven/l3_breakeven_units.dart';
import '../templates/margins_breakeven/l3_margin_from_costs.dart';
import '../templates/margins_breakeven/l4_breakeven_revenue.dart';
import '../templates/margins_breakeven/l4_price_for_margin.dart';
import '../templates/margins_breakeven/l5_margin_after_price_rise.dart';
import '../templates/margins_breakeven/l5_units_for_profit.dart';

/// Margins & Breakeven (FR-017 position 6; spec Assumptions "Category
/// naming" — the stored name follows the Practice grid, not the Session
/// Setup mockup's "Breakeven & Margin").
const marginsBreakevenCategory = CategoryDefinition(
  id: 'margins_breakeven',
  name: 'Margins & Breakeven',
  displayOrder: 5,
  // One entry per template file in src/templates/margins_breakeven/, in the row
  // order of docs/question_templates.md (Constitution III).
  templates: [
    profitFromMarginTemplate,
    marginEasyTemplate,
    grossMarginTemplate,
    breakevenUnitsEasyTemplate,
    marginFromCostsTemplate,
    breakevenUnitsTemplate,
    priceForMarginTemplate,
    breakevenRevenueTemplate,
    marginAfterPriceRiseTemplate,
    unitsForProfitTemplate,
  ],
);
