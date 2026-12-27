# Second SSD (Crucial P310 1 TB, M.2_2 slot behind the B550 chipset, PCIe 3.0 x4)
# dedicated to the local AI project. The /ia-locale subvolume is mounted in place
# of ~/Projects/ia-locale so that no path changes anywhere (compose, ia command, timers).
#
# Only this file may be handed to the disko CLI to format the disk:
#   nix run --inputs-from /etc/nixos disko -- --mode format hosts/zirconium/disko-ia.nix
# (never the main tools/disko.nix, which would wipe the system disk).
{
  disko.devices.disk.ia = {
    type = "disk";
    device = "/dev/disk/by-id/nvme-CT1000P310SSD8_24364ADF7A8A";
    content = {
      type = "gpt";
      partitions.ia = {
        size = "100%";
        content = {
          type = "btrfs";
          extraArgs = [ "-f" "-L" "ia" ];
          subvolumes = {
            "/ia-locale" = {
              mountpoint = "/home/enkre/Projects/ia-locale";
              mountOptions = [
                "compress=zstd:1"
                "noatime"
                "space_cache=v2"
                "discard=async"
                # boot even if the disk is missing or dead
                "nofail"
                "x-systemd.device-timeout=10s"
              ];
            };
          };
        };
      };
    };
  };
}
