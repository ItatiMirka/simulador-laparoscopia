# Contrato de datos del mando (versión 1)

Este es el único formato válido entre el firmware, el monitor de prueba y el simulador. Reemplaza los formatos anteriores de Gemini y ChatGPT (`x_norm`/`depth_norm`, cuaterniones con Z-up/Y-up, metros).

## Unidades y ejes

- Distancias en **milímetros**, ángulos en **grados**, tiempo en **milisegundos**.
- Origen = fulcro (centro del cardán). **Z+ hacia arriba**, hacia el mango. La vara entra a la cavidad hacia Z−.
- **Pitch** gira sobre X. **Yaw** gira sobre Y. **Roll** gira sobre el eje de la vara.
- El orden físico del cardán es base → pitch → yaw, así que la dirección de la vara es:

```
dir = Rx(pitch) · Ry(yaw) · (0, 0, −1)
    = ( −sin(yaw),  cos(yaw)·sin(pitch),  −cos(yaw)·cos(pitch) )
punta = fulcro + profundidad · dir
```

No uses ángulos de Euler `YXZ` como en el código anterior de Gemini: no coinciden con este cardán cuando pitch y yaw son grandes a la vez.

## Línea de datos (ESP32 → navegador), 100 por segundo, 921600 baudios

```json
{"v":1,"t":123456,"L":{"p":-12.30,"y":4.10,"r":90.00,"d":120.5,"g":0.420,"s":31},"R":{"p":0.00,"y":0.00,"r":0.00,"d":235.0,"g":0.000,"s":31}}
```

| Campo | Significado | Unidad |
| --- | --- | --- |
| `v` | Versión del formato (1) | — |
| `t` | Tiempo desde que se encendió el ESP32 | ms |
| `L`, `R` | Mando izquierdo y derecho. Si sólo hay uno, falta `R` | — |
| `p`, `y`, `r` | Pitch, yaw y roll respecto al último `ZERO`, de −180 a 180 | grados |
| `d` | Profundidad de la punta desde el fulcro | mm |
| `g` | Apertura del gatillo: 0 cerrado, 1 abierto | 0–1 |
| `s` | Estado de sensores en bits: 1 pitch, 2 yaw, 4 roll, 8 inserción, 16 gatillo. 31 = todo bien | — |

Si un bit de `s` está en 0, el valor de ese eje es el último válido y no se debe usar para puntuar.

## Comandos (navegador → ESP32), texto con salto de línea

| Comando | Efecto |
| --- | --- |
| `ZERO` | La posición actual de pitch, yaw y roll pasa a ser 0 (vara vertical, gatillo hacia atrás) |
| `HOME` | La posición actual pasa a ser la profundidad de referencia (mango en el tope inferior) |
| `GRIP OPEN` / `GRIP CLOSED` | Guarda la lectura del gatillo abierto o cerrado |
| `INFO` | Devuelve la calibración guardada |

Las respuestas llevan `ack`, `info` o `error` en lugar de `v`.
