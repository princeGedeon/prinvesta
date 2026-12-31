import '../models/finance_data.dart';
import 'reference_data_service.dart';

class ProfileResetService {
  const ProfileResetService();

  /// Creates clean financial data; profile credentials and other profiles are
  /// outside this object and are never removed here.
  FinanceData cleanData(FinanceData previous, DateTime now) =>
      ReferenceDataService.initial(
        settings: SettingsModel(
          startDate: DateTime(now.year, now.month, now.day),
          defaultCurrency: previous.settings.defaultCurrency,
          organization: previous.settings.organization,
          backgroundSyncEnabled: false,
          notificationsEnabled: false,
        ),
        balances: const {'Compte bancaire': 0, 'Espèces': 0, 'Épargne': 0},
      );
}
