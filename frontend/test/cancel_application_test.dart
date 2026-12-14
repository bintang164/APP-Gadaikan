import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/models/gadaikan_models.dart';
import 'package:flutter_application_1/core/services/gadaikan_repository.dart';
import 'package:flutter_application_1/core/state/app_state.dart';
import 'package:flutter_application_1/features/pawn/screens/application_detail_screen.dart';
import 'package:flutter_application_1/features/pawn/screens/application_list_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> pumpDetail(
    WidgetTester tester,
    GadaikanRepository repository,
    String id,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppState state = AppState(repository);
    state.initialize();
    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: state,
          child: ApplicationDetailScreen(applicationId: id),
        ),
      ),
    );
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> pumpDelays(WidgetTester tester, int times) async {
    for (int i = 0; i < times; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  test(
    'repository mock membatalkan pengajuan yang masih bisa dibatalkan',
    () async {
      final MockGadaikanRepository repository = MockGadaikanRepository();

      final PawnApplication cancelled = await repository.cancelApplication(
        'app-2',
      );
      expect(cancelled.status, ApplicationStatus.cancelled);
      expect(cancelled.statusHistory.last.status, ApplicationStatus.cancelled);

      // app-1 berstatus approved (sudah ada penawaran): tidak bisa dibatalkan.
      expect(() => repository.cancelApplication('app-1'), throwsException);
    },
  );

  testWidgets('daftar menampilkan tombol batal hanya untuk status aktif', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppState state = AppState(MockGadaikanRepository());
    state.initialize();
    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(state: state, child: const ApplicationListScreen()),
      ),
    );
    await pumpDelays(tester, 5);

    // app-2 (revision_required) bisa dibatalkan; app-1 & app-3 tidak.
    expect(find.text('Batalkan Pengajuan'), findsOneWidget);

    await tester.tap(find.text('Batalkan Pengajuan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Batalkan Pengajuan?'), findsOneWidget);

    await tester.tap(find.text('Ya, Batalkan'));
    await pumpDelays(tester, 4);

    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Batalkan Pengajuan'), findsNothing);
  });

  testWidgets('detail status aktif menampilkan tombol batal dan dialog', (
    WidgetTester tester,
  ) async {
    await pumpDetail(tester, MockGadaikanRepository(), 'app-2');

    expect(find.text('Batalkan Pengajuan'), findsOneWidget);

    await tester.tap(find.text('Batalkan Pengajuan'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Batalkan Pengajuan?'), findsOneWidget);

    await tester.tap(find.text('Ya, Batalkan'));
    await pumpDelays(tester, 4);

    expect(find.text('Pengajuan Dibatalkan'), findsWidgets);
    expect(find.text('Batalkan Pengajuan'), findsNothing);
  });

  testWidgets('detail status approved tidak menampilkan tombol batal', (
    WidgetTester tester,
  ) async {
    await pumpDetail(tester, MockGadaikanRepository(), 'app-1');

    expect(find.text('Batalkan Pengajuan'), findsNothing);
    expect(find.text('Terima Penawaran'), findsOneWidget);
  });
}
