# Simulador de laparoscopia

Simulador de entrenamiento laparoscópico tipo LapTitude: mandos físicos conectados por USB a un simulador web 3D, con métricas de desempeño. Más adelante, la función de convertir clips de cirugías reales en una pinza fantasma para imitar.

## Estado

| Fase | Contenido | Estado |
| --- | --- | --- |
| 1. Mando en banco | Cardán, mango, sensores, firmware y monitor de prueba | Diseño v1 listo, sin imprimir |
| 2. Simulador con un ejercicio | Escena Three.js, transferencia de clavijas, métricas | Pendiente |
| 3. Segundo mando y métricas bimanuales | | Pendiente |
| 4. Video a pinza fantasma 2D | Seguimiento semiasistido de la punta en el video | Pendiente |

## Carpetas

- [hardware/mando](hardware/mando/README.md): modelo OpenSCAD paramétrico, STL listos para imprimir, piezas a comprar y armado.
- [electronics](electronics/README.md): lista de electrónica y conexiones del ESP32.
- [firmware](firmware/README.md): firmware del ESP32 y cómo calibrarlo.
- [docs/protocolo.md](docs/protocolo.md): formato único de datos entre el mando y el simulador.
- `tools/monitor.html`: página para ver los sensores en vivo desde Chrome.
- `tools/check_mando.py`: exporta los STL y revisa que las piezas no choquen en todo el rango de movimiento.
