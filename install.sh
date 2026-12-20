#!/usr/bin/env bash
# libinput-tuned installer: https://github.com/cgiangreco/libinput-tuned
#
#   ./install.sh               install (Arch: latest release packages, Fedora: rebuild)
#   ./install.sh --build       Arch: build from source instead of using release packages
#   ./install.sh --build-only  build the packages but don't install them (used by CI)
#   ./install.sh --uninstall   go back to your distribution's stock libinput
#   add --yes (-y) to any of these to accept all package manager prompts
#
# Supported: Arch Linux and derivatives (CachyOS, EndeavourOS, Manjaro, ...) and Fedora.
# Run as your normal user; it asks for sudo when it needs it. Log out and back in afterwards.
set -euo pipefail

REPO=cgiangreco/libinput-tuned
RAW="https://raw.githubusercontent.com/$REPO/main"
MODE=install BUILD_FROM_SOURCE=0 YES=0

for arg in "$@"; do
    case "$arg" in
        --build) BUILD_FROM_SOURCE=1 ;;
        --build-only) MODE=build-only BUILD_FROM_SOURCE=1 ;;
        --uninstall) MODE=uninstall ;;
        -y|--yes) YES=1 ;;
        -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
        *) echo "unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

# by default pacman/makepkg and dnf ask before installing anything; --yes accepts all
pm_yes() { [ "$YES" = 1 ] && echo "$1"; return 0; }

say()  { printf '\033[1;34m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
die()  { printf '\033[1;31merror: %s\033[0m\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

[ "$(id -u)" != 0 ] || die "run this as your normal user, not as root (it uses sudo where needed)"
[ -r /etc/os-release ] || die "can't detect the distribution (/etc/os-release missing)"
. /etc/os-release
FAMILY=""
case " ${ID:-} ${ID_LIKE:-} " in
    *" arch "*) FAMILY=arch ;;
    *" fedora "*) FAMILY=fedora ;;
esac
[ -n "$FAMILY" ] || die "unsupported distribution '${PRETTY_NAME:-$ID}'. See the README for applying the patches manually."
say "libinput-tuned on ${PRETTY_NAME:-$ID}"

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# Directory with the PKGBUILD and patches: this checkout, or a fresh download.
source_dir() {
    local here
    here=$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)
    if [ -n "$here" ] && [ -f "$here/PKGBUILD" ] && ls "$here"/0*.patch >/dev/null 2>&1; then
        echo "$here"
        return
    fi
    have git || die "git is needed (sudo pacman -S git / sudo dnf install git)"
    git clone -q --depth 1 "https://github.com/$REPO.git" "$WORK/src"
    echo "$WORK/src"
}

# ------------------------------------------------------------------ Arch
arch_uninstall() {
    say "Switching back to the stock libinput"
    sudo pacman -S --needed $(pm_yes --noconfirm) libinput libinput-tools
}

arch_build() {
    local dir; dir=$(source_dir)
    say "Building from source in $dir"
    # the release tags are signed; import the signing keys shipped with the PKGBUILD (no keyserver needed)
    if [ -d "$dir/keys/pgp" ]; then gpg --batch --quiet --import "$dir"/keys/pgp/*.asc; fi
    (cd "$dir" && makepkg -sf $(pm_yes --noconfirm))
    PKGS=$(cd "$dir" && makepkg --packagelist | grep -v -- "-debug-")   # skip debug symbols package
}

arch_release_packages() {
    say "Downloading the latest release packages"
    have curl || die "curl is needed"
    local urls
    urls=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" |
        python3 -I -c 'import json,sys
for a in json.load(sys.stdin).get("assets", []):
    if a["name"].endswith(".pkg.tar.zst") and "-debug-" not in a["name"]: print(a["browser_download_url"])') || true
    [ -n "$urls" ] || die "no release packages found; run with --build to build from source"
    PKGS=""
    while read -r url; do
        info "${url##*/}"
        curl -fsSL -o "$WORK/${url##*/}" "$url"
        PKGS+="$WORK/${url##*/}"$'\n'
    done <<< "$urls"
}

arch_install() {
    if [ "$BUILD_FROM_SOURCE" = 1 ]; then arch_build; else arch_release_packages; fi
    [ "$MODE" = build-only ] && { info "built:"; echo "$PKGS"; return; }
    say "Installing (replaces libinput / libinput-tools)"
    mapfile -t files <<< "$(echo "$PKGS" | sed '/^$/d')"
    sudo pacman -U $(pm_yes --noconfirm) "${files[@]}"
}

# ------------------------------------------------------------------ Fedora
fedora_uninstall() {
    say "Switching back to Fedora's libinput"
    sudo dnf versionlock delete libinput >/dev/null 2>&1 || true
    sudo dnf distro-sync $(pm_yes -y) libinput
}

fedora_install() {
    local top="$WORK/rpmbuild" dir spec
    dir=$(source_dir)
    say "Installing build tools"
    # "download" and "builddep" come from dnf5-plugins (dnf5) or dnf-plugins-core (dnf4)
    local plugins=dnf-plugins-core
    dnf --version 2>/dev/null | grep -q '^dnf5' && plugins=dnf5-plugins
    sudo dnf install $(pm_yes -y) rpm-build rpmdevtools git python3 "$plugins"

    say "Downloading Fedora's libinput source package"
    # dnf5 calls it --srpm, dnf4 --source
    (cd "$WORK" && { dnf download --srpm libinput >/dev/null 2>&1 || dnf download --source libinput >/dev/null; })
    ls "$WORK"/libinput-*.src.rpm >/dev/null 2>&1 || die "couldn't download the libinput source package"
    rpm -i --define "_topdir $top" "$WORK"/libinput-*.src.rpm 2>/dev/null
    spec="$top/SPECS/libinput.spec"
    info "$(rpmspec -q --srpm --qf '%{name} %{version}-%{release}\n' "$spec" 2>/dev/null)"

    cp "$dir"/0*.patch "$top/SOURCES/"
    # Add the patches after the last Source/Patch line and mark the release as tuned,
    # so it counts as newer than the same Fedora version.
    python3 -I - "$spec" "$dir" <<'EOF'
import os, re, sys
spec, srcdir = sys.argv[1:3]
patches = sorted(p for p in os.listdir(srcdir) if re.match(r"0\d+-.*\.patch$", p))
lines = open(spec).read().split("\n")
last = max(i for i, l in enumerate(lines) if re.match(r"(Source|Patch)\d*\s*:", l))
lines[last + 1:last + 1] = [f"Patch{9001 + n}: {p}" for n, p in enumerate(patches)]
text = "\n".join(lines)
text = re.sub(r"^(Release:\s*)(.*)$", lambda m: m.group(1) + m.group(2) + ".tuned", text, count=1, flags=re.M)
if not re.search(r"^%autosetup", text, re.M):
    sys.exit("this libinput.spec doesn't use %autosetup; add the patches by hand (see README)")
open(spec, "w").write(text)
EOF

    say "Installing build dependencies"
    sudo dnf builddep $(pm_yes -y) "$spec"
    say "Building (a few minutes)"
    rpmbuild --define "_topdir $top" -bb --nocheck "$spec" > "$WORK/build.log" 2>&1 ||
        { tail -30 "$WORK/build.log"; die "build failed (patches may not apply to this libinput version)"; }
    mapfile -t rpms < <(ls "$top"/RPMS/*/libinput-[0-9]*.rpm)
    [ "$MODE" = build-only ] && { info "built:"; printf '    %s\n' "${rpms[@]}"; return; }

    say "Installing"
    sudo dnf install $(pm_yes -y) "${rpms[@]}"
    info "Fedora updates to libinput will replace this version. To keep it, run:"
    info "  sudo dnf versionlock add libinput"
    info "and re-run this script when you want to update."
}

case "$FAMILY:$MODE" in
    arch:uninstall) arch_uninstall ;;
    arch:*) arch_install ;;
    fedora:uninstall) fedora_uninstall ;;
    fedora:*) fedora_install ;;
esac

[ "$MODE" = build-only ] && exit 0
say "Done. Log out and back in so your desktop loads the new libinput."
