# Armi Hub — The Grill Station Burger

Variante de Flutter para capturar recibos, revisar sus datos y crear pedidos.
El comercio fijo está en `lib/core/config/business_config.dart`: ID `10585`,
nombre `THE GRILL STATION BURGER`. Las sucursales se cargan desde la API.
Si la instalación conserva un contexto de otro comercio, solicita seleccionar
una sucursal de nuevo. El flujo de creación de órdenes mantiene su contrato.

## Configuración

- Feature flag: `armi_hub_order_creation`, sin targeting por comercio.
- País de consulta de sucursales: `COL`.
- El endpoint de subida de tickets existente se conserva. El cliente envía
  únicamente el archivo y espera `signedUrl`; su compatibilidad con este
  comercio requiere confirmación del backend.
- El parser admite comandas Toteat: ignora el conteo de items, reconoce
  `TOTAL FACTURA`, toma `TELEF` del cliente y conserva `DEPTO/OF` en la dirección.
  `Transferencia` usa el código existente `3` (transacción en línea);
  `CONTADO` por sí solo no determina el medio de pago.

## Verificación de sucursales

El 30 de septiembre de 2026, la consulta de sucursales de `10585` respondió
HTTP 200 con una sucursal: `6510`, `The Grill Station Burger - Poblado`,
`businessOwner: 10585` y ciudad `MED`. La asociación comercio–sucursal queda
confirmada con el ID corregido.

## Pruebas

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
```

Las regresiones usan transcripciones anonimizadas de las tres facturas distintas
adjuntas (98.900, 99.000 y 65.000), y verifican selección, persistencia y payload
mediante dobles de prueba. No validan ML Kit en dispositivo ni crean pedidos
reales. La comanda de 99.000 trae una dirección incompleta que debe revisarse
antes de confirmar.

Última suite completa: 38 pruebas aprobadas y dos
fallos preexistentes en la búsqueda del botón de revisión y la excepción esperada
para un método de pago nulo. Tras corregir el ID a `10585`, el análisis no reporta
problemas y las nueve pruebas afectadas pasan. Queda pendiente confirmar en
backend la subida y creación real para este comercio.
