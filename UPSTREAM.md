# Upstream proposals

Both changes were proposed to libinput as opt-in settings (defaults unchanged), one issue per
feature, using libinput's feature request template:

| Patch | Issue |
|---|---|
| `0001-two-finger-tap-complete-click.patch` | [libinput #1380](https://gitlab.freedesktop.org/libinput/libinput/-/work_items/1380): Option to disable tap-and-drag for multi-finger taps (two-finger tap + move can activate context menu entries) |
| `0002-clickfinger-corner-right-click.patch` | [libinput #1381](https://gitlab.freedesktop.org/libinput/libinput/-/work_items/1381): Clickfinger: also allow right click in the bottom-right corner (like Windows precision touchpads) |

**Outcome (November 2026):** both issues were closed.

- #1380 in favour of [!1510](https://gitlab.freedesktop.org/libinput/libinput/-/merge_requests/1510),
  an existing merge request that adds a setting to disable multi-finger tap-and-drag.
- #1381 as a duplicate of [#1023](https://gitlab.freedesktop.org/libinput/libinput/-/work_items/1023)
  (wontfix): libinput keeps one click method at a time.

The patches were only meant to show the behaviour; a merge request would have needed a config
option, left-handed and middle-button handling, tests and documentation.

The text as posted is below.

---

## #1380: Option to disable tap-and-drag for multi-finger taps

### Summary

An option to limit tap-and-drag to one-finger taps, so that two- and three-finger taps are always
a complete click. Today, a two-finger tap followed by moving the pointer can accidentally activate
an entry in the context menu that the tap just opened, at normal speed. The only workaround is
disabling tap-and-drag completely, which also removes one-finger tap-and-drag.

I have a working implementation (as a hard-coded patch, see below) and would do the work for a
merge request (config option, tests, docs) if the direction is acceptable.

### Feature details

What happens today, with tap-to-click and tap-and-drag enabled (common desktop defaults):

1. Two-finger tap: libinput sends the right button press and keeps it held for the drag timeout
   (160 ms + 2 × 20 ms), so the tap can become a two-finger tap-and-drag (`TAP_STATE_2FGTAP_TAPPED`).
2. The context menu opens on that press.
3. The user puts a finger down within the timeout to move to an entry: this starts a drag with the
   right button still held.
4. Lifting the finger over an entry releases the button there. Qt and GTK menus activate the entry
   under a button release, e.g. "Paste" in a file manager.

Proposed option, e.g. `libinput_device_config_tap_set_drag_fingers()` or a new value like
`LIBINPUT_CONFIG_DRAG_ENABLED_SINGLE_FINGER` for `libinput_device_config_tap_set_drag_enabled()`:

- one-finger tap-and-drag works as today
- two- and three-finger taps send press and release at once, i.e. the existing
  `drag_enabled == false` path, only for the multi-finger tapped states
- default unchanged

Desktops could then offer separate settings, which users have asked for
(KDE: https://bugs.kde.org/show_bug.cgi?id=472215). Related report of the misclick:
https://bugs.launchpad.net/ubuntu/+source/libinput/+bug/1990287

Implementation (3 hunks in `evdev-mt-touchpad-tap.c`, against 1.32.0, used daily):
https://github.com/cgiangreco/libinput-tuned/blob/main/0001-two-finger-tap-complete-click.patch

### Affected Hardware

Touchpads with tapping enabled (clickpads and touchpads with physical buttons). Tested on an ASUS
ROG Zephyrus G14 (GA403UV, ASUP1208:00 093A:3011 touchpad), KDE Plasma 6, Wayland.

### Implementation in Other Systems

Windows precision touchpads: a two-finger tap is always a complete right click; there is no
two-finger tap-and-drag, so the misclick above can't happen. One-finger tap-and-drag
("tap twice and drag") exists. macOS: two-finger tap is a secondary click; dragging is a separate
setting (three-finger drag or "drag lock" style dragging), not a continuation of a two-finger tap.


---

## #1381: Clickfinger: also allow right click in the bottom-right corner

### Summary

An option (or click method) that combines clickfinger with a right-click area: two fingers
anywhere give a right click (as with clickfinger today) **and** a one-finger press in the
bottom-right corner gives a right click too. Today users have to choose between the two click
methods, while many are used to both at once.

I have a working implementation (as a hard-coded patch, see below) and would do the work for a
merge request (config option, tests, docs) if the direction is acceptable.

### Feature details

1. New click method, e.g. `LIBINPUT_CONFIG_CLICK_METHOD_CLICKFINGER_AREAS`, or an option for the
   clickfinger method.
2. When it's active and the clickpad is pressed:
   - a single touch inside the bottom-right software-button area (same geometry as
     `tp_init_softbuttons()`: bottom 10 mm or 15 %, right half) → right button
   - otherwise the clickfinger rules apply (1 finger = left, 2 = right, 3 = middle, or the
     configured clickfinger map)
3. Default unchanged.

Detail found while implementing: a touch in the bottom strip is usually classified as a possible
thumb and excluded from the finger count, so the corner check has to count physical touches
rather than fingers.

Requests on the desktop side, which can't offer it without libinput:
https://bugs.kde.org/show_bug.cgi?id=460102, https://bugs.kde.org/show_bug.cgi?id=468231

Implementation (`evdev-mt-touchpad-buttons.c`, against 1.32.0, used daily):
https://github.com/cgiangreco/libinput-tuned/blob/main/0002-clickfinger-corner-right-click.patch

### Affected Hardware

Clickpads (touchpads without separate physical buttons). Tested on an ASUS ROG Zephyrus G14
(GA403UV, ASUP1208:00 093A:3011 touchpad), KDE Plasma 6, Wayland.

### Implementation in Other Systems

Windows precision touchpads: both work at the same time by default; two-finger press anywhere and
a press in the bottom-right corner are both right clicks (the corner can be turned off in the
settings). macOS: secondary click is configurable as two-finger click or bottom-right/left corner,
one at a time.

