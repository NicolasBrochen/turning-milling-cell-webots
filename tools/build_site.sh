#!/usr/bin/env bash
# Builds site/: Webots HTML5 animation of the turning + milling cell (interactive 3D, plays in any browser).
#   tools/build_site.sh            (START=0 END=270 simulated seconds by default: tool setting, lathe and mill cycles, rail moves)
#   NO_RECORD=1 tools/build_site.sh  -> only redo the page layout (description, index, thumbnail)
# Publish on GitHub Pages: site/ is git-ignored on main and committed alone on the gh-pages branch
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/tools/webots_env.sh"     # Webots for Windows when available (WEBOTS_MODE=linux forces Linux)
START=${START:-0}
END=${END:-270}
STEP=${STEP:-16}                  # time step of the recording (ms): 16 ms keeps the animation file small
if [ -z "${NO_RECORD:-}" ]; then
  prepare_run_root
  tmp="$RUN_ROOT/worlds/.site_record.wbt"
  sed "s/basicTimeStep 8/basicTimeStep $STEP/" "$ROOT/worlds/mixed_cell.wbt" > "$tmp"
  cat >> "$tmp" <<WBT
Robot {
  name "animation_recorder"
  controller "animation_recorder"
  controllerArgs [ "../../site/mixed_cell.html" "$START" "$END" ]
  supervisor TRUE
}
WBT
  rm -rf "$RUN_ROOT"/site/mixed_cell.{html,css,json,w3d}
  mkdir -p "$RUN_ROOT/site" "$ROOT/site"
  run_webots "$tmp" --batch --mode=fast --minimize --stdout --stderr > "$ROOT/site/.build.log" 2>&1 || true
  rm -f "$tmp"
  for f in mixed_cell.html mixed_cell.json mixed_cell.w3d; do
    [ -s "$RUN_ROOT/site/$f" ] || { echo "✗ site/$f missing (see site/.build.log)"; exit 1; }
  done
  if [ "$RUN_ROOT" != "$ROOT" ]; then
    rm -f "$ROOT"/site/mixed_cell.{html,css,json,w3d}
    cp "$RUN_ROOT"/site/mixed_cell.{html,css,json,w3d} "$ROOT/site/"
  fi
  grep -E "COLLISION|gripped|contact|failed|Crates exchanged|Traceback|Error" "$ROOT/site/.build.log" | tail -n 40 || true
fi
rm -f "$ROOT/site/.build.log"
# meshes and textures referenced by the animation (vendor CAD converted to OBJ): url "meshes/<name>.obj",
# "textures/<name>.png"; only the referenced files are copied (names are unique across protos/meshes/*/)
rm -rf "$ROOT/site/meshes" "$ROOT/site/textures"; mkdir -p "$ROOT/site/meshes" "$ROOT/site/textures"
grep -oE '"(meshes|textures)/[A-Za-z0-9_.-]+"' "$ROOT/site/mixed_cell.w3d" | tr -d '"' | sort -u | while read -r f; do
  src=$(ls "$ROOT"/protos/meshes/*/"$(basename "$f")" 2>/dev/null | head -1)
  [ -n "$src" ] || { echo "✗ $f not found in protos/meshes"; exit 1; }
  cp "$src" "$ROOT/site/$f"
done
python3 - "$ROOT/site/mixed_cell.html" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
desc = ("<p><strong>Robotic turning + milling cell</strong> (Webots R2025a): a UR12e on a Rollon CTU linear rail "
        "tends a Haas ST-20 lathe and a Haas VF-1 vertical machining centre, with a dual SCHUNK EGK 40 gripper and "
        "a SCHUNK KSP3 vice.<br><br>"
        "Tool-length measurement on the VF-1 at start-up, blanks from a crate, turning on the ST-20, transfer along "
        "the rail, milling on the VF-1, finished parts to the output crate; SICK microScan3 laser scanners guard the "
        "cell.<br>"
        "Left click: orbit · right click: pan · mouse wheel: zoom · bottom bar: play / scrub the timeline.<br><br>"
        "Source code: <a href='https://github.com/NicolasBrochen/turning-milling-cell-webots'>"
        "github.com/NicolasBrochen/turning-milling-cell-webots</a></p>")
s = re.sub(r'<div class="description-container">.*?</div>', '<div class="description-container">' + desc + '</div>', s, flags=re.S)
s = re.sub(r"<h1>.*?</h1>", "<h1>3D animation: <strong>Robotic turning + milling cell</strong></h1>", s, flags=re.S)
s = re.sub(r"<title>.*?</title>", "<title>Robotic turning + milling cell (Webots)</title>", s, flags=re.S)
s = s.replace("<html xmlns=", "<html lang=\"en\" xmlns=") if 'lang="en"' not in s else s
s = s.replace("If the animation is not loading correctly", "If the animation does not load correctly")
open(p, "w", encoding="utf-8").write(s)
PY
cat > "$ROOT/site/index.html" <<'HTML'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta http-equiv="refresh" content="0; url=mixed_cell.html">
  <title>Robotic turning + milling cell (Webots)</title>
</head>
<body>
  <p><a href="mixed_cell.html">Open the 3D animation of the turning + milling cell</a></p>
</body>
</html>
HTML
[ -s "$ROOT/docs/mixed_cell.jpg" ] && ffmpeg -loglevel error -y -i "$ROOT/docs/mixed_cell.jpg" -vf scale=768:-1 -q:v 4 "$ROOT/site/mixed_cell.jpg"
touch "$ROOT/site/.nojekyll"
du -sh "$ROOT/site"
