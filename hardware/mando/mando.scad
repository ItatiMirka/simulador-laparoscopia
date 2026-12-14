/* =====================================================================
   MANDO LAPAROSCÓPICO HÍBRIDO v1  (tipo LapTitude)
   Unidades: mm.  OpenSCAD 2021+.

   Sistema de coordenadas (igual que en el firmware y el simulador):
     - Origen (0,0,0) = fulcro (punto de giro del trócar).
     - Z+ hacia arriba (hacia el mango). La vara entra a la cavidad hacia Z-.
     - Pitch (cabeceo) gira sobre el eje X.  Yaw (guiñada) gira sobre el eje Y.
     - Ambos ejes se cruzan en el origen.

   Cadena mecánica:
     base (fija) --pitch/X--> horquilla --yaw/Y--> cuna --roll/Z--> collar --desliza--> vara
   Sensores (todos AS5600 por I2C, excepto la apertura):
     pitch : imán en la punta del pin X, sensor en la torre de la base
     yaw   : imán en la punta del pin Y, sensor en la horquilla
     roll  : collar con polea GT2 20T -> correa 110 mm -> polea 20T en pin con imán
     inserción: hilo de un carrete retráctil que da una vuelta a una polea Ø20 con imán
     apertura: imán en la palanca del mango + sensor Hall lineal SS49E

   PART selecciona qué pieza exportar a STL:
     "assembly", "base", "yoke", "cradle", "collar", "sensor_plate",
     "magnet_cap", "idler_pulley", "swivel", "handle_body", "handle_lever",
     "coupon"   (probetas de ajuste: imprimir PRIMERO)
   Los ángulos PITCH/YAW/ROLL/DEPTH sólo afectan a "assembly".
   ===================================================================== */

PART  = "assembly";
PITCH = 0;     // grados
YAW   = 0;     // grados
ROLL  = 0;     // grados
DEPTH = 120;   // mm desde el fulcro hasta la punta de la vara

$fn = 64;
e = 0.01;

// ---------- Piezas comerciales ----------
shaft_d      = 5;      // vara de acero o eje D de 5 mm
shaft_flat   = 0.5;    // profundidad del plano del eje D
shaft_len    = 330;    // largo útil de la vara (como un instrumento real)
b625 = [5, 16, 5];     // rodamiento 625ZZ  (int, ext, ancho)
b688 = [8, 16, 5];     // rodamiento 688ZZ
pin_d        = 5;      // pines de acero Ø5
m3_d         = 3.3;
m3_nut       = 6.4;    // entre caras + juego
magnet_d     = 6;      // imán diametral 6x2.5 (viene con el módulo AS5600)
magnet_h     = 2.5;
as5600_pcb   = [23, 23, 1.6]; // módulo AS5600 común (azul/morado)
as5600_holes = 16;     // separación aproximada de agujeros; MEDIR tu módulo
gt2_od       = 16;     // polea GT2 20T: diámetro exterior aprox.
gt2_h        = 16;     // altura total de la polea con su cubo

// ---------- Ajustes de impresión (calibrar con PART="coupon") ----------
seat_clear   = 0.20;   // holgura diametral en alojamientos de rodamiento
press_clear  = -0.10;  // pines a presión (negativo = más apretado)
slide_clear  = 0.30;   // holgura de piezas que deslizan

// ---------- Geometría principal ----------
// Cuna (gira en yaw dentro de la horquilla; lleva el roll y la inserción)
cr_tube_od   = 24;
cr_z0        = -18;    // fondo del tubo
cr_z1        = 30;     // tope del tubo
cr_boss      = [10, 8, 14];   // jefes de los pines Y (x, largo y, z)
cr_boss_y0   = 9;      // empiezan en |y| = 9
plat_z0      = 32;     // plataforma superior (sobre la horquilla)
plat_t       = 6;
plat_x       = 20;
plat_y       = 50;     // la plataforma va de -50 a +50 en Y
belt_c       = 35;     // distancia entre poleas GT2 20T con correa cerrada de 110 mm
idler_d      = 20;     // polea de la inserción
idler_y      = -(5 + idler_d/2 + 0);  // centro de la polea: tangente vertical en y=-5
idler_z      = plat_z0 + plat_t + 14;

// Horquilla (gira en pitch sobre la base; aloja los rodamientos del yaw)
yk_in_x      = 34;     // medio ancho interior en X (deja girar la cuna ±45°)
yk_in_y      = 18.5;   // medio ancho interior en Y
yk_bar       = 9;      // grosor de las barras
yk_h         = 20;     // alto (Z) -> cabe un rodamiento de Ø16
yk_out_x     = yk_in_x + yk_bar;  // 43
yk_out_y     = yk_in_y + 10;      // 28.5

// Base (torres del pitch + rieles). Se atornilla a la tapa de la caja.
tw_gap       = 2;      // holgura horquilla-torre
tw_x0        = yk_out_x + tw_gap;   // 45
tw_w         = 12;     // ancho de la torre en X
tw_y         = 26;     // ancho de la torre en Y
tw_top       = 14;
base_z0      = -34;    // apoyo sobre la tapa de la caja (debajo del barrido de la horquilla, -30.2)
tw_slant     = 8;      // cuánto se abre la torre hacia afuera en la parte baja
base_t       = 6;
rail_y       = 70;     // los rieles van en |y| = rail_y (lejos del barrido)
rail_w       = 12;

// Mango
hd_w         = 14;     // grosor del mango (X)
hd_bore_d    = 25;     // profundidad del agujero de la vara en el mango
hd_min_h     = 70;     // altura mínima del fondo del mango sobre el fulcro (tope de inserción)

// =====================================================================
// Utilidades
module cyl_x(d, h, c=true) rotate([0, 90, 0]) cylinder(d=d, h=h, center=c);
module cyl_y(d, h, c=true) rotate([-90, 0, 0]) cylinder(d=d, h=h, center=c);
module d_bore(d, h, flat, c=true) intersection() {
  cylinder(d=d, h=h, center=c);
  translate([-d, -d/2 + flat, c ? -h : 0]) cube([2*d, 2*d, 2*h]);
}
module ring2d(od, id) difference() { circle(d=od); circle(d=id); }
// mapea (x2d, y2d, z_ext) -> (X=z_ext, Y=x2d, Z=y2d): perfiles 2D en el plano YZ
module yz_extrude(t) multmatrix([[0,0,1,0],[1,0,0,0],[0,1,0,0],[0,0,0,1]])
  linear_extrude(height=t, center=true) children();

// Soporte para un módulo AS5600 mirando a lo largo de -Z local, a "gap" del imán.
module sensor_plate() {
  difference() {
    translate([-as5600_pcb[0]/2 - 3, -as5600_pcb[1]/2 - 3, 0])
      cube([as5600_pcb[0] + 6, as5600_pcb[1] + 6, 3]);
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*as5600_holes/2, sy*as5600_holes/2, -1]) cylinder(d=2.4, h=5);
    translate([0, 0, -1]) cylinder(d=8, h=5);   // ventana para el chip
  }
}
// Capuchón portaimán que se encaja a presión en la punta de un pin Ø5
module magnet_cap() {
  difference() {
    cylinder(d=7.5, h=6);   // Ø7,5: no toca la pista exterior del 625
    translate([0, 0, -e]) cylinder(d=pin_d + press_clear, h=3.5);
    translate([0, 0, 6 - magnet_h]) cylinder(d=magnet_d + 0.15, h=magnet_h + e);
  }
}

// =====================================================================
// BASE: dos torres con rodamientos 625 en el eje X (z=0) + rieles lejos del barrido.
// La cara interior de cada torre se inclina hacia afuera abajo para que la vara
// no la toque con pitch y yaw de 45° a la vez (vara a 60° de la vertical).
module tower(s) {
  // s = +1 torre derecha, -1 torre izquierda (espejo)
  mirror([s > 0 ? 0 : 1, 0, 0]) hull() {
    translate([tw_x0, -tw_y/2, -12]) cube([tw_w, tw_y, tw_top + 12]);
    translate([tw_x0 + tw_slant, -tw_y/2, base_z0]) cube([tw_w, tw_y, base_t]);
  }
}
module base() {
  difference() {
    union() {
      for (s = [-1, 1]) {
        tower(s);
        // pie de la torre (sólo hacia afuera)
        mirror([s > 0 ? 0 : 1, 0, 0])
          translate([tw_x0 + tw_slant, -tw_y/2 - 8, base_z0]) cube([tw_w + 14, tw_y + 16, base_t]);
        // brazo hacia los rieles
        mirror([s > 0 ? 0 : 1, 0, 0])
          translate([tw_x0 + tw_slant, -rail_y - rail_w/2, base_z0]) cube([tw_w, 2*rail_y + rail_w, base_t]);
      }
      // rieles que unen las torres (mantienen los ejes coaxiales)
      for (sy = [-1, 1])
        translate([-tw_x0 - tw_slant - tw_w, sy*rail_y - rail_w/2, base_z0])
          cube([2*(tw_x0 + tw_slant + tw_w), rail_w, base_t]);
    }
    for (s = [-1, 1]) {
      // paso del pin y asiento del 625 abierto hacia afuera
      translate([s*(tw_x0 + tw_w/2), 0, 0]) cyl_x(pin_d + slide_clear + 0.2, tw_w + 2);
      translate([s > 0 ? tw_x0 + tw_w - b625[2] - 0.2 : -tw_x0 - tw_w - e, 0, 0])
        rotate([0, 90, 0]) cylinder(d=b625[1] + seat_clear, h=b625[2] + 0.2 + e);
      // agujeros del soporte del sensor de pitch (tornillo M2 autorroscante)
      for (sy = [-1, 1], sz = [-1, 1])
        translate([s*(tw_x0 + tw_w - 4), sy*9, sz*9]) cyl_x(2.2, 9);
      // agujeros de fijación a la tapa (M4)
      for (sy = [-1, 1])
        translate([s*(tw_x0 + tw_slant + tw_w + 8), sy*(tw_y/2 + 2), base_z0 - 1]) cylinder(d=4.4, h=base_t + 2);
    }
  }
}

// =====================================================================
// HORQUILLA: marco rectangular. Pines X a presión (pitch); rodamientos 625 en Y (yaw).
module yoke() {
  difference() {
    union() {
      difference() {
        translate([-yk_out_x, -yk_out_y, -yk_h/2]) cube([2*yk_out_x, 2*yk_out_y, yk_h]);
        translate([-yk_in_x, -yk_in_y, -yk_h/2 - 1]) cube([2*yk_in_x, 2*yk_in_y, yk_h + 2]);
      }
      // postes para la placa del sensor de yaw (lado +Y)
      for (sx = [-1, 1], sz = [-1, 1])
        translate([sx*9, yk_out_y, sz*7]) cyl_y(5, 6.5, false);
    }
    // pines X (pitch) a presión, entran desde afuera
    for (s = [-1, 1])
      translate([s*(yk_out_x - 7), 0, 0]) cyl_x(pin_d + press_clear, 14.5);
    // asientos 625 en Y, abiertos hacia adentro, con paso del pin
    for (s = [-1, 1]) {
      translate([0, s > 0 ? yk_in_y - e : -yk_in_y - b625[2] - 0.2, 0])
        rotate([-90, 0, 0]) cylinder(d=b625[1] + seat_clear, h=b625[2] + 0.2 + e);
      translate([0, s*(yk_in_y + 5), 0]) cyl_y(pin_d + 1.0, 20);
    }
    // agujeros para tornillos de la placa del sensor
    for (sx = [-1, 1], sz = [-1, 1])
      translate([sx*9, yk_out_y + 2, sz*7]) cyl_y(2.2, 10, false);
    // aligerado
    for (s = [-1, 1]) translate([s*(yk_in_x + yk_bar/2), 17, 0]) cube([4, 10, yk_h + 2], center=true);
  }
}

// =====================================================================
// CUNA: tubo con dos 688 (roll), jefes con pines Y (yaw), plataforma superior.
module cradle() {
  difference() {
    union() {
      translate([0, 0, cr_z0]) cylinder(d=cr_tube_od, h=cr_z1 - cr_z0);
      // jefes de los pines Y
      for (s = [-1, 1])
        translate([-cr_boss[0]/2, s > 0 ? cr_boss_y0 : -cr_boss_y0 - cr_boss[1], -cr_boss[2]/2])
          cube([cr_boss[0], cr_boss[1], cr_boss[2]]);
      // columna hacia la plataforma
      translate([-plat_x/2, -9, cr_z1 - 4]) cube([plat_x, 18, plat_z0 - cr_z1 + 4 + e]);
      // plataforma
      translate([-plat_x/2, -plat_y, plat_z0]) cube([plat_x, 2*plat_y, plat_t]);
      // torre del sensor de roll (polea con imán en +Y)
      translate([-plat_x/2, belt_c - 10, plat_z0]) cube([4, 20, plat_t + gt2_h + 14]);
      translate([-plat_x/2, belt_c - 10, plat_z0 + plat_t + gt2_h + 10]) cube([plat_x, 20, 4]);
      // soportes de la polea de inserción (eje X) en -Y
      translate([-10, idler_y - 7, plat_z0]) cube([5, 14, idler_z - plat_z0 + 7]);    // lleva el pin
      translate([5, idler_y - 9, plat_z0]) cube([3, 18, idler_z - plat_z0 + 9]);      // lleva el sensor
      // soporte del carrete retráctil (pinza de credencial) al final de -Y
      translate([-plat_x/2, -plat_y, plat_z0]) cube([plat_x, 4, 22]);
    }
    // paso del collar y asientos 688 arriba y abajo
    translate([0, 0, cr_z0 - 1]) cylinder(d=b688[0] + 1.5, h=200);
    translate([0, 0, cr_z0 - e]) cylinder(d=b688[1] + seat_clear, h=b688[2] + 0.2);
    translate([0, 0, cr_z1 - b688[2] - 0.2]) cylinder(d=b688[1] + seat_clear, h=b688[2] + 0.2 + e);
    // espacio libre para la polea GT2 del collar sobre la plataforma
    translate([0, 0, plat_z0 + plat_t]) cylinder(d=gt2_od + 6, h=gt2_h + 2);
    // pines Y a presión en los jefes
    for (s = [-1, 1])
      translate([0, s*(cr_boss_y0 + cr_boss[1]/2 + 0.5), 0]) cyl_y(pin_d + press_clear, cr_boss[1] + 1);
    // polea del sensor de roll: rodamiento 625 en la plataforma + paso del pin
    translate([0, belt_c, plat_z0 - e]) cylinder(d=b625[1] + seat_clear, h=b625[2] + 0.2);
    translate([0, belt_c, plat_z0]) cylinder(d=pin_d + 1, h=50);
    // pin corto Ø5 a presión en el soporte -X; la polea gira sobre él
    translate([-7.5, idler_y, idler_z]) cyl_x(pin_d + press_clear, 5 + 2*e);
    // ventana para el chip del AS5600 en el soporte +X (el imán queda a ~2 mm)
    translate([6.5, idler_y, idler_z]) cube([4, 11, 11], center=true);
    // paso del hilo hacia el carrete
    translate([0, -plat_y + 2, plat_z0 + 12]) cyl_y(4, 10);
    // tornillos de la placa del sensor de roll (arriba)
    for (sx = [-1, 1], sy = [-1, 1])
      translate([sx*6, belt_c + sy*6, plat_z0 + plat_t + gt2_h + 9]) cylinder(d=2.2, h=8);
    // tornillos de la placa del sensor de inserción (lado +X del soporte)
    for (sy = [-1, 1], sz = [-1, 1])
      translate([6.5, idler_y + sy*7.5, idler_z + sz*7.5]) cyl_x(1.8, 8);
  }
}

// =====================================================================
// COLLAR: tubo Ø8 que gira en los 688. Agujero en D: la vara desliza pero gira con él.
module collar() {
  len = (plat_z0 + plat_t + gt2_h) - (cr_z0 - 2);
  difference() {
    union() {
      cylinder(d=b688[0] - 0.05, h=len);
      cylinder(d=10, h=2);                  // reborde inferior: apoya en la pista interior del 688
    }
    translate([0, 0, -1]) d_bore(shaft_d + slide_clear, len + 2, shaft_flat, false);
  }
}

// POLEA DE INSERCIÓN: Ø20 con ranura para el hilo y alojamiento del imán en la cara.
module idler_pulley() {
  difference() {
    cylinder(d=idler_d + 4, h=8, center=true);
    rotate_extrude() translate([idler_d/2 + 1.2, 0]) circle(d=2.4);  // ranura del hilo
    translate([0, 0, -4 - e]) cylinder(d=pin_d + slide_clear, h=5.5);   // gira sobre el pin
    translate([0, 0, 4 - magnet_h]) cylinder(d=magnet_d + 0.15, h=magnet_h + e);
    translate([0, 0, -1.5]) rotate([90, 0, 0]) cylinder(d=1.5, h=20);  // agujero para atar el hilo
  }
}

// ANILLO GIRATORIO: va en la vara bajo el mango; la vara gira dentro, el hilo se ata a la oreja.
module swivel() {
  difference() {
    union() {
      cylinder(d=12, h=6);
      translate([-3, -5 - 6, 0]) cube([6, 8, 6]);   // oreja con el hilo en y = -5
    }
    translate([0, 0, -1]) cylinder(d=shaft_d + slide_clear + 0.2, h=8);
    translate([0, -9, 3]) cyl_x(1.5, 10);
  }
}

// =====================================================================
// MANGO (perfil en el plano YZ, extruido en X). Origen = punto donde la vara entra.
// Cuerpo fijo con anillo de dedos; palanca con anillo de pulgar que gira en un tornillo M3.
hd_pivot = [-6, 38];            // (y, z) del pivote de la palanca
module handle_body_2d() {
  difference() {
    union() {
      // cuello sobre la vara
      translate([-8, 0]) square([16, 40]);
      // cuerpo hacia atrás y abajo
      hull() {
        translate([-6, 30]) circle(r=10);
        translate([-42, 6]) circle(r=8);
      }
      // anillo de dedos (fijo)
      translate([-58, -6]) ring2d(36, 24);
    }
    translate([-58, -6]) circle(d=24);
    // ranura para la palanca
    translate([-16, 34]) square([12, 20]);
  }
}
module handle_body() {
  difference() {
    yz_extrude(hd_w) handle_body_2d();
    // agujero de la vara (D) + tornillo prisionero M3
    translate([0, 0, -e]) d_bore(shaft_d + 0.15, hd_bore_d, shaft_flat, false);
    translate([0, 3, 12]) cyl_y(m3_d, 10, false);
    translate([0, 5.5, 12]) cube([m3_nut + 0.6, 2.8, 20], center=true);
    // pivote M3 de la palanca (a lo largo de X)
    translate([0, hd_pivot[0], hd_pivot[1]]) cyl_x(m3_d, hd_w + 2);
    // ranura central para la palanca (la palanca mide 6 mm de grosor)
    translate([-3.4, -18, 30]) cube([6.8, 18, 30]);
    // alojamiento del sensor Hall SS49E (cara al imán de la palanca)
    translate([0, hd_pivot[0] + 9, hd_pivot[1] - 7]) cube([4.4, 1.8, 6.5], center=true);
    // canal del cable del Hall, baja por el cuello
    translate([3.5, 2, -1]) cylinder(d=3, h=36);
    // gancho para la liga de retorno (agujero pasante)
    translate([0, -30, 14]) cyl_x(3, hd_w + 2);
  }
}
module handle_lever() {
  difference() {
    union() {
      yz_extrude(6) {
        hull() {
          translate([hd_pivot[0], hd_pivot[1]]) circle(r=6);
          translate([-30, 70]) circle(r=6);
        }
        translate([-42, 82]) ring2d(32, 22);
      }
    }
    translate([0, hd_pivot[0], hd_pivot[1]]) cyl_x(m3_d, 10);
    // imán de la palanca (cara hacia el Hall)
    translate([0, hd_pivot[0] + 6, hd_pivot[1] - 3]) cyl_y(magnet_d + 0.15, magnet_h + 0.2);
    // agujero de la liga
    translate([0, -24, 62]) cyl_x(3, 10);
  }
}

// =====================================================================
// PROBETAS: imprimir primero para ajustar seat_clear y press_clear con TUS rodamientos.
module coupon() {
  for (i = [0:3]) translate([i*24, 0, 0]) difference() {
    cylinder(d=22, h=6);
    translate([0, 0, 1]) cylinder(d=b625[1] + [0.0, 0.1, 0.2, 0.3][i], h=6);
    translate([0, 0, -1]) cylinder(d=pin_d + [-0.2, -0.1, 0.0, 0.1][i], h=10);
    translate([-9, -9, 5.4]) linear_extrude(1) text(str(i), size=4);
  }
  translate([0, 30, 0]) collar_test();
}
module collar_test() difference() {
  cylinder(d=12, h=15);
  translate([0, 0, -1]) d_bore(shaft_d + slide_clear, 17, shaft_flat, false);
}

// =====================================================================
// VARA (sólo para visualizar)
module shaft_vis() color("silver")
  translate([0, 0, -DEPTH]) d_bore(shaft_d, shaft_len, shaft_flat, false);

module assembly() {
  color("#64748b") base();
  rotate([PITCH, 0, 0]) {
    color("#2563eb") yoke();
    rotate([0, YAW, 0]) {
      color("#14b8a6") cradle();
      rotate([0, 0, ROLL]) {
        color("#f59e0b") translate([0, 0, cr_z0 - 2]) collar();
        shaft_vis();
        color("#1e293b") translate([0, 0, shaft_len - DEPTH]) handle_body();
        color("#0f172a") translate([0, 0, shaft_len - DEPTH]) handle_lever();
        color("#334155") translate([0, 0, shaft_len - DEPTH - 8]) swivel();
      }
      color("#e5e7eb") translate([0, idler_y, idler_z]) rotate([0, 90, 0]) idler_pulley();
    }
  }
}

if      (PART == "assembly")     assembly();
else if (PART == "base")         base();
else if (PART == "yoke")         yoke();
else if (PART == "cradle")       cradle();
else if (PART == "collar")       collar();
else if (PART == "sensor_plate") sensor_plate();
else if (PART == "magnet_cap")   magnet_cap();
else if (PART == "idler_pulley") idler_pulley();
else if (PART == "swivel")       swivel();
else if (PART == "handle_body")  handle_body();
else if (PART == "handle_lever") handle_lever();
else if (PART == "coupon")       coupon();
