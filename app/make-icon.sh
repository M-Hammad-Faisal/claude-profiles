#!/bin/bash
# Regenerates app/Icon.icns: two account silhouettes on a gradient tile.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/icon.js" <<'JS'
ObjC.import('AppKit');
function run(argv) {
  var S = 1024, canvas = $.NSImage.alloc.initWithSize($.NSMakeSize(S, S));
  canvas.lockFocus;
  var tile = $.NSBezierPath.bezierPathWithRoundedRectXRadiusYRadius($.NSMakeRect(100, 100, 824, 824), 185, 185);
  var gradient = $.NSGradient.alloc.initWithStartingColorEndingColor(
    $.NSColor.colorWithCalibratedRedGreenBlueAlpha(0.20, 0.78, 0.74, 1),
    $.NSColor.colorWithCalibratedRedGreenBlueAlpha(0.36, 0.30, 0.86, 1));
  gradient.drawInBezierPathAngle(tile, -55);
  tile.addClip;
  function person(cx, headY, scale, alpha) {
    $.NSColor.colorWithCalibratedWhiteAlpha(1, alpha).setFill;
    var hr = 112 * scale;
    $.NSBezierPath.bezierPathWithOvalInRect($.NSMakeRect(cx - hr, headY - hr, 2 * hr, 2 * hr)).fill;
    var bw = 230 * scale, bh = 210 * scale, top = headY - hr - 28 * scale;
    $.NSBezierPath.bezierPathWithOvalInRect($.NSMakeRect(cx - bw, top - 2 * bh, 2 * bw, 2 * bh)).fill;
  }
  person(370, 640, 0.80, 0.55);
  person(620, 610, 1.0, 1.0);
  canvas.unlockFocus;
  var rep = $.NSBitmapImageRep.imageRepWithData(canvas.TIFFRepresentation);
  rep.representationUsingTypeProperties($.NSBitmapImageFileTypePNG, $()).writeToFileAtomically(argv[0], true);
}
JS
/usr/bin/osascript -l JavaScript "$tmp/icon.js" "$tmp/base.png"
mkdir "$tmp/i.iconset"
for px in 16 32 128 256 512; do
  sips -z $px $px "$tmp/base.png" --out "$tmp/i.iconset/icon_${px}x${px}.png" >/dev/null
  sips -z $((px*2)) $((px*2)) "$tmp/base.png" --out "$tmp/i.iconset/icon_${px}x${px}@2x.png" >/dev/null
done
iconutil -c icns "$tmp/i.iconset" -o "$here/Icon.icns"
echo "Wrote $here/Icon.icns"
