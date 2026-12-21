#!/bin/bash
# fix_sample.sh — Extract .efk sample + Resources (textures) for local test

set -u
EFFEKSEER_DIR="$HOME/effekseer_test"
cd "$EFFEKSEER_DIR"

ZIP="/tmp/ef.zip"

# ── 1. Re-download zip (was deleted by earlier script) ──────────────────
if [ ! -f "$ZIP" ]; then
    echo "📦 Downloading Effekseer release zip..."
    curl -fL --retry 2 -o "$ZIP" \
        "https://github.com/effekseer/EffekseerForWebGL/releases/download/170e/EffekseerForWebGL170e.zip" || {
        echo "❌ Download failed"; exit 1
    }
fi

# ── 2. Extract ──────────────────────────────────────────────────────────
echo "📦 Extracting..."
rm -rf /tmp/ef_ex
mkdir -p /tmp/ef_ex
unzip -qo "$ZIP" -d /tmp/ef_ex

# ── 3. Locate Resources folder ──────────────────────────────────────────
RES_DIR=$(find /tmp/ef_ex -type d -name "Resources" | head -1)
if [ -z "$RES_DIR" ]; then
    echo "❌ No Resources folder found in zip"; exit 1
fi
echo "✓ Resources: $RES_DIR"

# ── 4. Copy Resources into server dir ───────────────────────────────────
rm -rf "$EFFEKSEER_DIR/Resources"
cp -r "$RES_DIR" "$EFFEKSEER_DIR/Resources"
echo "✓ Copied Resources → $EFFEKSEER_DIR/Resources"

# ── 5. Pick a sample .efk ───────────────────────────────────────────────
SAMPLE_REL=""
for cand in Resources/Laser01.efk Resources/Laser02.efk Resources/Simple_Sprite_FixedYAxis.efk; do
    if [ -f "$EFFEKSEER_DIR/$cand" ]; then
        SAMPLE_REL="$cand"
        break
    fi
done

if [ -z "$SAMPLE_REL" ]; then
    FIRST_EFK=$(find "$EFFEKSEER_DIR/Resources" -iname "*.efk" | head -1)
    [ -z "$FIRST_EFK" ] && { echo "❌ No .efk found"; exit 1; }
    SAMPLE_REL="${FIRST_EFK#$EFFEKSEER_DIR/}"
fi
echo "✓ Sample: $SAMPLE_REL"

# ── 6. Patch index.html to load the .efk from Resources/ ────────────────
if [ ! -f "$EFFEKSEER_DIR/index.html" ]; then
    echo "❌ index.html missing"; exit 1
fi

# Replace any existing sample path with our new one
sed -i "s|loadEffect('[^']*'|loadEffect('$SAMPLE_REL'|g" "$EFFEKSEER_DIR/index.html"

# Verify
if grep -q "loadEffect('$SAMPLE_REL'" "$EFFEKSEER_DIR/index.html"; then
    echo "✓ index.html updated to load: $SAMPLE_REL"
else
    echo "⚠️  Could not patch index.html automatically."
    echo "    Open it and change the loadEffect line to:"
    echo "    context.loadEffect('$SAMPLE_REL', 1.0, ...)"
fi

# ── 7. Cleanup ──────────────────────────────────────────────────────────
rm -rf /tmp/ef_ex "$ZIP"

# ── 8. Summary ──────────────────────────────────────────────────────────
echo ""
echo "============================================================"
echo "📁 $EFFEKSEER_DIR"
ls -la "$EFFEKSEER_DIR"
echo ""
echo "📁 Resources (top level):"
ls -la "$EFFEKSEER_DIR/Resources" | head -15
echo ""
echo "📁 Resources/Texture (first 10):"
ls "$EFFEKSEER_DIR/Resources/Texture" 2>/dev/null | head -10
echo "============================================================"
echo "✅ Done. Restart the server:"
echo "   cd $EFFEKSEER_DIR && python3 -m http.server 8080"
echo ""
echo "Then open http://localhost:8080 and watch the log —"
echo "you should see 200s for sample.efk + its Texture/*.png files."
