import 'package:armi_hub/app/screens/business_context_form_screen.dart';
import 'package:armi_hub/features/app_context/domain/entities/branch_office.dart';
import 'package:armi_hub/features/app_context/domain/entities/business_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _poblado = BranchOffice(
  id: 6510,
  businessOwner: 10585,
  name: 'THE GRILL STATION BURGER - POBLADO',
  city: 'MEDELLIN - ANTIOQUIA',
  state: 'ACTIVE',
  address: 'Direccion de prueba',
);

void main() {
  testWidgets('carga sucursales de 10585 y guarda comercio y tienda elegidos', (
    tester,
  ) async {
    BusinessContext? saved;
    int? requestedBusinessId;
    await tester.pumpWidget(
      MaterialApp(
        home: BusinessContextFormScreen(
          popOnSave: false,
          loadBranchOffices: (businessId) async {
            requestedBusinessId = businessId;
            return [_poblado];
          },
          onSave: (context) async => saved = context,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(requestedBusinessId, 10585);
    expect(find.text('THE GRILL STATION BURGER (10585)'), findsOneWidget);
    final save = find.text('Guardar seleccion');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(
      saved,
      const BusinessContext(
        businessId: 10585,
        businessName: 'THE GRILL STATION BURGER',
        storeId: '6510',
        storeName: 'THE GRILL STATION BURGER - POBLADO',
        storeCity: 'MEDELLIN',
      ),
    );
  });

  testWidgets('conserva la sucursal guardada de este comercio al editar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BusinessContextFormScreen(
          initialContext: const BusinessContext(
            businessId: 10585,
            storeId: '6510',
          ),
          loadBranchOffices: (_) async => [
            const BranchOffice(
              id: 9999,
              businessOwner: 10585,
              name: 'Otra sucursal de prueba',
              city: 'MEDELLIN',
              state: 'ACTIVE',
              address: '',
            ),
            _poblado,
          ],
          onSave: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<DropdownButtonFormField<int>>(
      find.byType(DropdownButtonFormField<int>),
    );
    expect(field.initialValue, 6510);
  });
}
