# Mando laparoscópico híbrido v1

Mando tipo LapTitude: un mango con anillos y gatillo, una vara de 5 mm con largo real y un cardán que mide 4 movimientos sin deriva. La punta y las mordazas existen sólo en el simulador.

![Ensamble con pitch 20° y yaw −25°](../../docs/img/mando_ensamble.png)

**Estado:** diseño CAD v1 revisado por computadora, todavía sin imprimir. `tools/check_mando.py` confirma que todas las piezas son sólidos cerrados y que no chocan entre sí en todo el rango de ±45° de pitch y yaw (barrido cada 5°), con la vara entre 30 y 235 mm de profundidad. Eso no reemplaza la prueba física: imprime primero las probetas.

## Cómo funciona

| Movimiento | Rango | Cómo se mide |
| --- | --- | --- |
| Pitch (cabeceo) | ±45° | AS5600 en la torre de la base; imán en la punta del pin X |
| Yaw (guiñada) | ±45° | AS5600 en la horquilla; imán en la punta del pin Y |
| Roll (giro de la vara) | 360° | La vara en D hace girar un collar; correa GT2 1:1 hasta una polea con imán |
| Inserción | 30–235 mm desde el fulcro | El hilo de un carrete retráctil da una vuelta a una polea Ø20 con imán; el firmware cuenta las vueltas |
| Apertura del gatillo | 0–1 | Imán en la palanca y sensor Hall SS49E en el mango |

![Detalle del cardán](../../docs/img/mando_cardan.png)

## Piezas a imprimir (por mando)

| Archivo STL | Cantidad | Material | Notas |
| --- | --- | --- | --- |
| `coupon.stl` | 1 | PETG | **Imprimir primero.** Ver "Probetas" abajo |
| `base.stl` | 1 | PETG | Plano sobre la cama, sin soportes |
| `yoke.stl` (horquilla) | 1 | PETG | Plano, sin soportes |
| `cradle.stl` (cuna) | 1 | PETG | De pie; necesita soportes bajo la plataforma |
| `collar.stl` | 1 | PETG o PLA | De pie, 100 % de relleno |
| `idler_pulley.stl` | 1 | PLA | Cara del imán hacia arriba |
| `swivel.stl` | 1 | PLA | |
| `handle_body.stl` | 1 | PETG | Acostado de lado, soportes en el anillo |
| `handle_lever.stl` | 1 | PETG | Acostado de lado |
| `magnet_cap.stl` | 3 | PLA | Pitch, yaw y roll |
| `sensor_plate.stl` | 3 | PLA | Pitch, yaw y roll (el de inserción va en la cuna) |

Ajustes sugeridos: capa 0,2 mm, 4 perímetros, 40 % de relleno. Para dos mandos, todo por dos.

## Piezas a comprar (por mando)

| Pieza | Cantidad | Notas |
| --- | --- | --- |
| Rodamiento 625ZZ (5×16×5) | 5 | 2 pitch, 2 yaw, 1 polea de roll |
| Rodamiento 688ZZ (8×16×5) | 2 | Collar del roll |
| Eje de acero Ø5 mm | ~130 mm | Cortar en: 2 × 25 mm (pitch), 2 × 22 mm (yaw), 1 × 29 mm (roll), 1 × 11 mm (polea de inserción) |
| Vara: eje en D de 5 mm, 330 mm | 1 | O una varilla Ø5 con un plano limado de 0,5 mm a lo largo de 250 mm |
| Polea GT2 20 dientes, agujero 8 mm | 1 | Va en el collar |
| Polea GT2 20 dientes, agujero 5 mm | 1 | Va en el pin del roll |
| Correa GT2 cerrada de 110 mm, 6 mm de ancho | 1 | |
| Carrete retráctil de credencial (Ø32–34 mm) | 1 | Su propio hilo va a la polea de inserción |
| Tornillo M3×20 + tuerca | 1 | Pivote del gatillo |
| Tornillo M3×10 + tuerca | 1 | Prisionero de la vara en el mango |
| Tornillo autorroscante M2×8 | 12 | Placas de los sensores |
| Tornillo M4 | 4 | Base a la tapa de la caja |
| Liga elástica pequeña | 1 | Retorno del gatillo |

La electrónica está en [electronics/README.md](../../electronics/README.md).

## Probetas (antes de imprimir lo demás)

`coupon.stl` trae 4 asientos de rodamiento numerados (Ø16,0 / 16,1 / 16,2 / 16,3 mm), con agujeros de pin de Ø4,8 a 5,1 mm, y un tubo de prueba con el agujero en D.

1. Mete un 625 real en cada asiento. Elige el número donde entra con presión firme del pulgar, sin martillo y sin quedar flojo.
2. Mete un pin real en cada agujero. Elige el que queda apretado.
3. Pasa la vara por el tubo en D: debe deslizar sin juego al girarla.
4. Cambia `seat_clear`, `press_clear` y `slide_clear` al inicio de `mando.scad` según lo que elegiste, y vuelve a exportar.

## Armado

1. Presiona los 625 en la base (desde afuera) y en la horquilla (desde adentro).
2. Presiona los 688 arriba y abajo de la cuna. Pasa el collar desde abajo.
3. Presiona los pines Y en la cuna, metiéndolos a través de los 625 de la horquilla. Luego presiona los pines X en la horquilla, a través de los 625 de la base.
4. Pon los capuchones con imán en las puntas de los pines X y Y. Atornilla las placas de los sensores dejando 1–2 mm entre imán y chip.
5. Monta el pin del roll con su 625 y su polea GT2, la polea de 8 mm en el collar y la correa. Deja 0,5 mm entre las poleas y la plataforma.
6. Presiona el pin corto en el soporte −X de la cuna, pon la polea de inserción con el imán hacia el sensor, y atornilla el AS5600 en la ventana +X.
7. Pega el carrete retráctil en la cara −Y de la cuna. Pasa su hilo por el agujero, dale una vuelta completa a la polea y átalo a la oreja del anillo giratorio.
8. Pon el anillo giratorio en la vara, luego el mango (con el Hall, la palanca, el imán y la liga), y aprieta el prisionero contra el plano de la vara.
9. Pasa la vara por el collar desde arriba.
10. Atornilla la base a la tapa de la caja. La tapa necesita un agujero central de al menos 120 mm para que la vara llegue a 45°/45°.

## Prueba de aceptación del banco (fase 1)

Conecta el mando, abre `tools/monitor.html` y calibra según [firmware/README.md](../../firmware/README.md).

- [ ] Los 5 indicadores de imán quedan en verde en todo el rango de movimiento.
- [ ] Con el mando quieto 10 minutos, pitch y yaw no cambian más de 1°.
- [ ] Metiendo y sacando la vara 10 veces hasta la misma marca, la profundidad repite ±2 mm.
- [ ] El cardán barre ±45° en ambos ejes sin rozar, también en las esquinas (45°, 45°).
- [ ] El roll da una vuelta completa y vuelve a 0° ±2°.

## Editar el diseño

Abre `mando.scad` en [OpenSCAD](https://openscad.org). Todas las medidas están arriba del archivo. `PART` elige qué pieza ver; con `PART="assembly"` se pueden mover `PITCH`, `YAW`, `ROLL` y `DEPTH`. Después de cambiar algo:

```
pip install trimesh manifold3d
python3 tools/check_mando.py
```

Esto vuelve a exportar los STL y repite la revisión de choques.

## Límites conocidos de la v1

- El mango es un primer perfil funcional: falta probar la ergonomía con manos reales y ajustar el tamaño de los anillos.
- Las medidas de los módulos AS5600 cambian entre fabricantes: mide tu módulo y ajusta `as5600_holes`.
- La profundidad es relativa: hay que hacer HOME cada vez que se enciende.
- No hay análisis de resistencia. El PETG debería bastar para las cargas de la mano, pero eso se confirma en la prueba de banco.
