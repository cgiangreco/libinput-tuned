# Maintainer: cgiangreco
# Based on the Arch Linux libinput package by Jan Alexander Steffens (heftig)
# and Andreas Radke.

pkgbase=libinput-tuned
pkgname=(
  libinput-tuned
  libinput-tools-tuned
)
_pkgname=libinput
pkgver=1.33.1
pkgrel=1
pkgdesc="libinput with touchpad tweaks that remove common annoyances for people coming from Windows"
url="https://wayland.freedesktop.org/libinput/doc/latest/"
arch=(x86_64)
license=(MIT)
depends=(
  glibc
  libevdev
  libgcc
  libwacom
  lua
  mtdev
  systemd-libs
)
makedepends=(
  cairo
  check
  git
  glib2
  gtk4
  libx11
  meson
  python
  python-libevdev
  python-pyudev
  python-yaml
  wayland
  wayland-protocols
)
source=(
  "git+https://gitlab.freedesktop.org/libinput/libinput.git?signed#tag=$pkgver"
  0001-two-finger-tap-complete-click.patch
  0002-clickfinger-corner-right-click.patch
)
b2sums=('726972626bed74834a47c614012d1b86fa2305b57a28a48d62334dd388dd683f3d23ac1fc7f482782ceb4c800d713c3ba5c987eb48568f1df174f817325e9627'
        '4b452512d4df031593e05b52499bc705404a90f8bc0c53269773bdcc8f395e43fad8a48b208ddb86c6467788f3cb3dac8ae3a2605ecf4f6686ec443422c865fb'
        '39b7283eadeba7b09ae15b0dae9e2d820848b2f8e0f4f1f301889996e79f9a671dee7c0dffd726d5f31562514d981d820da98d82ccd09644b8dcd39aeb48cecf')
validpgpkeys=(
  3C2C43D9447D5938EF4551EBE23B7E70B467F0BF # Peter Hutterer (Who-T) <office@who-t.net>
  0365461DD812EA3A40C43C62D7D87F1F4D766DC1 # Peter Hutterer <peter.hutterer@who-t.net>
)

prepare() {
  cd $_pkgname
  local p
  for p in "$srcdir"/*.patch; do
    echo "Applying ${p##*/}"
    git apply "$p"
  done
}

build() {
  local meson_options=(
    # upstream recommends not building docs
    -D documentation=false
  )

  arch-meson $_pkgname build "${meson_options[@]}"
  meson compile -C build
}

# No check(): upstream's test suite covers two-finger tap-and-drag, which
# 0001-two-finger-tap-complete-click.patch removes on purpose.

_pick() {
  local p="$1" f d; shift
  for f; do
    d="$srcdir/$p/${f#$pkgdir/}"
    mkdir -p "$(dirname "$d")"
    mv "$f" "$d"
    rmdir -p --ignore-fail-on-non-empty "$(dirname "$f")"
  done
}

package_libinput-tuned() {
  optdepends=('libinput-tools-tuned: debug utilities')
  provides=(libinput=$pkgver libinput.so)
  conflicts=(libinput)

  meson install -C build --destdir "$pkgdir"

  (
    cd "$pkgdir"

    _pick tools usr/bin
    _pick tools usr/lib/libinput
    _pick tools usr/share/man
    _pick tools usr/share/zsh
  )

  install -Dm644 $_pkgname/COPYING -t "$pkgdir/usr/share/licenses/$pkgname"
}

package_libinput-tools-tuned() {
  pkgdesc+=" (debug utilities)"
  depends=(
    cairo
    glib2
    glibc
    gtk4
    libevdev
    libgcc
    libinput-tuned
    libx11
    python
    python-libevdev
    python-pyudev
    python-yaml
    systemd-libs
    wayland
  )
  provides=(libinput-tools=$pkgver)
  conflicts=(libinput-tools)

  mv tools/* "$pkgdir"

  install -Dm644 $_pkgname/COPYING -t "$pkgdir/usr/share/licenses/$pkgname"
}

# vim:set sw=2 sts=-1 et:
