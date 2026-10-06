import 'package:armi_hub/features/receipt_capture/data/services/pos_receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PosReceiptParser', () {
    final parser = PosReceiptParser();

    test('parsea tarjeta debito con total, cliente, direccion, celular e ids', () {
      const raw = '''
FECHA : 26/02/2026
HORA DE LLEGADA DOMICILIO 13:12:09
TOTAL : \$41,900
TARJETA DEBITO : \$41,900
CLIENTE: LILIANA CARRERA
NIT : 66908429-0
DIRECCI: CALLE 147 # 19 - 79, APARTAMENTO
TORRE B EDF IOS, BARRI CEDRITOS SUBZONA:0
TEL-EXT: -
CEL: 3187740893
PEDIDO CENTRAL : 20363125
PEDIDO PLATAFORMA # : 9665575
''';

      final result = parser.parse(raw);
      expect(result.success, isTrue);
      expect(result.receiptData, isNotNull);

      final data = result.receiptData!;
      expect(data.totalValue, 41900);
      expect(data.paymentMethodCode, 2);
      expect(data.paymentMethodLabelRaw, 'TARJETA DEBITO');
      expect(data.customerNameRaw, 'LILIANA CARRERA');
      expect(data.customerFirstName, 'LILIANA');
      expect(data.customerLastName, 'CARRERA');
      expect(data.customerAddress, contains('CALLE 147'));
      expect(data.customerAddress, contains('SUBZONA:0'));
      expect(data.customerAddress, isNot(contains('CEL:')));
      expect(data.customerPhone, '3187740893');
      expect(data.orderCentralId, '20363125');
      expect(data.platformOrderId, '9665575');
      expect(data.receiptDateTime, isNotNull);
    });

    test('mapea EFECTIVO a payment_method 1', () {
      const raw = '''
FECHA : 26/02/2026
TOTAL : \$64,800
EFECTIVO : \$64,800
CLIENTE: GLORIA DUQUE
DIRECCI: CARRERA 16 # 14 - 61
APARTAMENTO 603
CEL: 3102067486
''';

      final result = parser.parse(raw);
      expect(result.success, isTrue);
      expect(result.receiptData?.paymentMethodCode, 1);
      expect(result.receiptData?.customerFirstName, 'GLORIA');
      expect(result.receiptData?.customerLastName, 'DUQUE');
    });

    test('si cliente tiene un solo token deja lastName vacio', () {
      const raw = '''
TOTAL : \$81,800
TARJETA DEBITO : \$81,800
CLIENTE: MARIANA
DIRECCI: CALLE 147 #14-69
CEL: 3008760104
''';

      final result = parser.parse(raw);
      expect(result.success, isTrue);
      expect(result.receiptData?.customerFirstName, 'MARIANA');
      expect(result.receiptData?.customerLastName, '');
    });

    test('direccion multilinea se une y se corta al llegar a CEL', () {
      const raw = '''
TOTAL : \$70,900
TARJETA DEBITO : \$70,900
CLIENTE: ESTEBAN CAMARGO
DIRECCI: CRA. 13 #152-80, BOGOTA, COLOMBIA
APTO 215 SUBZONA:01
CEL: 3112295481
PEDIDO CENTRAL : 20363149
''';

      final result = parser.parse(raw);
      final address = result.receiptData?.customerAddress ?? '';

      expect(result.success, isTrue);
      expect(address, contains('CRA. 13 #152-80'));
      expect(address, contains('APTO 215'));
      expect(address, isNot(contains('CEL:')));
      expect(address, isNot(contains('PEDIDO CENTRAL')));
    });

    test('si metodo de pago no es reconocido queda null', () {
      const raw = '''
TOTAL : \$15,000
PAGO MIXTO : \$15,000
CLIENTE: JUAN PEREZ
DIRECCI: CALLE 10 #20-30
CEL: 3001234567
''';

      final result = parser.parse(raw);

      expect(result.success, isTrue);
      expect(result.receiptData?.paymentMethodCode, isNull);
    });

    test('tolera OCR ruidoso en etiquetas CLIENTE/DIRECCI/TOTAL', () {
      const raw = '''
FECHA : 26/02/2026
TOTAI : \$70,900
TARJETA DEBITO : \$70,900
CLIENIE: ESTEBAN CAMARGO
DIRECCI: CRA. 13 #152-80, BOGOTA
CEL.: 3112295481
''';

      final result = parser.parse(raw);
      final data = result.receiptData;

      expect(result.success, isTrue);
      expect(data, isNotNull);
      expect(data?.totalValue, 70900);
      expect(data?.customerFirstName, 'ESTEBAN');
      expect(data?.customerLastName, 'CAMARGO');
      expect(data?.customerAddress, contains('CRA. 13 #152-80'));
      expect(data?.customerPhone, '3112295481');
    });

    test('detecta total con etiqueta de pago ruidosa TARJETA`DEBITO', () {
      const raw = '''
FECHA : 26/02/2026
TOTAL :
TARJETA`DEBITO        \$70,900
DEVOLVER : \$0
CLIENTE: ESTEBAN CAMARGO
DIRECCI: CRA. 13 #152-80, BOGOTA
CEL: 3112295481
''';

      final result = parser.parse(raw);
      final data = result.receiptData;

      expect(result.success, isTrue);
      expect(data, isNotNull);
      expect(data?.totalValue, 70900);
      expect(data?.paymentMethodCode, 2);
      expect(data?.paymentMethodLabelRaw, 'TARJETA DEBITO');
    });

    test('fallback: toma primer valor a la derecha del primer "\$"', () {
      const raw = '''
FECHA : 26/02/2026
LINEA OCR RARA SIN ETIQUETA  \$70,900
OTRA LINEA \$70,900
DEVOLVER : \$0
CLIENTE: ESTEBAN CAMARGO
DIRECCI: CRA. 13 #152-80, BOGOTA
CEL: 3112295481
''';

      final result = parser.parse(raw);
      final data = result.receiptData;

      expect(result.success, isTrue);
      expect(data, isNotNull);
      expect(data?.totalValue, 70900);
    });

    test('detecta total cuando OCR confunde "\$" por "S"', () {
      const raw = '''
FECHA : 26/02/2026
TOTAL : S70,900
TARJETA DEBITO : S70,900
CLIENTE: ESTEBAN CAMARGO
DIRECCI: CRA. 13 #152-80, BOGOTA
CEL: 3112295481
''';

      final result = parser.parse(raw);
      final data = result.receiptData;

      expect(result.success, isTrue);
      expect(data, isNotNull);
      expect(data?.totalValue, 70900);
      expect(data?.paymentMethodCode, 2);
    });

    test('detecta total cuando OCR confunde "\$" por "s" minuscula', () {
      const raw = '''
FECHA : 26/02/2026
TOTAL : s70,900
CLIENTE: ESTEBAN CAMARGO
DIRECCI: CRA. 13 #152-80, BOGOTA
CEL: 3112295481
''';

      final result = parser.parse(raw);
      final data = result.receiptData;

      expect(result.success, isTrue);
      expect(data, isNotNull);
      expect(data?.totalValue, 70900);
    });

    group('comandas Toteat de The Grill Station', () {
      // Transcripciones de los tres formatos/valores adjuntos, con datos de
      // clientes ficticios. Verifican el parser, no la calidad del OCR nativo.
      const receipts = [
        (
          total: '98.900',
          expectedTotal: 98900.0,
          products:
              '1 1 UN.TG208HUMO GRILL 48.900\n'
              '2 1 UN.TG007Burger Especi 43.000\n'
              '3 1 UN.TOTEACosto Deliver 7.000',
          date: '23/09/2026 12:24',
          name: 'CLIENTE UNO',
          phone: '3000000001',
          address: 'CRA 54 #5-19,',
          apartment: 'DEPTO/OF: APTO 502',
        ),
        (
          total: '99.000',
          expectedTotal: 99000.0,
          products:
              '1 1 UN.TG008Clasica Chees 41.500\n'
              '2 1 UN.TG008Burger Doble 49.500\n'
              '3 1 UN.TOTEACosto Deliver 8.000',
          date: '25/09/2026 18:55',
          name: 'CLIENTE DOS',
          phone: '3000000002',
          address: 'CRA 43,',
          apartment: '',
        ),
        (
          total: '65.000',
          expectedTotal: 65000.0,
          products:
              '1 1 UN.TG003Queso Cheddar 5.500\n'
              '2 1 UN.TOTEACosto Deliver 10.000\n'
              '3 1 UN.TG007Burger Black 49.500',
          date: '25/09/2026 12:49',
          name: 'CLIENTE TRES',
          phone: '3000000003',
          address: 'CRA 39 #16 A SUR 70,',
          apartment: 'DEPTO/OF: CASA 19',
        ),
      ];

      for (final receipt in receipts) {
        test('extrae la comanda por ${receipt.total} sin confundir items ni encabezado', () {
          final raw =
              '''
FAIPA FRANQUICIAS S.A.S
PUNTO DE VENTA: The Grill Station Pobl
CR 76 CIR 73 B 17, Antioquia
Medellin
TELEFONO: 6040000000
FACTURA ELECTRONICA DE VENTA
N° FEPO-50000
RECEPTOR:
Consumidor final
N.I.T.: 222222222222
CR 76 CIR 73 B 17, Antioquia
CIUDAD: Medellin
FECHA EMISION: ${receipt.date}
----------------------------------
# CANT MED COD ITEM P.UNIT
${receipt.products}
----------------------------------
Total items: 3
----------------------------------
TOTAL FACTURA: ${receipt.total}
IMP. BASE IMP. IMPUESTO
IC 8% 91.574 7.326
----------------------------------
FORMA DE PAGO CONTADO
MEDIO DE PAGO: Transferencia ${receipt.total}
----------------------------------
ID ORDEN: 1790000000000000
PEDIDO: D-101
FECHA Y HORA VALIDACION DIAN:
${receipt.date}
ATENDIDO POR: CAJA POBLADO
SOFTWARE: TOTEAT
PROVEEDOR: Toteat Colombia S.A.S
NIT: 901.438.900-3
----------------------------------
+++ DELIVERY D-101 +++
CLIENTE: ${receipt.name}
TELEF: ${receipt.phone}
DIRECCION: ${receipt.address}
${receipt.apartment}
ENTREGA: viernes 25 12:54 p. m.
REPARTIDOR: (0)
ZONA: Salon Principal
----------------------------------
IMPUESTO NACIONAL AL CONSUMO
RESOLUCION N° 18764108012127
FECHA RESOLUCION 06/04/2025
FECHA VENCIMIENTO RESOLUCION
06/04/2027
AUTORIZADO DESDE FEPO-46883 HASTA
FEPO-1000000
WEB PROVEEDOR TECNOLOGICO:
www.factural.com.co
NIT PROVEEDOR TECNOLOGICO: 900875062-6
''';

          final result = parser.parse(raw);
          final data = result.receiptData!;

          expect(result.success, isTrue);
          expect(result.warnings, isEmpty);
          expect(data.totalValue, receipt.expectedTotal);
          expect(data.paymentMethodCode, 3);
          expect(data.paymentMethodLabelRaw, 'TRANSFERENCIA');
          expect(data.extra['payment_method_label_raw'], 'TRANSFERENCIA');
          expect(data.customerNameRaw, receipt.name);
          expect(data.customerPhone, receipt.phone);
          expect(
            data.customerAddress,
            [receipt.address, if (receipt.apartment.isNotEmpty) receipt.apartment].join(' '),
          );
          expect(data.receiptDateTime?.year, 2026);
          expect(data.receiptDateTime?.month, 9);
        });
      }

      test('CONTADO no identifica el medio de pago', () {
        final data = parser.parse('TOTAL FACTURA 99.000\nFORMA DE PAGO CONTADO').receiptData!;

        expect(data.paymentMethodCode, isNull);
        expect(data.paymentMethodLabelRaw, isNull);
      });

      test('no usa telefono del comercio cuando falta el telefono del cliente', () {
        final data = parser.parse('''
TELEFONO: 6040000000
TOTAL FACTURA 65.000
CLIENTE: CLIENTE PRUEBA
DIRECCION: CALLE 10 #20-30
ENTREGA: viernes 25 12:54 p. m.
WEB PROVEEDOR TECNOLOGICO:
TELEFONO: 6040000001
''').receiptData!;

        expect(data.customerPhone, isNull);
      });

      test('total de items y subtotal no reemplazan el total monetario', () {
        final data = parser.parse('''
SUBTOTAL 60.185
TOTAL ITEMS: 3
TOTAL FACTURA
65.000
CLIENTE: CLIENTE PRUEBA
''').receiptData!;

        expect(data.totalValue, 65000);
      });

      for (final footer in [
        'ENTREGA: viernes',
        'REPARTIDOR: (0)',
        'ZONA: Salon Principal',
        'IMPUESTO NACIONAL AL CONSUMO',
        '----------------',
      ]) {
        test('direccion termina antes de $footer', () {
          final data = parser.parse('''
CLIENTE: CLIENTE PRUEBA
DIRECCION: CALLE 10 #20-30
DEPTO/OF: APTO 502
$footer
RESOLUCION N° 18764108012127
''').receiptData!;

          expect(data.customerAddress, 'CALLE 10 #20-30 DEPTO/OF: APTO 502');
        });
      }
    });
  });
}
