/* Firmware del mando laparoscópico v1 — ESP32 DevKit V1 (Arduino core para ESP32 2.x o 3.x)
 *
 * Lee hasta 2 mandos (izquierdo L, derecho R). Cada mando tiene:
 *   4 encoders AS5600 (pitch, yaw, roll, inserción) detrás de un multiplexor TCA9548A
 *   1 sensor Hall lineal SS49E para la apertura del gatillo
 * Envía una línea JSON por ciclo a 100 Hz por USB (921600 baudios). Formato en docs/protocolo.md.
 *
 * Comandos (texto terminado en \n, desde el monitor serie o la página tools/monitor.html):
 *   ZERO          el ángulo actual de pitch, yaw y roll de ambos mandos pasa a ser 0
 *   HOME          la posición actual de la vara pasa a ser HOME_DEPTH_MM (ver README)
 *   GRIP OPEN     guarda la lectura actual como "gatillo abierto"
 *   GRIP CLOSED   guarda la lectura actual como "gatillo cerrado"
 *   INFO          imprime la calibración guardada y el estado de los imanes
 * La calibración se guarda en la memoria flash (se conserva al desconectar).
 */
#include <Arduino.h>
#include <Wire.h>
#include <Preferences.h>
#include "angle_math.h"

// ---------------- Configuración ----------------
constexpr uint32_t BAUD = 921600;
constexpr uint32_t PERIOD_US = 10000;      // 100 Hz
constexpr int PIN_SDA = 21, PIN_SCL = 22;
constexpr uint32_t I2C_HZ = 400000;
constexpr uint8_t TCA_ADDR = 0x70;
constexpr uint8_t AS5600_ADDR = 0x36;
constexpr int NUM_MANDOS = 2;              // pon 1 si sólo armaste el izquierdo
const char* MANDO_NAME[2] = {"L", "R"};
// Canal del multiplexor para [mando][eje]; eje: 0 pitch, 1 yaw, 2 roll, 3 inserción
constexpr uint8_t CH[2][4] = {{0, 1, 2, 3}, {4, 5, 6, 7}};
constexpr int PIN_GRIP[2] = {34, 35};      // ADC1 (funcionan aunque se use Wi-Fi)
// Signo de cada eje para que coincida con docs/protocolo.md. Ajustar tras la prueba de banco.
constexpr int8_t SIGN[2][3] = {{+1, +1, +1}, {+1, +1, +1}};
constexpr int8_t DEPTH_SIGN[2] = {+1, +1};
constexpr float MM_PER_TURN = 64.4f;       // circunferencia efectiva de la polea Ø20 + hilo
constexpr float HOME_DEPTH_MM = 235.0f;    // profundidad con el mango en el tope inferior

// ---------------- Estado ----------------
struct Calib {
  uint16_t zero[3] = {0, 0, 0};
  int32_t home = 0;
  int grip_open = 3000, grip_closed = 1000;
};
Calib cal[2];
mando::TurnCounter turns[2];
uint16_t raw[2][4];
uint8_t status_ok[2];   // bit i = imán correcto en el eje i; bit 4 = gatillo leído
int grip_raw[2];
Preferences prefs;

// ---------------- I2C ----------------
bool tcaSelect(uint8_t ch) {
  Wire.beginTransmission(TCA_ADDR);
  Wire.write(uint8_t(1u << ch));
  return Wire.endTransmission() == 0;
}

bool as5600Read(uint8_t reg, uint8_t* buf, uint8_t n) {
  Wire.beginTransmission(AS5600_ADDR);
  Wire.write(reg);
  if (Wire.endTransmission(false) != 0) return false;
  if (Wire.requestFrom(AS5600_ADDR, n) != n) return false;
  for (uint8_t i = 0; i < n; i++) buf[i] = Wire.read();
  return true;
}

// Devuelve true si el imán está detectado y en rango; deja la lectura cruda en *out.
bool readEncoder(uint8_t ch, uint16_t* out) {
  if (!tcaSelect(ch)) return false;
  uint8_t b[3];
  // 0x0B STATUS, 0x0C-0x0D RAW ANGLE: se leen juntos
  if (!as5600Read(0x0B, b, 3)) return false;
  uint8_t st = b[0];
  *out = (uint16_t(b[1] & 0x0F) << 8) | b[2];
  bool md = st & 0x20, ml = st & 0x10, mh = st & 0x08;
  return md && !ml && !mh;
}

// ---------------- Calibración ----------------
void loadCalib() {
  prefs.begin("mando", true);
  for (int m = 0; m < 2; m++) {
    char key[8];
    snprintf(key, sizeof key, "cal%d", m);
    if (prefs.getBytesLength(key) == sizeof(Calib)) prefs.getBytes(key, &cal[m], sizeof(Calib));
  }
  prefs.end();
}

void saveCalib() {
  prefs.begin("mando", false);
  for (int m = 0; m < 2; m++) {
    char key[8];
    snprintf(key, sizeof key, "cal%d", m);
    prefs.putBytes(key, &cal[m], sizeof(Calib));
  }
  prefs.end();
}

void printInfo() {
  for (int m = 0; m < NUM_MANDOS; m++) {
    Serial.printf("{\"info\":\"%s\",\"zero\":[%u,%u,%u],\"home\":%ld,\"grip\":[%d,%d],\"ok\":%u}\n",
                  MANDO_NAME[m], cal[m].zero[0], cal[m].zero[1], cal[m].zero[2], (long)cal[m].home,
                  cal[m].grip_closed, cal[m].grip_open, status_ok[m]);
  }
}

void handleCommand(String cmd) {
  cmd.trim();
  cmd.toUpperCase();
  if (cmd == "ZERO") {
    for (int m = 0; m < NUM_MANDOS; m++)
      for (int a = 0; a < 3; a++) cal[m].zero[a] = raw[m][a];
  } else if (cmd == "HOME") {
    for (int m = 0; m < NUM_MANDOS; m++) cal[m].home = turns[m].total;
  } else if (cmd == "GRIP OPEN") {
    for (int m = 0; m < NUM_MANDOS; m++) cal[m].grip_open = grip_raw[m];
  } else if (cmd == "GRIP CLOSED") {
    for (int m = 0; m < NUM_MANDOS; m++) cal[m].grip_closed = grip_raw[m];
  } else if (cmd == "INFO") {
    printInfo();
    return;
  } else {
    Serial.printf("{\"error\":\"comando desconocido: %s\"}\n", cmd.c_str());
    return;
  }
  saveCalib();
  Serial.printf("{\"ack\":\"%s\"}\n", cmd.c_str());
}

// ---------------- Programa ----------------
void setup() {
  Serial.begin(BAUD);
  Wire.begin(PIN_SDA, PIN_SCL, I2C_HZ);
  analogReadResolution(12);
  for (int m = 0; m < NUM_MANDOS; m++) analogSetPinAttenuation(PIN_GRIP[m], ADC_11db);
  loadCalib();
  // Nota: el contador de vueltas empieza en 0 al encender. Haz HOME en cada sesión
  // (vara en el tope inferior) antes de usar la profundidad.
}

String rx;
uint32_t next_us = 0;

void loop() {
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n') { handleCommand(rx); rx = ""; }
    else if (rx.length() < 32) rx += c;
  }

  uint32_t now = micros();
  if (int32_t(now - next_us) < 0) return;
  next_us = now + PERIOD_US;

  for (int m = 0; m < NUM_MANDOS; m++) {
    status_ok[m] = 0;
    for (int a = 0; a < 4; a++) {
      uint16_t v;
      bool ok = readEncoder(CH[m][a], &v);
      if (ok) { raw[m][a] = v; status_ok[m] |= (1u << a); }
    }
    if (status_ok[m] & 0x08) turns[m].update(raw[m][3]);
    grip_raw[m] = analogRead(PIN_GRIP[m]);
    if (grip_raw[m] > 50 && grip_raw[m] < 4045) status_ok[m] |= 0x10;
  }

  Serial.printf("{\"v\":1,\"t\":%lu", (unsigned long)(now / 1000));
  for (int m = 0; m < NUM_MANDOS; m++) {
    float p = mando::relDegrees(raw[m][0], cal[m].zero[0], SIGN[m][0]);
    float y = mando::relDegrees(raw[m][1], cal[m].zero[1], SIGN[m][1]);
    float r = mando::relDegrees(raw[m][2], cal[m].zero[2], SIGN[m][2]);
    float d = mando::depthMm(turns[m].total, cal[m].home, HOME_DEPTH_MM, MM_PER_TURN, DEPTH_SIGN[m]);
    float g = mando::gripNorm(grip_raw[m], cal[m].grip_closed, cal[m].grip_open);
    Serial.printf(",\"%s\":{\"p\":%.2f,\"y\":%.2f,\"r\":%.2f,\"d\":%.1f,\"g\":%.3f,\"s\":%u}",
                  MANDO_NAME[m], p, y, r, d, g, status_ok[m]);
  }
  Serial.print("}\n");
}
