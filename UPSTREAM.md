# Proposal for libinput upstream

Draft for an issue on <https://gitlab.freedesktop.org/libinput/libinput/-/issues>.
libinput prefers discussing behaviour changes in an issue before a merge request, so this asks
whether these would be acceptable as **opt-in configuration options** (defaults unchanged).

---

**Title:** Touchpad: options for "no tap-and-drag after multi-finger taps" and "clickfinger + bottom-right corner"

### Summary

Two touchpad behaviours regularly surprise users coming from Windows and lead to accidental
actions. I'd like to propose two opt-in options to address them, and I have a working
implementation (patches below) that I'd be happy to turn into a merge request with config API,
tests and documentation if the direction is acceptable.

### 1. Two-finger tap followed by moving activates context-menu entries

Steps:
1. Tap-to-click and tap-and-drag enabled (both are common defaults in desktops).
2. Two-finger tap to open a context menu (the menu opens on the right-button press).
3. Within the drag timeout (160 ms + 2 × 20 ms), put one finger down to move to an entry.
4. Lift the finger over an entry: the entry is activated.

What happens: after a two-finger tap the right button stays pressed for the drag timeout so the tap
can become a two-finger tap-and-drag (`TAP_STATE_2FGTAP_TAPPED`). The second touch starts a drag with
the right button held, and lifting releases it over the entry. Qt and GTK menus activate the entry
under a button release.

This is reproducible at normal speed and is a common complaint, e.g.
[Launchpad #1990287](https://bugs.launchpad.net/ubuntu/+source/libinput/+bug/1990287). The only
current workaround is disabling tap-and-drag completely, which also removes one-finger tap-and-drag;
users have asked desktops for separate settings
([KDE #472215](https://bugs.kde.org/show_bug.cgi?id=472215)), which desktops can't offer without
libinput support.

**Proposal:** an option to restrict tap-and-drag to one-finger taps, e.g.
`libinput_device_config_tap_set_drag_fingers(device, 1)` or an enum like
`LIBINPUT_CONFIG_DRAG_ENABLED_SINGLE_FINGER`. With it, two- and three-finger taps send press and
release at once (exactly the current `drag_enabled == false` path for those states).

### 2. Right click with both two fingers and the bottom-right corner

Clickfinger and button areas are mutually exclusive click methods. Many users expect both: two
fingers anywhere **and** the bottom-right corner give a right click (the Windows precision touchpad
behaviour). Requests: [KDE #460102](https://bugs.kde.org/show_bug.cgi?id=460102),
[KDE #468231](https://bugs.kde.org/show_bug.cgi?id=468231).

**Proposal:** an additional click method, e.g. `LIBINPUT_CONFIG_CLICK_METHOD_CLICKFINGER_AREAS`,
or a clickfinger option: in clickfinger mode, a click with a single touch in the bottom-right
software-button area is a right click; everything else follows clickfinger rules.

Implementation detail found while testing: a touch in the bottom strip is usually classified as a
possible thumb and excluded from the finger count, so the check has to count physical touches
rather than fingers.

### Implementation

Working patches against 1.32.0 (hard-coded behaviour, no config option yet), used daily on an ASUS
ROG Zephyrus G14 (ASUP1208 touchpad) with KDE Plasma 6 on Wayland:
https://github.com/cgiangreco/libinput-tuned

- `0001-two-finger-tap-complete-click.patch`: 2fg/3fg taps always complete (3 hunks in
  `evdev-mt-touchpad-tap.c`).
- `0002-clickfinger-corner-right-click.patch`: corner right click in clickfinger mode
  (`evdev-mt-touchpad-buttons.c`).

If either is acceptable as an option, I'd add the config API, `libinput` tool support, tests and
documentation in a merge request.
