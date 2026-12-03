{ pkgs, username, homeDir ? "/home/${username}", ... }:
let
  passwordsDir = "${homeDir}/Passwords";
in {
  environment.systemPackages = with pkgs; [
    keepassxc
  ];

  home-manager.users.${username} = {
    home.packages = with pkgs; [
      rclone
    ];

    systemd.user.services.rclone-passwords = {
      Unit = {
        Description = "Sync Passwords.kdbx with Google Drive";
        After = [ "network-online.target" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = toString (pkgs.writeShellScript "rclone-passwords-sync" ''
          set -euo pipefail

          local_db="${passwordsDir}/Passwords.kdbx"
          snapshot="${passwordsDir}/Passwords.gdrive.kdbx"
          temp="${passwordsDir}/Passwords.gdrive.temp.kdbx"

          ${pkgs.coreutils}/bin/mkdir -p "${passwordsDir}"
          ${pkgs.coreutils}/bin/rm -f "$temp"
          ${pkgs.rclone}/bin/rclone copyto gdrive:Passwords.kdbx "$temp"

          hash_of() {
            ${pkgs.coreutils}/bin/sha1sum "$1" | ${pkgs.coreutils}/bin/cut -d' ' -f1
          }

          current_gdrive_hash=$(hash_of "$temp")

          if [ ! -f "$local_db" ]; then
            ${pkgs.coreutils}/bin/cp "$temp" "$local_db"
            ${pkgs.coreutils}/bin/mv -f "$temp" "$snapshot"
            exit 0
          fi

          current_password_hash=$(hash_of "$local_db")

          if [ ! -f "$snapshot" ]; then
            if [[ "$current_gdrive_hash" == "$current_password_hash" ]]; then
              ${pkgs.coreutils}/bin/mv -f "$temp" "$snapshot"
              exit 0
            fi
            ${pkgs.coreutils}/bin/rm -f "$temp"
            ${pkgs.libnotify}/bin/notify-send -u critical -i dialog-warning "Password sync failed: no snapshot of the last GDrive sync, cannot tell which side changed"
            exit 1
          fi

          if [[ "$current_gdrive_hash" == "$current_password_hash" ]]; then
            ${pkgs.coreutils}/bin/mv -f "$temp" "$snapshot"
            exit 0
          fi

          previous_gdrive_hash=$(hash_of "$snapshot")

          if [[ "$current_gdrive_hash" == "$previous_gdrive_hash" ]]; then
            ${pkgs.coreutils}/bin/rm -f "$temp"
            ${pkgs.rclone}/bin/rclone copyto "$local_db" gdrive:Passwords.kdbx
            ${pkgs.coreutils}/bin/cp -f "$local_db" "$snapshot"
            exit 0
          fi

          if [[ "$current_password_hash" == "$previous_gdrive_hash" ]]; then
            ${pkgs.coreutils}/bin/mv -f "$temp" "$snapshot"
            ${pkgs.coreutils}/bin/cp -f "$snapshot" "$local_db"
            exit 0
          fi

          ${pkgs.coreutils}/bin/rm -f "$temp"
          ${pkgs.libnotify}/bin/notify-send -u critical -i dialog-warning "Password sync failed: GDrive and local both changed"
          exit 1
        '');
      };
    };

    systemd.user.timers.rclone-passwords = {
      Unit.Description = "Sync Passwords.kdbx hourly";
      Timer = {
        OnCalendar = "hourly";
        OnStartupSec = "1min";
        Persistent = true;
      };
      Install.WantedBy = [ "timers.target" ];
    };
  };
}
