import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:multiproviewer/models/account_statement.dart';
import 'package:multiproviewer/models/account_summary.dart';
import 'package:multiproviewer/models/financial_year_option.dart';
import 'package:multiproviewer/screens/account_selection_screen.dart';
import 'package:multiproviewer/screens/landing_screen.dart';
import 'package:multiproviewer/screens/statement_screen.dart';
import 'package:multiproviewer/services/account_repository.dart';
import 'package:multiproviewer/services/financial_year_repository.dart';
import 'package:multiproviewer/services/statement_repository.dart';

const _testCompanyCode = 'TESTCO';

class _FakeStatementRepository implements StatementRepository {
  @override
  Future<AccountStatement> fetchStatement({
    int accountId = 1,
    String financialYearSuffix = '20262027',
    required String databaseName,
    required DateTime from,
    required DateTime to,
    int? agentAccountId,
  }) {
    return Future.value(AccountStatement(
      accountHolder: 'Sanchit Joshi',
      accountSubtitle: 'PUNB0484400 / JALANDHAR',
      periodFrom: from,
      periodTo: to,
      openingBalance: 3821.54,
      openingBalanceType: 'DR',
      entries: const [],
      totalDebit: 0,
      totalCredit: 0,
      closingBalance: 3821.54,
      closingBalanceType: 'DR',
      address: '6-C, KALIA COLONY JALANDHAR',
      station: 'JALANDHAR',
      ifscCode: 'PUNB0484400',
      bankAccountNumber: '4844000100051405',
    ));
  }
}

class _FakeFinancialYearRepository implements FinancialYearRepository {
  @override
  Future<List<FinancialYearOption>> fetchFinancialYears(String databaseName) {
    return Future.value([
      FinancialYearOption(
        id: 6,
        label: '2026-2027',
        dtFrom: DateTime(2026, 4, 1),
        dtTo: DateTime(2027, 3, 31),
        isDefault: true,
      ),
      FinancialYearOption(
        id: 5,
        label: '2025-2026',
        dtFrom: DateTime(2025, 4, 1),
        dtTo: DateTime(2026, 3, 31),
        isDefault: false,
      ),
    ]);
  }
}

class _FakeAccountRepository implements AccountRepository {
  @override
  Future<List<AccountSummary>> fetchAccounts(String databaseName, {int? agentAccountId}) {
    return Future.value(const [
      AccountSummary(id: 1013, name: 'ABC Co. General Ledger'),
      AccountSummary(id: 5020, name: 'BANK CHARGES', gstNo: '07BANKC5020G1Z2'),
      AccountSummary(id: 1001, name: 'CASH IN HAND', altCode: 'CIH', gstNo: '07CASHI1001H1Z9'),
    ]);
  }
}

void main() {
  testWidgets('Statement screen shows title and loads statement data', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StatementScreen(companyCode: _testCompanyCode, repository: _FakeStatementRepository()),
    ));

    expect(find.text('Statements'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Sanchit Joshi'), findsOneWidget);
  });

  testWidgets('Landing screen shows branding and fetched financial year options', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: LandingScreen(
        companyCode: _testCompanyCode,
        companyName: 'Test Company',
        companyPanNo: 'AAAAA0000A',
        companyGstNo: '',
        repository: _FakeFinancialYearRepository(),
      ),
    ));

    expect(find.text('MultiPro Software'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('FY 2026-2027'), findsOneWidget);
    expect(find.text('FY 2025-2026'), findsOneWidget);
    // The current/default year is pre-selected (ticked) before any tap —
    // tapping any card now navigates straight to AccountSelectionScreen,
    // there's no separate "Proceed" button/step to test here anymore.
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('Account selection screen shows financial year, loads accounts, and filters by search', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AccountSelectionScreen(
        companyCode: _testCompanyCode,
        companyName: 'Test Company',
        companyPanNo: 'AAAAA0000A',
        companyGstNo: '',
        financialYear: FinancialYearOption(
          id: 6,
          label: '2026-2027',
          dtFrom: DateTime(2026, 4, 1),
          dtTo: DateTime(2027, 3, 31),
          isDefault: true,
        ),
        repository: _FakeAccountRepository(),
      ),
    ));

    expect(find.text('FINANCIAL YEAR: 2026-2027'), findsOneWidget);
    expect(find.text('Select Account'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('ABC Co. General Ledger'), findsOneWidget);
    expect(find.text('BANK CHARGES'), findsOneWidget);
    expect(find.text('CASH IN HAND'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'cash');
    await tester.pumpAndSettle();

    expect(find.text('CASH IN HAND'), findsOneWidget);
    expect(find.text('ABC Co. General Ledger'), findsNothing);
    expect(find.text('BANK CHARGES'), findsNothing);
  });
}
