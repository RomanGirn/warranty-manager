import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_manager/core/bloc/warranty/warranty_bloc.dart';
import 'package:warranty_manager/core/data/mock_data.dart';
import 'package:warranty_manager/core/l10n/app_localizations.dart';
import 'package:warranty_manager/core/models/warranty_item.dart';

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
}
