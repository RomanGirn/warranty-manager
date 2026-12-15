import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_manager/core/bloc/warranty/warranty_bloc.dart';
import 'package:warranty_manager/core/config/app_config.dart';
import 'package:warranty_manager/core/data/mock_data.dart';
import 'package:warranty_manager/core/l10n/app_localizations.dart';
import 'package:warranty_manager/core/models/warranty_item.dart';
import 'package:warranty_manager/core/repositories/warranty_repository.dart';

class _FakeStreamWarrantyRepository implements WarrantyRepository {
  final Stream<List<WarrantyItem>> _stream;

  _FakeStreamWarrantyRepository(this._stream);

  @override
  Stream<List<WarrantyItem>> watchWarranties() => _stream;

  @override
  Future<List<WarrantyItem>> getWarranties() async => const [];

  @override
  Future<WarrantyItem> addWarranty(WarrantyItem item) async => item;

  @override
  Future<WarrantyItem> updateWarranty(WarrantyItem item) async => item;

  @override
  Future<void> deleteWarranty(String id) async {}

  @override
  Future<List<WarrantyDocument>> getDocuments(String warrantyId) async =>
      const [];

  @override
  Future<WarrantyDocument> addDocument(
    String warrantyId,
    WarrantyDocument document,
  ) async =>
      document;

  @override
  Future<void> deleteDocument(String warrantyId, String documentId) async {}

  @override
  Future<List<WarrantyItem>> seedDemoWarranties() async => const [];
}

void main() {
  test('WarrantyBloc filtering and sorting works on hardcoded data', () {
    const filter = WarrantyFilter(
      query: 'Apple',
      status: WarrantyStatus.active,
      sortOption: WarrantySortOption.priceHighToLow,
    );

    final results = WarrantyBloc.applyFilterAndSort(MockData.items, filter);
    expect(results.isNotEmpty, true);
    expect(results.first.title.contains('Apple'), true);
  });

  test('AppLanguage supports only Ukrainian and English', () {
    expect(AppLanguage.supported, [AppLanguage.uk, AppLanguage.en]);
    expect(AppLanguage.normalize('Polski PL'), AppLanguage.uk);
    expect(AppLanguage.normalize('Deutsch DE'), AppLanguage.uk);
    expect(AppLanguage.normalize('English EN'), AppLanguage.en);
    expect(AppLanguage.normalize('Українська UA'), AppLanguage.uk);
  });

  test('AppLocalizations resolves UK and EN key-value translations with params',
      () {
    const uk = AppLocalizations(AppLanguage.uk);
    const en = AppLocalizations(AppLanguage.en);

    expect(uk.get('app.title'), 'Менеджер гарантій');
    expect(en.get('app.title'), 'Warranty Manager');

    expect(
      uk.get('dashboard.showing', params: {'shown': '3', 'total': '6'}),
      'Відображено: 3 з 6',
    );
    expect(
      en.get('dashboard.showing', params: {'shown': '3', 'total': '6'}),
      'Showing: 3 of 6',
    );

    expect(uk.category('Електроніка'), 'Електроніка');
    expect(en.category('Електроніка'), 'Electronics');
  });

  testWidgets('AppLocalizationScope rebuilds UI when language switches',
      (tester) async {
    var language = AppLanguage.uk;
    late StateSetter setHostState;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          setHostState = setState;
          return AppLocalizationScope(
            localizations: AppLocalizations(language),
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: Text(ctx.tr('profile.title')),
                ),
              ),
            ),
          );
        },
      ),
    );

    expect(find.text('Профіль'), findsOneWidget);
    expect(find.text('Profile'), findsNothing);

    setHostState(() => language = AppLanguage.en);
    await tester.pump();

    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Профіль'), findsNothing);
  });

  test('AppConfig distinguishes dev and prod environments cleanly', () {
    final dev = AppConfig.fromEnvironment(fallbackEnv: AppEnvironment.dev);
    final prod = AppConfig.fromEnvironment(fallbackEnv: AppEnvironment.prod);

    expect(dev.isDev, true);
    expect(dev.isProd, false);
    expect(dev.envLabel, 'DEV');
    expect(dev.appName, 'Менеджер гарантій [DEV]');
    expect(dev.enableLogging, true);
    expect(dev.showEnvBanner, true);
    expect(dev.sentryTracesSampleRate, 1.0);

    expect(prod.isProd, true);
    expect(prod.isDev, false);
    expect(prod.envLabel, 'PROD');
    expect(prod.appName, 'Менеджер гарантій');
    expect(prod.enableLogging, false);
    expect(prod.showEnvBanner, false);
    expect(prod.sentryTracesSampleRate, 0.2);
  });

  test('WarrantyBloc updates state in real time from watchWarranties stream',
      () async {
    final controller = StreamController<List<WarrantyItem>>.broadcast();
    final repo = _FakeStreamWarrantyRepository(controller.stream);
    final bloc = WarrantyBloc(repository: repo);

    bloc.add(const LoadWarrantiesEvent());
    await Future<void>.delayed(Duration.zero);

    final firstItem = MockData.items.first;
    controller.add([firstItem]);
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.isLoading, false);
    expect(bloc.state.allItems.length, 1);
    expect(bloc.state.allItems.first.title, firstItem.title);

    final renamed = firstItem.copyWith(title: 'Updated In Firestore Live');
    controller.add([renamed]);
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.allItems.first.title, 'Updated In Firestore Live');
    expect(bloc.state.filteredItems.first.title, 'Updated In Firestore Live');

    bloc.add(const StopWatchingWarrantiesEvent());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.allItems, isEmpty);

    await bloc.close();
    await controller.close();
  });
}
