{ config, lib, pkgs, ... }:
let cfg = config.LucasNT.update;
in {
  imports = [ ];
  options.LucasNT.update = {
    enable = lib.mkEnableOption "enable cron to update system";
    OnCalendar = lib.mkOption {
      type = lib.types.str;
      default = "Mon,Wed,Fri,Sun *-*-* 10:00:00";
      description = "Set time to update system";
    };
    resetPcOnSuccessUpdate =
      lib.mkEnableOption "enable reset after success rebuild";
    flakePath = lib.mkOption {
      type = lib.types.str;
      description = "path or url to be used as source that will be used in `nixos-rebuild --flake`";
    };
  };
  config = lib.mkIf cfg.enable {
    systemd.timers."update-system" = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = cfg.OnCalendar;
        Persistent = true;
      };
    };

    systemd.services."update-system" = {
      script = ''
        set -eu
        PATH=$PATH:${pkgs.git}/bin:${pkgs.openssh}/bin
        GENERATIONS_COUNT=$(${pkgs.nixos-rebuild}/bin/nixos-rebuild list-generations | wc -l)
        ${pkgs.coreutils}/bin/sleep 60
        ${pkgs.coreutils}/bin/echo "Nix Rebuild Started"
        ${pkgs.nixos-rebuild}/bin/nixos-rebuild --flake ${cfg.flakePath} --verbose boot
        if [ $? -eq 0 ]; then
            ${pkgs.coreutils}/bin/echo "Nix Rebuild Succed"
            GENERATION_COUNT2=$(${pkgs.nixos-rebuild}/bin/nixos-rebuild list-generations | wc -l)
            if [ "${toString cfg.resetPcOnSuccessUpdate}" ] && [ $GENERATION_COUNT2 -gt $GENERATIONS_COUNT ]  ; then
              reboot
            fi
        else
            ${pkgs.coreutils}/bin/echo "Nix Rebuild Failed"
        fi
      '';
      serviceConfig = {
        Type = "oneshot";
        User = "root";
      };
    };
  };
}
