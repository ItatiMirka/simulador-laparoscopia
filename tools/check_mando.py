#!/usr/bin/env python3
"""Exporta las piezas del mando a STL y comprueba choques en todo el rango de movimiento.

Uso:
    pip install trimesh manifold3d
    python3 tools/check_mando.py            # exporta STL a hardware/mando/stl/ y revisa
    python3 tools/check_mando.py --no-export

Qué revisa:
  1. Que cada STL sea un sólido cerrado (watertight).
  2. Choques entre cuerpos que se mueven entre sí (base, horquilla, cuna, instrumento)
     en una grilla de pitch x yaw de -RANGE a +RANGE grados, a profundidad mínima y máxima.
  3. Que la vara pase por la base sin tocarla.
Un choque menor a TOL_MM3 se ignora (contactos de borde por redondeo de mallas).
"""
import argparse
import itertools
import pathlib
import subprocess
import sys

import numpy as np
import trimesh

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCAD = ROOT / "hardware" / "mando" / "mando.scad"
OUT = ROOT / "hardware" / "mando" / "stl"
PARTS = ["base", "yoke", "cradle", "collar", "handle_body", "handle_lever", "swivel",
         "idler_pulley", "magnet_cap", "sensor_plate", "coupon"]

RANGE = 45          # grados por eje
import os
STEP = int(os.environ.get('STEP', 15))
DEPTHS = [30, 235]  # mm: mínima y máxima del diseño (ver README)
SHAFT_LEN = 330
TOL_MM3 = 1.0


def export():
    OUT.mkdir(parents=True, exist_ok=True)
    for p in PARTS:
        dst = OUT / f"{p}.stl"
        subprocess.run(["openscad", "-q", "-o", str(dst), "-D", f'PART="{p}"', str(SCAD)], check=True)
        print(f"exportado {dst.relative_to(ROOT)}")


def rot(axis, deg):
    return trimesh.transformations.rotation_matrix(np.radians(deg), axis)


def load(name):
    return trimesh.load(OUT / f"{name}.stl")


def inter_vol(a, b):
    # descarte rápido por cajas envolventes
    if np.any(a.bounds[1] < b.bounds[0]) or np.any(b.bounds[1] < a.bounds[0]):
        return 0.0
    r = trimesh.boolean.intersection([a, b], engine="manifold")
    return float(r.volume) if r is not None and not r.is_empty else 0.0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-export", action="store_true")
    args = ap.parse_args()
    if not args.no_export:
        export()

    ok = True
    print("\n1) Sólidos cerrados")
    meshes = {p: load(p) for p in PARTS}
    for p, m in meshes.items():
        print(f"   {p:14s} watertight={m.is_watertight}  volumen={m.volume/1000:6.1f} cm3")
        ok &= m.is_watertight

    base, yoke, cradle = meshes["base"], meshes["yoke"], meshes["cradle"]
    shaft = trimesh.creation.cylinder(radius=2.5, height=SHAFT_LEN, sections=32)
    shaft.apply_translation([0, 0, SHAFT_LEN / 2])  # de z=0 a z=SHAFT_LEN
    idler = meshes["idler_pulley"].copy()
    idler.apply_transform(rot([0, 1, 0], 90))
    idler.apply_translation([0, -15, 52])  # idler_y, idler_z de mando.scad
    # Volúmenes de piezas compradas que no están modeladas en detalle:
    #  - placa + módulo AS5600 del yaw, en la cara +Y de la horquilla
    yaw_sensor = trimesh.creation.box(bounds=[[-14.5, 35, -14.5], [14.5, 41, 14.5]])
    #  - placa + módulo AS5600 del roll, arriba de la torre de la cuna
    roll_sensor = trimesh.creation.box(bounds=[[-14.5, 20.5, 68], [14.5, 49.5, 75]])
    #  - carrete retráctil (Ø34 x 10) en la cara -Y de la cuna
    reel = trimesh.creation.cylinder(radius=17, height=10, sections=48)
    reel.apply_transform(rot([1, 0, 0], 90)); reel.apply_translation([0, -55, 44])
    cradle_grp = trimesh.util.concatenate([cradle, idler, roll_sensor, reel])
    yoke = trimesh.util.concatenate([yoke, yaw_sensor])

    print(f"\n2) Barrido pitch/yaw ±{RANGE}° cada {STEP}°, profundidades {DEPTHS} mm")
    angles = range(-RANGE, RANGE + 1, STEP)
    worst = {}
    names = ["base-horquilla", "base-cuna", "base-vara", "base-mango", "horquilla-cuna",
             "horquilla-mango", "cuna-mango"]
    for depth in DEPTHS:
        hz = SHAFT_LEN - depth  # altura del fondo del mango sobre el fulcro
        sh0 = shaft.copy(); sh0.apply_translation([0, 0, -depth])
        hb = meshes["handle_body"].copy(); hb.apply_translation([0, 0, hz])
        hl = meshes["handle_lever"].copy(); hl.apply_translation([0, 0, hz])
        sw = meshes["swivel"].copy(); sw.apply_translation([0, 0, hz - 8])
        handle_only = trimesh.util.concatenate([hb, hl, sw])
        for p, y in itertools.product(angles, angles):
            Tp = rot([1, 0, 0], p)
            Ty = Tp @ rot([0, 1, 0], y)
            yk = yoke.copy(); yk.apply_transform(Tp)
            cg = cradle_grp.copy(); cg.apply_transform(Ty)
            ho = handle_only.copy(); ho.apply_transform(Ty)
            sh = sh0.copy(); sh.apply_transform(Ty)
            vals = [inter_vol(base, yk), inter_vol(base, cg), inter_vol(base, sh),
                    inter_vol(base, ho), inter_vol(yk, cg), inter_vol(yk, ho), inter_vol(cg, ho)]
            for k, v in zip(names, vals):
                if v > worst.get(k, (0, None))[0]:
                    worst[k] = (v, (p, y, depth))
    for k in names:
        v, pose = worst.get(k, (0.0, None))
        flag = "OK    " if v <= TOL_MM3 else "CHOQUE"
        print(f"   {flag} {k:16s} peor={v:8.2f} mm3" + (f"  en pitch,yaw,prof={pose}" if pose else ""))
        ok &= v <= TOL_MM3

    print("\nRESULTADO:", "sin choques" if ok else "HAY PROBLEMAS")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
