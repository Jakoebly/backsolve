import 'package:backsolve/app.dart';
import 'package:backsolve/data/database/app_database.dart';
import 'package:backsolve/data/seed/seeder.dart';
import 'package:backsolve/presentation/navigation/app_router.dart';
import 'package:backsolve/presentation/navigation/app_routes.dart';
import 'package:backsolve/presentation/navigation/session_route_params.dart';
import 'package:backsolve/presentation/providers/database_providers.dart';
import 'package:backsolve/presentation/providers/session_runtime_providers.dart';
import 'package:backsolve/presentation/screens/session/question_screen.dart';
import 'package:backsolve/presentation/screens/session/session_end_screen.dart';
import 'package:backsolve/presentation/screens/session_setup/unknown_preset_screen.dart';
import 'package:backsolve_domain/backsolve_domain.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/recording_answer_feedback.dart';

/// Every [GoRoute] in the table, including those nested in shell branches.
List<GoRoute> collectGoRoutes(Iterable<RouteBase> routes) => [
  for (final route in routes) ...[
    if (route is GoRoute) route,
    ...collectGoRoutes(route.routes),
  ],
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('appRouter (contracts/routes.md "Verification")', () {
    test('declares exactly the five named routes with their paths', () {
      final routes = collectGoRoutes(appRouter.configuration.routes);
      expect(routes, hasLength(5));
      expect(
        {for (final route in routes) route.name: route.path},
        {
          AppRoutes.home: AppRoutes.homePath,
          AppRoutes.practice: AppRoutes.practicePath,
          AppRoutes.sessionSetup: AppRoutes.sessionSetupPath,
          AppRoutes.session: AppRoutes.sessionPath,
          AppRoutes.sessionEnd: AppRoutes.sessionEndPath,
        },
      );
      expect(
        {
          AppRoutes.home,
          AppRoutes.practice,
          AppRoutes.sessionSetup,
          AppRoutes.session,
          AppRoutes.sessionEnd,
        },
        {'home', 'practice', 'sessionSetup', 'session', 'sessionEnd'},
      );
      expect(
        [
          AppRoutes.homePath,
          AppRoutes.practicePath,
          AppRoutes.sessionSetupPath,
          AppRoutes.sessionPath,
          AppRoutes.sessionEndPath,
        ],
        ['/', '/practice', '/session-setup', '/session', '/session-end'],
      );
    });

    test('home and practice are shell branches; sessionSetup, session and '
        'sessionEnd are top-level, outside the shell (FR-007)', () {
      final topLevel = appRouter.configuration.routes;
      expect(topLevel, hasLength(4));
      final shell = topLevel.whereType<StatefulShellRoute>().single;
      expect(shell.branches, hasLength(2));
      expect(
        shell.branches
            .map((b) => b.routes.whereType<GoRoute>().single.name)
            .toList(),
        [AppRoutes.home, AppRoutes.practice],
      );
      expect(topLevel.whereType<GoRoute>().map((r) => r.name).toList(), [
        AppRoutes.sessionSetup,
        AppRoutes.session,
        AppRoutes.sessionEnd,
      ]);
      for (final route in topLevel.whereType<GoRoute>()) {
        expect(route.routes, isEmpty, reason: '${route.name} has no children');
      }
    });

    test('resolves /session-setup?mode=category&category=percentages to the '
        'sessionSetup route', () {
      final uri = Uri.parse(
        '/session-setup?mode=category&category=percentages',
      );
      final match = appRouter.configuration.findMatch(uri);
      expect(match.isError, isFalse);
      final route = match.last.route;
      expect(route, isA<GoRoute>());
      expect(route.name, AppRoutes.sessionSetup);
      expect(match.uri.queryParameters, {
        SessionSetupParams.mode: 'category',
        SessionSetupParams.category: 'percentages',
      });
    });

    test('resolves an encoded config to the session route', () {
      final config = SessionConfig.defaultsFor(
        categoryIds: const ['percentages', 'growth_cagr'],
        startLevel: DifficultyLevel.l4,
        presetKind: PresetKind.all,
      );
      final uri = Uri(
        path: AppRoutes.sessionPath,
        queryParameters: SessionRouteParams.encode(config),
      );
      final match = appRouter.configuration.findMatch(uri);
      expect(match.isError, isFalse);
      expect(match.last.route.name, AppRoutes.session);
      expect(SessionRouteParams.decode(match.uri.queryParameters), config);
    });

    test('resolves the two shell branches and the session end', () {
      for (final (path, name) in [
        (AppRoutes.homePath, AppRoutes.home),
        (AppRoutes.practicePath, AppRoutes.practice),
        (AppRoutes.sessionEndPath, AppRoutes.sessionEnd),
      ]) {
        final match = appRouter.configuration.findMatch(Uri.parse(path));
        expect(match.isError, isFalse, reason: path);
        expect(match.last.route.name, name, reason: path);
      }
    });

    test('reports an error match for an unknown path', () {
      final match = appRouter.configuration.findMatch(Uri.parse('/nope'));
      expect(match.isError, isTrue);
    });

    test('the initial location is / (FR-001)', () {
      expect(appRouter.routeInformationProvider.value.uri.path, '/');
      expect(appRouter.routeInformationProvider.value.uri.toString(), '/');
    });
  });

  group('the session route builder', () {
    late AppDatabase db;
    final now = DateTime(2026, 9, 16, 15, 30);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await Seeder(db, now: () => now).seedIfEmpty();
    });

    tearDown(() => db.close());

    /// Pumps the app, goes to [location], runs [body], then returns the
    /// shared router to Home and disposes the tree (drift's cleanup timer
    /// needs the 1 ms pump).
    Future<void> at(
      WidgetTester tester,
      String location,
      Future<void> Function() body,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(() => now),
            answerFeedbackProvider.overrideWithValue(RecordingAnswerFeedback()),
          ],
          child: const BacksolveApp(),
        ),
      );
      await tester.pumpAndSettle();
      appRouter.go(location);
      await tester.pumpAndSettle();
      try {
        await body();
      } finally {
        appRouter.go(AppRoutes.homePath);
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 1));
      }
    }

    final valid = SessionRouteParams.encode(
      SessionConfig(
        type: SessionType.fixedSet,
        difficulty: const FixedDifficultySetting(DifficultyLevel.l2),
        answerMode: AnswerMode.exact,
        categoryIds: const ['percentages'],
        presetKind: PresetKind.category,
      ),
    );

    String sessionUri(Map<String, String> query) =>
        Uri(path: AppRoutes.sessionPath, queryParameters: query).toString();

    testWidgets('a valid query opens the question screen', (tester) async {
      await at(tester, sessionUri(valid), () async {
        expect(find.byType(QuestionScreen), findsOneWidget);
        expect(find.byType(UnknownPresetScreen), findsNothing);
      });
    });

    testWidgets('a malformed /session query shows the Unknown preset page', (
      tester,
    ) async {
      await at(
        tester,
        sessionUri({...valid, SessionParams.level: '9'}),
        () async {
          expect(find.byType(UnknownPresetScreen), findsOneWidget);
          expect(find.byType(QuestionScreen), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    });

    testWidgets('a config with no category that has questions shows the '
        'Unknown preset page instead of crashing', (tester) async {
      await at(
        tester,
        sessionUri({...valid, SessionParams.categories: 'big_numbers'}),
        () async {
          expect(find.byType(UnknownPresetScreen), findsOneWidget);
          expect(find.byType(QuestionScreen), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    });

    testWidgets('/session-end shows the placeholder', (tester) async {
      await at(tester, AppRoutes.sessionEndPath, () async {
        expect(find.byType(SessionEndScreen), findsOneWidget);
      });
    });
  });
}
