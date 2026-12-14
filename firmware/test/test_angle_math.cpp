// Pruebas en la PC de la lógica del firmware:
//   g++ -std=c++17 -Wall -Wextra -I../mando_fw test_angle_math.cpp -o t && ./t
#include <cassert>
#include <cmath>
#include <cstdio>
#include "angle_math.h"

using namespace mando;

static bool near(float a, float b, float tol = 0.01f) { return std::fabs(a - b) < tol; }

int main() {
  // Diferencia más corta, cruzando el cero en ambos sentidos
  assert(shortestDelta(4090, 5) == 11);
  assert(shortestDelta(5, 4090) == -11);
  assert(shortestDelta(0, 2047) == 2047);
  assert(shortestDelta(0, 2048) == -2048);

  // Ángulo relativo al cero y signo
  assert(near(relDegrees(1024, 0, +1), 90.0f));
  assert(near(relDegrees(1024, 0, -1), -90.0f));
  assert(near(relDegrees(100, 4000, +1), 196 * 360.0f / 4096));  // cruza el cero
  assert(near(relDegrees(2048 + 512, 512, +1), -180.0f));          // borde: [-180, 180)

  // Contador de vueltas: 2,5 vueltas hacia adelante y 1 hacia atrás, en pasos de 300 cuentas
  TurnCounter tc;
  uint16_t pos = 4000;
  tc.update(pos);
  int32_t expected = 0;
  for (int i = 0; i < 34; i++) { pos = (pos + 300) % 4096; tc.update(pos); expected += 300; }
  for (int i = 0; i < 14; i++) { pos = (pos + 4096 - 300) % 4096; tc.update(pos); expected -= 300; }
  assert(tc.total == expected);

  // Profundidad: 100 mm de hilo = 100/64.4 vueltas
  int32_t home = 1000;
  int32_t total = home + int32_t(100.0f / 64.4f * 4096);
  assert(near(depthMm(total, home, 235.0f, 64.4f, -1), 135.0f, 0.05f));
  assert(near(depthMm(home, home, 235.0f, 64.4f, -1), 235.0f));

  // Gatillo, incluido el caso con la escala invertida (imán al revés)
  assert(near(gripNorm(2000, 1000, 3000), 0.5f));
  assert(near(gripNorm(500, 1000, 3000), 0.0f));
  assert(near(gripNorm(2500, 3000, 1000), 0.25f));
  assert(near(gripNorm(10, 5, 5), 0.0f));

  std::puts("OK: todas las pruebas pasaron");
  return 0;
}
