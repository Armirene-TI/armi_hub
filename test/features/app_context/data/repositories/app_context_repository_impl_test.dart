import 'package:armi_hub/features/app_context/data/repositories/app_context_repository_impl.dart';
import 'package:armi_hub/features/app_context/domain/entities/business_context.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('solicita seleccion si hay contexto de la variante anterior', () async {
    SharedPreferences.setMockInitialValues({
      'business_id': 10345,
      'business_name': 'Kokoriko',
      'store_id': '5940',
    });

    final repository = AppContextRepositoryImpl();
    expect(await repository.getBusinessContext(), isNull);
  });

  test('guarda y restaura el contexto de Grill Station Poblado', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = AppContextRepositoryImpl();
    const context = BusinessContext(
      businessId: 10585,
      businessName: 'THE GRILL STATION BURGER',
      storeId: '6510',
      storeName: 'THE GRILL STATION BURGER - POBLADO',
      storeCity: 'MEDELLIN',
    );

    await repository.saveBusinessContext(context);

    expect(await repository.getBusinessContext(), context);
    await repository.clearBusinessContext();
    expect(await repository.getBusinessContext(), isNull);
  });
}
