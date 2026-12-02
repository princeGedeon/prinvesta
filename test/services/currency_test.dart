import 'package:flutter_test/flutter_test.dart';
import 'package:prinvesta/core/formatters.dart';
import 'package:prinvesta/models/finance_data.dart';
import 'package:prinvesta/services/finance_service.dart';

import '../helpers/fixtures.dart';

void main() {
  const service = FinanceService();
  final month = DateTime(2026, 1);

  test('les montants sont formatés dans la devise du compte', () {
    expect(money(500000), '500\u202f000 FCFA');
    expect(money(123456, currency: Currency.eur), '1\u202f234,56 €');
    expect(money(123456, currency: Currency.usd), '1\u202f234,56 \$');
  });

  test('la saisie accepte les décimales des devises étrangères', () {
    expect(parseMoney('1 234,56', currency: Currency.eur), 123456);
    expect(parseMoney('1234.56', currency: Currency.usd), 123456);
    expect(parseMoney('500 000'), 500000);
    expect(() => parseMoney('12,5'), throwsFormatException);
    expect(moneyInput(123456, currency: Currency.eur), '1234,56');
  });

  test('les comptes en euro sont convertis dans les totaux en FCFA', () {
    var data = fixture();
    data = data.copyWith(
      accounts: [
        ...data.accounts,
        AccountModel(
          id: 'eur',
          name: 'Compte Boursorama',
          bank: 'Boursorama (Bourso)',
          currency: Currency.eur,
          openingDate: DateTime(2025, 12, 31),
          openingBalance: 100000,
        ),
      ],
    );
    expect(data.account('eur').currency, Currency.eur);
    expect(
      data.account('eur').openingBalance,
      100000,
    ); // 1 000,00 € en centimes.
    expect(
      service.accountBalanceToBase(
        data,
        data.account('eur'),
        service.endOfMonth(month),
      ),
      655957,
    );
    expect(service.summarize(data, month).netWorth, 1155957);
  });

  test('un transfert entre devises crédite le compte destinataire au taux', () {
    var data = fixture();
    data = data.copyWith(
      accounts: [
        ...data.accounts,
        AccountModel(
          id: 'eur',
          name: 'Compte Boursorama',
          currency: Currency.eur,
          openingDate: DateTime(2025, 12, 31),
        ),
      ],
    );
    final transfer = TransactionModel(
      id: 'change',
      date: DateTime(2026, 1, 10),
      categoryId: category(data, OperationType.transfer),
      accountId: 'bank',
      destinationAccountId: 'eur',
      amount: 65596,
    );
    data = data.copyWith(transactions: [transfer]);
    service.validate(data);
    expect(
      service.accountBalance(
        data,
        data.account('eur'),
        service.endOfMonth(month),
      ),
      10000,
    );
    expect(
      service.accountBalance(
        data,
        data.account('bank'),
        service.endOfMonth(month),
      ),
      500000 - 65596,
    );
  });

  test('les anciennes données sans devise restent en FCFA', () {
    final account = AccountModel.fromJson({
      'id': 'old',
      'name': 'Ancien compte',
      'openingDate': '2025-12-31T00:00:00.000',
      'openingBalance': 500000,
      'isSavings': false,
    });
    expect(account.currency, Currency.xof);
    expect(account.bank, '');
  });
}
