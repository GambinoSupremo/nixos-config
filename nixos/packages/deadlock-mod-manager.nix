{
  lib,
  deadlock-mod-manager,
  pnpm_11,
}:
# nixpkgs builds it with a pnpm marked insecure, so use the patched one.
# Skipped by itself once nixpkgs stops using that pnpm; delete this file then.
if (lib.functionArgs deadlock-mod-manager.override) ? pnpm_11_27_0 then
  deadlock-mod-manager.override { pnpm_11_27_0 = pnpm_11; }
else
  lib.warn "nixos/packages/deadlock-mod-manager.nix can go" deadlock-mod-manager
