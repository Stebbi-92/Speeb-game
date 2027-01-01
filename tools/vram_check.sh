#!/bin/bash
# (0.53, 4 GB cards) Every picture drawn on things in the world is imported VRAM compressed with mipmaps
# (tools/vram_textures.py --check). A new .glb's pictures come in raw: run python3 tools/vram_textures.py, then reimport.
cd "$(dirname "$0")/.."
python3 -I tools/vram_textures.py --check
