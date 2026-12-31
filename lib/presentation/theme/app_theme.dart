import 'package:flutter/material.dart';

/// THE single theme file (Constitution IV). Every value was sampled from
/// `docs/mockups_screens/*.png` — a 360 × 800 dp frame rendered at 1.2× —
/// and is documented in `specs/001-home-practice-setup/contracts/theme-tokens.md`
/// and, for the question screen,
/// `specs/003-question-answering/contracts/theme-tokens.md`.
/// Screens and widgets reference these tokens only; none of them may spell
/// out a `Color(0x…)`, a numeric `fontSize`, or a literal `EdgeInsets`.

/// Colors (theme-tokens.md §1). Exact sampled hex values.
abstract final class AppColors {
  /// The teal primary: quick start card, W8 bar, legend square, selected
  /// radio and card border, Start button.
  static const Color primary = Color(0xFF007B82);

  /// Text and icons on teal.
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// White at 85 % opacity: "60 seconds · adaptive · L4" on the teal card.
  static const Color onPrimarySubtle = Color(0xD9FFFFFF);

  /// Play circle on a teal card (= white 22 % over primary).
  static const Color onPrimaryCircle = Color(0xFF38989D);

  /// The settings pill on Practice's teal quick start card: #2E9399 sampled
  /// from `practice_list.png` (= white 18 % over [primary]).
  static const Color onPrimaryPill = Color(0xFF2E9399);

  /// The 1 dp outline of that pill: #75B8BB sampled (= white 34 % over
  /// [onPrimaryPill]).
  static const Color onPrimaryPillBorder = Color(0xFF75B8BB);

  /// Bottom-right square of the brand mark: white at 42 % (107/255) over
  /// [primary], exactly as measured in the opaque master (#6BB2B6).
  /// Feature 002, contracts/theme-tokens.md.
  static const Color mutedTeal = Color(0xFF6BB2B6);

  /// Screen background.
  static const Color background = Color(0xFFF7F8FA);

  /// Cards, nav bar, selected segment.
  static const Color surface = Color(0xFFFFFFFF);

  /// The play circle and the settings pill on Practice's white quick start
  /// card.
  static const Color surfaceMuted = Color(0xFFF2F4F7);

  /// Difficulty and Answers control track.
  static const Color segmentTrack = Color(0xFFEEF0F4);

  /// Active bottom-nav pill.
  static const Color navActivePill = Color(0xFFE8EAEE);

  /// 1 dp card borders, chart grid lines, sessions divider.
  static const Color border = Color(0xFFE3E6EC);

  /// Unselected radio ring (2 dp).
  static const Color radioRing = Color(0xFFB6BCC7);

  /// Session Setup back button fill (= primary 12 % over background).
  static const Color backButton = Color(0xFFD9E9EC);

  /// W1–W7 accuracy bars.
  static const Color barMuted = Color(0xFFCFE0E6);

  /// Titles, stat values, speed dots, legend dot, selected segment text,
  /// footer summary on white.
  static const Color ink = Color(0xFF14171C);

  /// Section labels, tagline, subtitles, helper text, week labels.
  static const Color textSecondary = Color(0xFF6B7280);

  /// Unselected segment labels.
  static const Color textSegment = Color(0xFF4F5561);

  /// Inactive nav icon + label, chevrons, "days streak" labels, "Edit" on
  /// the white settings pill.
  static const Color navInactive = Color(0xFF5D636E);

  /// Active nav icon (the active label uses [ink]).
  static const Color navActiveIcon = Color(0xFF3F4653);

  /// 1–2 dp halo around the chart's speed dots.
  static const Color speedDotRing = Color(0xFFFFFFFF);

  /// The disabled fill of every `PrimaryButton` (Submit, Start), sampled
  /// opaque from Submit in `question_empty.png`. Feature 001 had no disabled
  /// mockup and derived it; feature 003's mockups define it.
  static const Color primaryDisabled = Color(0xFF98B8B8);

  /// The pressed fill of every `PrimaryButton`: Submit in
  /// `question_submit_pressed.png`.
  static const Color primaryPressed = Color(0xFF00565C);

  /// The auto-advance bar inside "Next question": the elapsed part of the
  /// countdown, growing from the left over [primary] (sampled #005C62 from
  /// the user's countdown mockups of 2026-12-01).
  static const Color primaryCountdown = Color(0xFF005C62);

  /// "LEVEL 4" on the question card (`question_fixed.png`).
  static const Color levelLabel = Color(0xFF005C62);

  /// The empty part of the progress bar, the empty strip slices and the gaps
  /// between them (`question_fixed.png`, `question_open.png`).
  static const Color progressTrack = Color(0xFFE8EAEF);

  /// Incorrect feedback: the underline, the struck "25.0" and the
  /// "✕ Incorrect" pill in `question_incorrect.png`.
  static const Color incorrect = Color(0xFFA83634);

  /// The final-seconds clock and bar ("0:08" in
  /// `question_final_seconds.png`) and the wrong-answer slice in
  /// `question_open.png`.
  static const Color alert = Color(0xFFB63132);

  /// The "Estimation" / "Exact" pill fill (`question_fixed.png`,
  /// `question_exact.png`).
  static const Color modePill = Color(0xFFDBDEE5);

  /// The mode-pill text and the "End session" label
  /// (`question_end_session.png`).
  static const Color modePillText = Color(0xFF3A4048);

  /// "Type your answer here" in `question_empty.png`.
  static const Color placeholder = Color(0xFF9AA3B0);

  /// "Leaving now discards this session's progress." in
  /// `question_end_session.png`.
  static const Color textMuted = Color(0xFF5B6270);

  /// The end-session sheet's grab handle (`question_end_session.png`).
  static const Color sheetHandle = Color(0xFFD7DBE2);

  /// The end-session sheet's modal barrier: [ink] at 47 % (0x78), solved from
  /// #F7F8FA → #8C8D90 and #FFFFFF → #909193 under the sheet in
  /// `question_end_session.png`.
  static const Color scrim = Color(0x7814171C);
}

/// Opacities (feature 003 theme-tokens.md §2).
abstract final class AppOpacity {
  /// The dimmed keypad during feedback: the keys (#FAFAFC) and digits
  /// (#A8A9AD) of `question_correct.png` both solve to α ≈ 0.35 of the
  /// active keypad over [AppColors.background]. Also greys out the "soon"
  /// cards of the custom picker (FR-005).
  static const double disabled = 0.35;
}

/// Spacing scale in dp (theme-tokens.md §2).
abstract final class AppSpacing {
  /// Value ↔ delta gap in tiles.
  static const double xxs = 4;

  /// Session-type card gap, chart bar gap, Practice tile gap.
  static const double xs = 8;

  /// Stacked card gap, grid gap, section label → content, helper top margin.
  static const double sm = 12;

  /// Card inner padding, header icon → title gap.
  static const double md = 16;

  /// Screen horizontal padding, top padding under the safe area.
  static const double lg = 20;

  /// Content → next section label.
  static const double xl = 24;

  /// Bottom padding above the Start button / nav bar.
  static const double xxl = 32;
}

/// Element sizes in dp (theme-tokens.md §3).
abstract final class AppSizes {
  static const double appIcon = 52;
  static const double appIconRadius = 14;

  /// The brand mark inside [appIcon], scaled from the 1024 px master
  /// (squares 195 px, gap 88 px, corner radius 46 px; the mark is centred).
  static const double appIconMarkSquare = appIcon * 195 / 1024; // 9.902
  static const double appIconMarkGap = appIcon * 88 / 1024; // 4.469
  static const double appIconMarkRadius = appIcon * 46 / 1024; // 2.336

  /// Home quick start play circle.
  static const double playCircleLg = 48;

  /// Practice quick start play circle (70 px → 41.8 dp in
  /// `practice_list.png`).
  static const double playCircleSm = 42;

  /// Play glyph inside [playCircleLg] (triangle ≈ 20 px tall in home.png).
  static const double playIconLg = 28;

  /// Play glyph inside [playCircleSm] (triangle 9.6 × 11.9 dp).
  static const double playIconSm = 22;
  static const double backButton = 32;
  static const double radio = 18;
  static const double radioRing = 2;
  static const double segmentHeight = 48;
  static const double segmentInnerPadding = 4;
  static const double startButtonHeight = 53;
  static const double navBarHeight = 58;
  static const double navPillWidth = 106;
  static const double navPillHeight = 48;
  static const double chartBarWidth = 30;

  /// First grid line → bar base.
  static const double chartPlotHeight = 168;

  /// Grid line pitch.
  static const double chartGridStep = 42;
  static const double speedDot = 8;
  static const double speedDotRing = 2;
  static const double legendSwatch = 8;

  /// Category picker glyphs.
  static const double iconXs = 12;

  /// The tune glyph in a Practice settings pill (glyph 10.7 dp → a 14 dp
  /// icon box).
  static const double iconChip = 14;

  /// Bolt overline glyph, the settings pill's chevron, back arrow.
  static const double iconSm = 16;
  static const double iconNav = 22;
  static const double cardBorderWidth = 1;
  static const double selectedCardBorderWidth = 2;

  /// home.png bar base → W-label row ≈ 35 px.
  static const double chartLabelReserve = 28;

  /// Home never scrolls on a phone: its chart absorbs the screen height,
  /// growing or shrinking the plot from the mockup's [chartPlotHeight]. The
  /// plot never goes below this; only when the other blocks plus this
  /// minimum exceed the viewport (landscape, split screen, very large
  /// accessibility text) does Home scroll.
  static const double chartPlotMinHeight = 60;

  /// The plot never grows past this (the mockup's own height); on taller
  /// phones the remaining height widens the gaps between Home's blocks
  /// instead.
  static const double chartPlotMaxHeight = chartPlotHeight;

  // Question screen (feature 003 theme-tokens.md §3), measured at 1.2 px/dp
  // in docs/mockups_screens/question_*.png.

  /// The progress track, its bar and the strip slices (9 px → 7.5 dp in
  /// `question_fixed.png`); fully rounded ends.
  static const double progressTrackHeight = 8;

  /// The gap between the ten strip slices (3–4 px → 2.9 dp in
  /// `question_open.png`).
  static const double stripGap = 3;

  /// The answer row's underline (2 px → 1.7 dp).
  static const double answerUnderline = 2;

  /// The static caret's width (3–4 px → 2.5–3.3 dp); it does not blink.
  static const double caretWidth = 3;

  /// The caret beside a typed answer (34 px → 28.3 dp in
  /// `question_fixed.png`).
  static const double caretHeight = 28;

  /// The caret before the placeholder (29 px → 24.2 dp in
  /// `question_empty.png`).
  static const double caretHeightPlaceholder = 24;

  /// The "Exact" / "Estimation" pill (27 px → 22.5 dp).
  static const double modePillHeight = 22;

  /// The "✓ Correct" / "✕ Incorrect" pill (32 px → 26.7 dp in
  /// `question_correct.png`).
  static const double resultPillHeight = 26;

  /// The check and close glyphs inside the result pill.
  static const double iconPill = 14;

  /// The keypad's backspace glyph (29 px → 24.2 dp).
  static const double iconKeypad = 24;

  /// The FR-012 floor of a keypad key; keys flex above it (the mockup key
  /// measures 78 px → 65 dp).
  static const double keypadKeyMinHeight = 44;

  /// The answer row, question card → underline (89 px → 74 dp); fixed, so
  /// the screen never jumps between states.
  static const double answerRowHeight = 74;

  /// The end-session sheet's grab handle, 38 × 5 px → 31.7 × 4.2 dp in
  /// `question_end_session.png`.
  static const double sheetHandleWidth = 32;

  /// See [sheetHandleWidth].
  static const double sheetHandleHeight = 4;

  /// "Keep practicing" and "End session" (59 px → 49.2 dp in
  /// `question_end_session.png`).
  static const double sheetButtonHeight = 48;

  // Practice, measured at 1.675 px/dp in
  // docs/mockups_screens/practice_list.png (603 × 1328 px inner screen),
  // then spaced out vertically on request (2026-12-19): the mockup's
  // heights looked crunched on screen. With the six categories left after
  // Fractions to % and Estimation were removed, Practice fits a Galaxy S23
  // (360 × 780) without scrolling.

  /// The minimum height of the row holding a Practice quick start card's
  /// overline, title and play circle (mockup 46). Inside the card's `sm`
  /// padding the card is 12 + 50 + 12 + 34 + 12 = 120 dp (mockup 113).
  static const double quickStartHeaderHeight = 50;

  /// The minimum height of the settings pill on a Practice quick start
  /// card (mockup 31); kept while the summary is still empty.
  static const double quickStartPillHeight = 34;

  /// The gap between Practice's cards, and between the categories card and
  /// the bottom bar (mockup 9).
  static const double practiceCardGap = 12;

  /// The CATEGORIES label → the first row of Practice's categories card
  /// (mockup 5.7).
  static const double categoryLabelGap = 8;

  /// The minimum height of a row in Practice's categories card (mockup
  /// pitch 34.4): the most that keeps Practice on one Galaxy S23 screen.
  /// The rows grow from here to fill the screen.
  static const double categoryRowHeight = 37;

  /// The teal chevron of those rows (glyph 5.4 × 9 dp → an 18 dp icon box).
  static const double iconChevron = 18;
}

/// Corner radii in dp (theme-tokens.md §4) plus ready-made [BorderRadius]es.
abstract final class AppRadius {
  /// Chart card, the quick start cards, Practice's categories card, nav
  /// bar, nav pill.
  static const double lg = 18;

  /// Stat tiles, sessions block, session-type cards, Start button, app
  /// icon.
  static const double md = 14;

  /// Answer pills, segment thumb, back button.
  static const double sm = 8;

  /// Accuracy bar tops, legend square.
  static const double xs = 4;

  /// Difficulty and Answers tracks.
  static const double track = 12;

  /// Keypad keys (12–13 px → 10 dp in `question_fixed.png`).
  static const double key = 10;

  /// Play circles, settings pills, radio, speed dot.
  static const double full = 999;

  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius xsAll = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius trackAll = BorderRadius.all(Radius.circular(track));
  static const BorderRadius keyAll = BorderRadius.all(Radius.circular(key));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));

  /// Modal sheet: rounded top corners only.
  static const BorderRadius lgTop = BorderRadius.vertical(
    top: Radius.circular(lg),
  );
}

/// Text styles (theme-tokens.md §5). The family is the platform default
/// (`fontFamily: null` — Roboto on Android, SF on iOS).
///
/// Line heights: the tokens only fix `helper` (1.4). Flutter's default
/// Roboto line box is ≈ 1.45 × the size, which made every label → value gap
/// ~10 dp looser than the mockups; single-line styles therefore use
/// `height: 1.0` (box = font size, as measured in the images) and the
/// wrapping body/subtitle styles 1.2.
abstract final class AppTextStyles {
  /// "Backsolve", "Practice".
  static const TextStyle screenTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.0,
    color: AppColors.ink,
  );

  /// The title beside a back button: Session Setup and the question
  /// screen's session title. 18 in the mockups; one step larger on request
  /// (2026-12-01).
  static const TextStyle pageTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.ink,
  );

  /// Quick start card titles on Home and Practice (recolour with
  /// [AppColors.onPrimary] on teal).
  static const TextStyle cardTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.ink,
  );

  /// Accuracy/Speed values, session counters.
  static const TextStyle statValue = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.ink,
  );

  /// Category names in the custom session picker.
  static const TextStyle categoryName = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.ink,
  );

  /// The rows of Practice's categories card: the category names, and
  /// Multiple categories recoloured with [AppColors.primary]. Cap height
  /// 9.5 dp in `practice_list.png`; Medium, lighter than the card titles.
  static const TextStyle categoryRow = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.0,
    color: AppColors.ink,
  );

  /// Session-type card titles.
  static const TextStyle optionTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.ink,
  );

  /// Default body.
  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: AppColors.ink,
  );

  /// Card subtitles, tagline.
  static const TextStyle subtitle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// Difficulty/Answers helper lines.
  static const TextStyle helper = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  /// Uppercase section headers and in-card overlines.
  static const TextStyle sectionLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.0,
    letterSpacing: 1.5,
    color: AppColors.textSecondary,
  );

  /// Tile deltas ("+5 this week").
  static const TextStyle delta = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.primary,
  );

  /// Counter labels, axis labels, legend.
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.0,
    color: AppColors.textSecondary,
  );

  /// The settings summary and "Edit" in a Practice quick start settings
  /// pill (recolour with [AppColors.onPrimary] on teal, "Edit" with
  /// [AppColors.navInactive] on white). Cap height 7.8 dp in
  /// `practice_list.png`; Medium, like the category rows.
  static const TextStyle quickStartPill = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.0,
    color: AppColors.ink,
  );

  static const TextStyle segmentSelected = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.ink,
  );

  static const TextStyle segmentUnselected = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.0,
    color: AppColors.textSegment,
  );

  static const TextStyle navLabelActive = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.ink,
  );

  static const TextStyle navLabelInactive = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.0,
    color: AppColors.navInactive,
  );

  /// Start button.
  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.0,
    color: AppColors.onPrimary,
  );

  /// Home quick start second line.
  static const TextStyle quickStartSummary = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: AppColors.onPrimarySubtle,
  );

  // Question screen (feature 003 theme-tokens.md §6). Sizes were derived
  // from cap or digit heights (≈ 0.71 em for Roboto) in
  // docs/mockups_screens/question_*.png and calibrated against [pageTitle].

  /// The session type after the title: "(Fixed)" in `question_fixed.png`;
  /// the size follows [pageTitle].
  static const TextStyle pageTitleSuffix = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.0,
    color: AppColors.textSecondary,
  );

  /// Progress card labels: "of 20", "13 left", "6 answered", "6 correct".
  static const TextStyle progressLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.textSecondary,
  );

  /// The bold "7" of "7 of 20" and "Question 7" (`question_fixed.png`,
  /// `question_open.png`).
  static const TextStyle progressLabelStrong = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    height: 1.0,
    color: AppColors.ink,
  );

  /// The timed clock "0:41" (`question_timed.png`) with even-width digits
  /// (FR-021); recolour with [AppColors.alert] in the final seconds.
  static const TextStyle clock = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.primary,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// "LEVEL 4" on the question card (`question_fixed.png`).
  static const TextStyle levelLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.0,
    letterSpacing: 1.5,
    color: AppColors.levelLabel,
  );

  /// The question. The mockups measure 26 (line pitch 41.5 px → 34.6 dp
  /// ≈ 26 × 1.33 in `question_fixed.png`) in SemiBold; the user chose
  /// Medium (2026-12-01) and one size for every question (2026-12-30): 22, so
  /// that the longest fits a Galaxy S23 without scrolling (24 does not).
  static const TextStyle questionText = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.ink,
  );

  /// The typed and the correct answer, "33.3" in `question_fixed.png`
  /// (recolour with [AppColors.incorrect] when struck through).
  static const TextStyle answerValue = TextStyle(
    fontSize: 38,
    fontWeight: FontWeight.w800,
    height: 1.0,
    color: AppColors.ink,
  );

  /// The unit suffix "%" after the answer (`question_fixed.png`).
  static const TextStyle answerUnit = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w400,
    height: 1.0,
    color: AppColors.textSecondary,
  );

  /// "Type your answer here" (`question_empty.png`).
  static const TextStyle answerPlaceholder = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w400,
    height: 1.0,
    color: AppColors.placeholder,
  );

  /// "Estimation" / "Exact" in the mode pill (`question_fixed.png`).
  static const TextStyle modePill = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.modePillText,
  );

  /// "Correct" / "Incorrect" in the result pill (`question_correct.png`,
  /// `question_incorrect.png`).
  static const TextStyle resultPill = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 1.0,
    color: AppColors.onPrimary,
  );

  /// Keypad keys 0–9 and "." (`question_fixed.png`).
  static const TextStyle keypadDigit = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w500,
    height: 1.0,
    color: AppColors.ink,
  );

  /// "Leaving now discards this session's progress."
  /// (`question_end_session.png`).
  static const TextStyle sheetBody = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.2,
    color: AppColors.textMuted,
  );

  /// "End session" on the white outlined sheet button
  /// (`question_end_session.png`).
  static const TextStyle buttonSecondary = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.0,
    color: AppColors.modePillText,
  );
}

/// The app's [ThemeData]: Material 3 with the §1 colour-scheme mapping.
ThemeData buildAppTheme() {
  const colorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.radioRing,
    surfaceContainerLow: AppColors.surfaceMuted,
    surfaceContainerHigh: AppColors.segmentTrack,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: NoSplash.splashFactory,
    fontFamily: null,
  );
}
