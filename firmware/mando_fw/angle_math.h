// Lógica pura del mando (sin Arduino): se prueba en la PC con firmware/test/.
#pragma once
#include <stdint.h>

namespace mando {

constexpr int32_t kCounts = 4096;  // AS5600: 12 bits por vuelta

// Diferencia más corta entre dos lecturas crudas, en cuentas (-2048..2047).
inline int32_t shortestDelta(uint16_t from, uint16_t to) {
  int32_t d = int32_t(to) - int32_t(from);
  if (d >= kCounts / 2) d -= kCounts;
  if (d < -kCounts / 2) d += kCounts;
  return d;
}

// Ángulo en grados relativo al cero, envuelto a [-180, 180).
inline float relDegrees(uint16_t raw, uint16_t zero, int8_t sign) {
  return sign * shortestDelta(zero, raw) * (360.0f / kCounts);
}

// Cuenta vueltas de la polea de inserción. Hay que llamarlo más rápido que
// media vuelta de polea (a 100 Hz equivale a más de 3 m/s: nunca pasa).
struct TurnCounter {
  bool started = false;
  uint16_t last = 0;
  int32_t total = 0;  // cuentas acumuladas desde el inicio

  void update(uint16_t raw) {
    if (!started) { started = true; last = raw; total = 0; return; }
    total += shortestDelta(last, raw);
    last = raw;
  }
};

// Profundidad de la punta (mm desde el fulcro).
// home_counts: total del contador cuando la vara estaba en la posición de referencia.
// home_depth_mm: profundidad conocida en esa posición.
// mm_per_turn: circunferencia efectiva de la polea (calibrar).
// sign: +1 si al meter la vara el contador sube, -1 si baja.
inline float depthMm(int32_t total, int32_t home_counts, float home_depth_mm,
                     float mm_per_turn, int8_t sign) {
  return home_depth_mm + sign * float(total - home_counts) * mm_per_turn / kCounts;
}

// Apertura normalizada 0 (cerrada) .. 1 (abierta) con calibración de dos puntos.
inline float gripNorm(int raw, int raw_closed, int raw_open) {
  if (raw_open == raw_closed) return 0.0f;
  float g = float(raw - raw_closed) / float(raw_open - raw_closed);
  return g < 0 ? 0 : (g > 1 ? 1 : g);
}

}  // namespace mando
