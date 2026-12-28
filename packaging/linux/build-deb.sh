#!/bin/bash
# Build a Debian package from the output of:
#   python3 setup.py linux-package --prefix linux-package
# The linux-package tree must already contain bin/kitty, bin/kitten and
# lib/kitty/bin/slangc plus lib/kitty/lib/libslang-*.
set -euo pipefail
PKG_NAME=${PKG_NAME:-kitty-patched}
VERSION=${VERSION:-0.51.1+patched1}
ARCH=${ARCH:-$(dpkg --print-architecture)}
SRC=${1:-linux-package}
OUT_DIR=${2:-dist}
if [[ ! -x "$SRC/bin/kitty" ]]; then echo "missing $SRC/bin/kitty" >&2; exit 1; fi
if [[ ! -x "$SRC/lib/kitty/bin/slangc" ]]; then echo "missing bundled slangc" >&2; exit 1; fi
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/usr" "$STAGE/DEBIAN" "$STAGE/debian" "$OUT_DIR"
cp -a "$SRC"/. "$STAGE/usr/"
cat > "$STAGE/debian/control" <<'EOF'
Source: kitty-patched
Maintainer: linox <linox@localhost>
Section: x11
Priority: optional

Package: kitty-patched
Architecture: amd64
Description: Patched Kitty terminal emulator
EOF
args=()
while IFS= read -r f; do
  if file -b "$STAGE/$f" | grep -q '^ELF'; then args+=(-e "$f"); fi
done < <(cd "$STAGE" && find usr -type f | sort)
deps=$(cd "$STAGE" && dpkg-shlibdeps --ignore-missing-info -O -lusr/lib/kitty/lib "${args[@]}" 2>/dev/null | sed -n 's/^shlibs:Depends=//p')
if [[ -z "$deps" ]]; then echo 'failed to compute dependencies' >&2; exit 1; fi
extra='libfontconfig1, libgl1, libegl1, libwayland-cursor0, libwayland-egl1, libxrandr2, libxinerama1, libxi6, libcanberra0, libpixman-1-0, libxrender1, libxext6, libxfixes3, libxcb1, libxcb-render0, libxcb-shm0, libxcb-xkb1'
depends="$deps, $extra"
size=$(du -sk "$STAGE/usr" | cut -f1)
cat > "$STAGE/DEBIAN/control" <<EOF
Package: $PKG_NAME
Version: $VERSION
Section: x11
Priority: optional
Architecture: $ARCH
Installed-Size: $size
Depends: $depends
Conflicts: kitty
Replaces: kitty
Provides: kitty
Maintainer: linox <linox@localhost>
Homepage: https://github.com/linox1953/kitty
Description: Patched Kitty terminal emulator
 GPU based terminal emulator with custom input_delay and cursor trail patches.
 Includes bundled slangc for custom shaders.
EOF
cat > "$STAGE/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then update-desktop-database -q /usr/share/applications || true; fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then gtk-update-icon-cache -q /usr/share/icons/hicolor || true; fi
exit 0
EOF
cat > "$STAGE/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then update-desktop-database -q /usr/share/applications || true; fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then gtk-update-icon-cache -q /usr/share/icons/hicolor || true; fi
exit 0
EOF
chmod 755 "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/postrm"
out="$OUT_DIR/${PKG_NAME}_${VERSION}_${ARCH}.deb"
dpkg-deb --root-owner-group --build "$STAGE" "$out"
echo "$out"