import '../models/category_definition.dart';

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
    // L1 margins_breakeven.profit_from_margin
    // L1 margins_breakeven.margin_easy
    // L2 margins_breakeven.gross_margin
    // L2 margins_breakeven.breakeven_units_easy
    // L3 margins_breakeven.margin_from_costs
    // L3 margins_breakeven.breakeven_units
    // L4 margins_breakeven.price_for_margin
    // L4 margins_breakeven.breakeven_revenue
    // L5 margins_breakeven.margin_after_price_rise
    // L5 margins_breakeven.units_for_profit
  ],
);
