# libinput-tuned

A patched [libinput](https://gitlab.freedesktop.org/libinput/libinput) that removes two touchpad
differences people notice when they switch from Windows to Linux. The goal is to make the touchpad
feel like the one you're used to: no more accidental clicks in context menus, and right click in the
bottom-right corner works again.

Both changes are small, touch only the touchpad code, and keep all of libinput's timings and defaults.

## What it changes

**1. A two-finger tap is always a complete click.**
With stock libinput, opening a context menu with a two-finger tap and then moving to an entry at
normal speed can click that entry without you clicking, for example pasting accidentally. After a
two-finger tap, libinput keeps the right button held for about 200 ms so the tap can turn into a
drag; if your finger touches the pad again in that time, the button is released over the menu entry
and the menu takes it as a click. Two- and three-finger taps now send the full click at once, like on
Windows. One-finger tap-and-drag still works.

**2. The bottom-right corner is a right click, also with "two-finger click" enabled.**
libinput makes you choose between *two fingers anywhere* and *the bottom-right corner* for right
clicks; Windows does both. With two-finger click enabled, a one-finger press in the bottom-right
corner (bottom 10 mm, right half) is now a right click too.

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
