# Firmware del mando

`mando_fw/mando_fw.ino` lee los encoders y el gatillo y envía los datos al navegador en el formato de [docs/protocolo.md](../docs/protocolo.md).

## Cargarlo al ESP32

1. Instala [Arduino IDE 2](https://www.arduino.cc/en/software).
2. En *Archivo → Preferencias → URLs adicionales*, agrega `https://espressif.github.io/arduino-esp32/package_esp32_index.json`. Luego, en *Herramientas → Placa → Gestor de placas*, instala **esp32 de Espressif**.
3. Abre `firmware/mando_fw/mando_fw.ino`, elige la placa **ESP32 Dev Module** y el puerto, y pulsa *Subir*.
4. No hace falta instalar librerías extra: usa `Wire` y `Preferences`, que vienen con la placa.

Si sólo armaste el mando izquierdo, cambia `NUM_MANDOS = 1` antes de subir.

## Probarlo en el navegador

Abre `tools/monitor.html` en Chrome o Edge, pulsa **Conectar** y elige el puerto del ESP32. Verás los valores en vivo, el estado de cada imán y la punta vista desde arriba.

Calibración, en este orden:

1. Pon la vara vertical, con el gatillo hacia atrás, y pulsa **Cero de ángulos**.
2. Baja el mango hasta el tope inferior y pulsa **Home de profundidad**. Esto hay que hacerlo cada vez que enciendes el mando.
3. Abre el gatillo del todo y pulsa **Gatillo abierto**. Ciérralo y pulsa **Gatillo cerrado**.
4. Mueve cada eje. Si alguno va al revés de lo que dice `docs/protocolo.md`, cambia su signo en `SIGN` o `DEPTH_SIGN` y vuelve a subir el firmware.
5. Mide 100 mm reales de inserción con una regla. Si el monitor no marca 100 mm, ajusta `MM_PER_TURN` multiplicándolo por (100 / lo que marcó).

## Pruebas de la lógica en la PC

```
cd firmware/test
g++ -std=c++17 -Wall -Wextra -I../mando_fw test_angle_math.cpp -o t && ./t
```
