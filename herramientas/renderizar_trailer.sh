#!/usr/bin/env bash
# Renderiza el tráiler (el juego jugándose solo, scripts/trailer.gd) a video, cuadro por cuadro.
# Requisitos: Godot 4.7 en el PATH como "godot" y ffmpeg.
# Uso:  bash herramientas/renderizar_trailer.sh
set -e
cd "$(dirname "$0")/.."
mkdir -p trailer_render
# 1) Godot graba cada cuadro (30 fps exactos) y el audio del juego en un .avi
godot --path . --write-movie trailer_render/trailer.avi --fixed-fps 30 -- --trailer
# 2) Horizontal 16:9 (1920x1080), píxeles nítidos
ffmpeg -y -i trailer_render/trailer.avi \
  -vf "scale=1600:1080:flags=neighbor,pad=1920:1080:(ow-iw)/2:(oh-ih)/2:black" \
  -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k trailer_render/trailer_16x9.mp4
# 3) Vertical 9:16 para Instagram / Reels (1080x1920)
ffmpeg -y -i trailer_render/trailer.avi \
  -vf "scale=1080:729:flags=neighbor,pad=1080:1920:0:(oh-ih)/2:black" \
  -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k trailer_render/trailer_9x16.mp4
echo "Listo: trailer_render/trailer_16x9.mp4 y trailer_render/trailer_9x16.mp4"
