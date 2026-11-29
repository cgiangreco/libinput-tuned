# libinput-tuned

A patched [libinput](https://gitlab.freedesktop.org/libinput/libinput) that removes two touchpad
annoyances people notice when they switch from Windows to Linux. The goal is a touchpad that feels
like the one you're used to: no accidental clicks in context menus, and right click where you
expect it.

Both changes are small, touch only the touchpad code, and keep every timing value and default of
upstream libinput.

## What it changes

### 1. Two-finger tap no longer clicks context-menu entries by itself

**The problem:** two-finger tap to open a context menu, move to an entry at normal speed, and the
entry gets activated even though you never clicked it. Typical victim: *Paste* in the file manager.

**Why it happens:** after a two-finger tap, libinput sends *right button pressed* and keeps it held
for a short time (about 200 ms), so the tap can turn into a two-finger tap-and-drag. The context menu
opens on that press. If your finger touches the touchpad again within that time to move the pointer,
you are dragging **with the right button still held**, and lifting the finger over a menu entry
releases the button there. Menus treat that release as a click.

**The fix:** two- and three-finger taps are always a complete click (press and release at once), as
on Windows, which has no two-finger tap-and-drag. **One-finger tap-and-drag still works** (moving
windows, selecting text).

### 2. Bottom-right corner is a right click, even with "two-finger click" enabled

**The problem:** libinput makes you choose between two ways to right-click with a physical press:
*two fingers anywhere* ("clickfinger") or *the bottom-right corner* ("button areas"). Windows does
both. With clickfinger selected, pressing the bottom-right corner gives a left click.

**The fix:** with clickfinger selected, a press with one finger in the bottom-right corner is a right
click. The corner is the same area libinput uses for its button-area mode (the bottom 10 mm of the
touchpad, or 15 % on small ones, right half). Two fingers anywhere is still a right click, everything
else a left click.

## Which desktops does it work with?

Every desktop that uses libinput, so practically all current ones: **KDE Plasma**, **GNOME**
(Fedora, Ubuntu, ...), Cinnamon, Xfce on Wayland, Sway, Hyprland and others, on Wayland and on X11
(through `xf86-input-libinput`). Nothing is KDE-specific.

It needs these touchpad settings (names vary slightly per desktop):

| Setting | KDE Plasma (System Settings → Touchpad) | GNOME (Settings → Mouse & Touchpad) |
|---|---|---|
| Tap to click: **on** (for fix 1) | *Tapping: Tap-to-click* | *Tap to Click* |
| Right click with two fingers (for fix 2) | *Right-click: Press anywhere with two fingers* | *Secondary Click: Two Finger Push* |

## Install

The patches are written against **libinput 1.32.0**. They only touch
`src/evdev-mt-touchpad-tap.c` and `src/evdev-mt-touchpad-buttons.c` and should apply to nearby
versions, but may need small adjustments on much older or newer ones.

### Arch Linux, CachyOS, EndeavourOS, Manjaro

Build the package from this repo (it replaces `libinput` / `libinput-tools`):

```sh
git clone https://github.com/cgiangreco/libinput-tuned.git
cd libinput-tuned
makepkg -si
```

Then log out and back in (the compositor loads libinput at login).

To go back to the stock driver: `sudo pacman -S libinput libinput-tools`.

`makepkg` verifies the signed upstream source with the libinput maintainer's key. If it complains
about an unknown key, import it once: `gpg --recv-keys 3C2C43D9447D5938EF4551EBE23B7E70B467F0BF`.

### Fedora (not tested yet)

Rebuild Fedora's own libinput package with the two patches:

```sh
sudo dnf install rpm-build rpmdevtools dnf-plugins-core
dnf download --source libinput
rpm -i libinput-*.src.rpm
cp 0001-two-finger-tap-complete-click.patch 0002-clickfinger-corner-right-click.patch ~/rpmbuild/SOURCES/
```

In `~/rpmbuild/SPECS/libinput.spec`, add these lines below the existing `Source`/`Patch` lines:

```
Patch9001: 0001-two-finger-tap-complete-click.patch
Patch9002: 0002-clickfinger-corner-right-click.patch
```

Then build and install:

```sh
sudo dnf builddep ~/rpmbuild/SPECS/libinput.spec
rpmbuild -bb --nocheck ~/rpmbuild/SPECS/libinput.spec
sudo dnf install ~/rpmbuild/RPMS/x86_64/libinput-[0-9]*.rpm
```

Log out and back in. A Fedora update of `libinput` replaces the patched version; rebuild after
updates, or hold it with `sudo dnf versionlock add libinput` (built into dnf5; on older Fedora
install `python3-dnf-plugin-versionlock` first).
To undo: `sudo dnf distro-sync libinput`.

### Other distributions

Apply the patches to your distribution's libinput source package the same way and rebuild it.
Installing a self-built libinput over the distribution's files with `meson install` also works but
is overwritten by the next update and is easy to get wrong, so the package route is recommended.

## Why `--nocheck` / no test run?

libinput's own test suite checks two-finger tap-and-drag, which the first patch removes on purpose,
so those tests fail. The Arch package skips the test run for that reason; on Fedora, build with
`--nocheck`.

## Upstream

These behaviours are reported in several places, for example
[Launchpad #1990287](https://bugs.launchpad.net/ubuntu/+source/libinput/+bug/1990287) (extra click
after two-finger tap + drag over a context menu),
[KDE #472215](https://bugs.kde.org/show_bug.cgi?id=472215) (separate settings for one- and two-finger
tap-and-drag),
[KDE #460102](https://bugs.kde.org/show_bug.cgi?id=460102) and
[KDE #468231](https://bugs.kde.org/show_bug.cgi?id=468231) (right click with both two fingers and the
corner). Desktops can only offer settings that libinput provides, so the proper fix is in libinput
itself. [`UPSTREAM.md`](UPSTREAM.md) contains a proposal to add both behaviours to libinput as
opt-in settings.

## License

The patches are under libinput's [MIT license](https://gitlab.freedesktop.org/libinput/libinput/-/blob/main/COPYING).
The `PKGBUILD` is based on the [Arch Linux libinput package](https://gitlab.archlinux.org/archlinux/packaging/packages/libinput)
(0BSD).
