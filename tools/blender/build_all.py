"""
Echo Squad - Master Blender 5.x Asset Pipeline Runner
Runs:
  1. generate_pbr_textures.py  (1024x1024 Albedo/Normal/ORM/Emissive PBR suite)
  2. build_operators.py        (3 articulated high-detail third-person operators)
  3. build_enemies.py          (3 hostile archetypes incl. Juggernaut & Sentry Turret)
  4. build_environment.py      (9 modular CQB architectural & cover GLB props)
  5. Prints polygon/material audit for ordinary-PC performance verification
"""

import os
import sys
import time

sys.path.insert(0, os.path.dirname(__file__))

import generate_pbr_textures
import build_operators
import build_enemies
import build_environment


def main() -> None:
    t0 = time.time()
    print("=" * 68)
    print("  ECHO SQUAD :: BLENDER 5.x AAA PBR ASSET PIPELINE")
    print("=" * 68)
    generate_pbr_textures.main()
    build_operators.main()
    build_enemies.main()
    build_environment.main()
    elapsed = time.time() - t0
    print("=" * 68)
    print(f"  PIPELINE COMPLETE in {elapsed:.1f}s")
    print("=" * 68)


if __name__ == "__main__":
    main()
