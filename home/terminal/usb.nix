# iso2usb and format-drive: write or wipe a USB stick. Both ask before erasing.
{ pkgs, ... }:

let
  # Shared by iso2usb and format-drive: only USB disks, chosen by typing the name.
  pickUsb = ''
    mapfile -t disks < <(lsblk -dnpo PATH,TRAN,SIZE,MODEL | awk '$2 == "usb"')
    [ "''${#disks[@]}" -gt 0 ] || { echo "No USB drive plugged in."; exit 1; }
    printf '%s\n' "''${disks[@]}"
    read -rp "Type the drive to ERASE (e.g. /dev/sdX): " dev
    printf '%s\n' "''${disks[@]}" | awk '{print $1}' | grep -qx -- "$dev" \
      || { echo "$dev is not a USB drive in the list."; exit 1; }
    read -rp "Everything on $dev will be lost. Type yes: " ok
    [ "$ok" = yes ] || exit 1
  '';

  iso2usb = pkgs.writeShellApplication {
    name = "iso2usb";
    runtimeInputs = [
      pkgs.util-linux
      pkgs.gawk
      pkgs.gnugrep
      pkgs.coreutils
    ];
    text = ''
      [ -f "''${1:-}" ] || { echo "usage: iso2usb file.iso"; exit 1; }
      ${pickUsb}
      sudo dd if="$1" of="$dev" bs=4M status=progress conv=fsync oflag=direct
      echo "Done. You can unplug $dev."
    '';
  };

  format-drive = pkgs.writeShellApplication {
    name = "format-drive";
    runtimeInputs = [
      pkgs.util-linux
      pkgs.gawk
      pkgs.gnugrep
      pkgs.coreutils
      pkgs.parted
      pkgs.exfatprogs
    ];
    text = ''
      ${pickUsb}
      label=''${1:-USB}
      sudo wipefs -a "$dev"
      sudo parted -s "$dev" mklabel gpt mkpart "$label" 1MiB 100%
      sudo udevadm settle
      part=$(lsblk -lnpo PATH "$dev" | sed -n 2p)
      sudo mkfs.exfat -L "$label" "$part"
      echo "Wiped and formatted $dev as exFAT ($label); works on Linux, Mac and Windows."
    '';
  };
in
{
  home.packages = [
    iso2usb
    format-drive
  ];
}
