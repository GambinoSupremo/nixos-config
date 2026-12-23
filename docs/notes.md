# Notes

## Sessions

Umbriel is the daily session. Hyprland is the configured login default.
The greeter remembers the last selection. Mango and Niri are parked.
See [desktop settings](desktop.md) for ownership and troubleshooting.
Noctalia runs as a user service. The greeter uses greetd.

## Known constraints (load-bearing — do not rediscover these)

- **Monitor identity vs port names**: the DP-N index flips between boots
  (still happens on the RX 9070 XT). Niri and
  hypr/monitor.lua match by identity/EDID desc (never switch to port names).
- **VRR is off on the Alienware** (Hyprland `vrr = 0`). Its G-SYNC module and
  the RX 9070 XT don't get along: fullscreen VRR stuttered and flickered every
  game and logged amdgpu DMCUB errors. Monitor `vrr` changes only apply after
  Hyprland restarts (log out/in). Cap games at 175, the panel's refresh.
- **Colour / HDR**: Umbriel keeps the AW3423DW in HDR all the time, so nothing
  blanks when a game starts. `sdr_white` sets how bright normal content is.
  HDR games use `hdr-game %command%`. Hyprland, the Philips and streams stay SDR.
- **keyd edit keys**: Super+Z/X/C/V become Ctrl+Z / Shift+Delete /
  Ctrl+Insert / Shift+Insert (undo, cut, copy, paste) at the kernel level for
  ALL sessions (base/services.nix). keyd keeps any other held modifier, so
  Super+Shift+Z arrives as Ctrl+Shift+Z (redo) and no compositor bind on Super
  plus Z, X, C or V can ever fire. Ghostty maps Shift+Insert to clipboard paste
  and Shift+Delete to copy (dotfiles ghostty/config).
- **kvantum / qt.style**: HM `qt.style` and a system-wide kvantum stay off.
  When Plasma was installed, they made KDE's QML import "kvantum" and
  black-screened plasmashell. Plasma is gone now, but `qt.style` would still
  force `QT_STYLE_OVERRIDE` on every session. All compositors set
  `QT_QPA_PLATFORMTHEME=qt6ct`, so Qt 6 apps get the Noctalia palette from
  qt6ct.conf (home/theming/gtk-cursor.nix).
- **Electron apps**: `NIXOS_OZONE_WL=1` (amd.nix) puts them on Wayland.
  Signal must launch with `--password-store=gnome-libsecret` everywhere or
  the keyring backend flips between sessions and loses the encryption key.
- **Mullvad**: the GUI doesn't autostart (~700 MB for a tray icon); the daemon
  auto-connects on its own. If it's ever brought back, any wait on the daemon
  must be bounded: an unbounded loop hung activation during rebuilds.
  `mullvad-exclude` is setuid and dies in Steam's nosuid sandbox;
  games that need to bypass the VPN use the `novpn` wrapper (daemon RPC,
  gaming.nix): `novpn gamemoderun %command%`.
- Mango startup still uses an exact-text patch when enabled. Hyprland
  calls the installed `hypr-session-bootstrap` command directly.

## Not in nixpkgs (checked during migration)

keeper-password-manager, lunatask, moondeckbuddy, opencode-bin, fluxer.
Since then cider came and went (`cider-2`, removed 2026-11-16; Millennium was added via its own flake
input, dropped 2026-10-24, back 2026-12-02 as nixpkgs `steamWithMillennium`). Flatpak was switched off 2026-11-16 (nothing used it). The full
CachyOS→nixpkgs name-mapping tables from the migration live in git history
(README.md before 2026-07-14); the surviving decisions are inline comments
in nixos/base/packages.nix.
