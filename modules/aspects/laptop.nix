_: {
  # Laptop-only power management. The desktop environment already runs power-profiles-daemon and UPower (Plasma
  # enables both) and PowerDevil switches profiles on AC/battery, so what is left is the part no desktop does
  # declaratively: a battery charge limit, because a ThinkPad kept at 100 % wears its cell far faster than one that
  # sits at 80 %.
  blazar.laptop = {
    description = "Laptop power management: battery charge limit and a battery-charge command for a full charge before a trip.";
    nixos =
      { pkgs, ... }:
      let
        # ThinkPad firmware (thinkpad_acpi) exposes charge_control_{start,end}_threshold per battery. Charging
        # resumes below `start` and stops at `stop`. `start` has to stay below `stop`.
        start = 75;
        stop = 80;

        # A trip override lives in /run, so it ends with the next boot.
        fullFlag = "/run/battery-charge-full";

        batteries = "/sys/class/power_supply/BAT*";

        # Writes thresholds in the order the firmware accepts: raising the limit means raising `stop` first, lowering
        # it means lowering `start` first.
        batteryCharge = pkgs.writeShellApplication {
          name = "battery-charge";
          runtimeInputs = with pkgs; [
            coreutils
          ];
          text = ''
            shopt -s nullglob
            bats=(${batteries})

            write() { echo "$2" | sudo tee "$1" >/dev/null; }

            set_thresholds() {
              local lo=$1 hi=$2 bat
              for bat in "''${bats[@]}"; do
                [ -e "$bat/charge_control_end_threshold" ] || continue
                if [ "$hi" -ge "$(cat "$bat/charge_control_end_threshold")" ]; then
                  write "$bat/charge_control_end_threshold" "$hi"
                  write "$bat/charge_control_start_threshold" "$lo"
                else
                  write "$bat/charge_control_start_threshold" "$lo"
                  write "$bat/charge_control_end_threshold" "$hi"
                fi
              done
            }

            status() {
              local bat
              for bat in "''${bats[@]}"; do
                [ -e "$bat/charge_control_end_threshold" ] || continue
                printf '%s: %s%% (%s), charging between %s%% and %s%%\n' "$(basename "$bat")" \
                  "$(cat "$bat/capacity")" "$(cat "$bat/status")" \
                  "$(cat "$bat/charge_control_start_threshold")" "$(cat "$bat/charge_control_end_threshold")"
              done
              if [ -e ${fullFlag} ]; then echo "full-charge mode: on until the next boot"; fi
            }

            case "''${1:-status}" in
              limit)
                sudo rm -f ${fullFlag}
                set_thresholds ${toString start} ${toString stop}
                status
                ;;
              full)
                sudo touch ${fullFlag}
                set_thresholds 96 100
                status
                ;;
              status) status ;;
              *)
                echo "usage: battery-charge [status|limit|full]" >&2
                echo "  limit  charge between ${toString start}% and ${toString stop}% (the default)" >&2
                echo "  full   charge to 100% until the next boot" >&2
                exit 1
                ;;
            esac
          '';
        };
      in
      {
        environment.systemPackages = [ batteryCharge ];

        # Applies the limit at boot and after every resume (some firmware forgets it), unless `battery-charge full`
        # asked for a full charge.
        systemd.services.battery-charge-limit = {
          description = "Limit battery charging to ${toString start}-${toString stop} %";
          wantedBy = [
            "multi-user.target"
            "post-resume.target"
          ];
          after = [ "post-resume.target" ];
          unitConfig = {
            ConditionPathExistsGlob = "${batteries}/charge_control_end_threshold";
            ConditionPathExists = "!${fullFlag}";
          };
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          script = ''
            for bat in ${batteries}; do
              [ -e "$bat/charge_control_end_threshold" ] || continue
              # Lower `start` first when the current limit is above the new one, otherwise raise `stop` first.
              if [ ${toString stop} -ge "$(cat "$bat/charge_control_end_threshold")" ]; then
                echo ${toString stop} > "$bat/charge_control_end_threshold"
                echo ${toString start} > "$bat/charge_control_start_threshold"
              else
                echo ${toString start} > "$bat/charge_control_start_threshold"
                echo ${toString stop} > "$bat/charge_control_end_threshold"
              fi
            done
          '';
        };
      };
  };
}
