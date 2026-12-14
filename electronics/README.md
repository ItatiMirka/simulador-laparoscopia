# Electrónica del mando v1

Cada mando usa 4 encoders magnéticos AS5600 (sin deriva) y 1 sensor Hall para el gatillo. Un ESP32 lee los dos mandos a través de un multiplexor I²C, porque todos los AS5600 tienen la misma dirección (0x36).

## Lista de compras

| Pieza | Para 1 mando | Para 2 mandos | Notas |
| --- | --- | --- | --- |
| ESP32 DevKit V1 (30 o 38 pines) | 1 | 1 | Con cable USB de datos, no sólo de carga |
| Multiplexor I²C TCA9548A | 1 | 1 | Un canal por encoder: 8 canales = 2 mandos |
| Módulo AS5600 con imán diametral 6×2,5 mm | 4 | 8 | Suelen venir con imán. Comprar 1–2 de repuesto |
| Sensor Hall lineal SS49E (o 49E) | 1 | 2 | Gatillo |
| Imán de neodimio 6×2,5 mm (axial) | 1 | 2 | En la palanca del gatillo |
| Cable plano o de 4 hilos (VCC, GND, SDA, SCL), ~50 cm | 4 | 8 | Uno por encoder |
| Cable de 3 hilos delgado y flexible, ~60 cm | 1 | 2 | Del gatillo al ESP32, baja por la vara |
| Placa perforada, conectores JST o Dupont | 1 | 1 | |
| Resistencias 4,7 kΩ | 2 | 2 | Pull-up de SDA/SCL si el TCA9548A no las trae |

Las piezas mecánicas (rodamientos, pines, poleas, correa) están en [hardware/mando/README.md](../hardware/mando/README.md).

## Conexiones

| Desde | Hacia | Nota |
| --- | --- | --- |
| ESP32 3V3 | VCC de TCA9548A, de cada AS5600 y de cada SS49E | Todo a 3,3 V |
| ESP32 GND | GND de todo | |
| ESP32 GPIO21 | SDA del TCA9548A | |
| ESP32 GPIO22 | SCL del TCA9548A | |
| TCA9548A A0, A1, A2 | GND | Dirección 0x70 |
| Canal SD0/SC0 | AS5600 pitch, mando L | |
| Canal SD1/SC1 | AS5600 yaw, mando L | |
| Canal SD2/SC2 | AS5600 roll, mando L | |
| Canal SD3/SC3 | AS5600 inserción, mando L | |
| Canales 4 a 7 | Igual, mando R | |
| SS49E salida, mando L | GPIO34 | Sólo entrada analógica |
| SS49E salida, mando R | GPIO35 | Sólo entrada analógica |
| Pin DIR de cada AS5600 | GND | Fija el sentido de giro |

## Puntos a revisar al armar

- **Distancia imán–chip del AS5600:** 0,5 a 3 mm. El monitor muestra en rojo el eje cuyo imán está muy lejos o muy cerca. Se ajusta con arandelas en la placa del sensor.
- **Imán de los pines de acero:** el acero desvía el campo. Por eso el imán va en un capuchón impreso (`magnet_cap`) que lo separa 3 mm de la punta del pin.
- **Alimentación del SS49E:** su hoja de datos pide 4,5 V o más, pero en la práctica funciona a 3,3 V con menos rango. Si la lectura del gatillo cambia poco (menos de 800 cuentas entre abierto y cerrado), aliméntalo con 5 V (pin VIN) y pon un divisor de 10 kΩ + 20 kΩ antes del GPIO, porque el ESP32 no tolera 5 V en sus entradas.
- **Cables que se mueven:** los de yaw, roll e inserción van sobre piezas que giran. Deja un bucle flojo y sujétalos con precinto para que no tiren del módulo.
