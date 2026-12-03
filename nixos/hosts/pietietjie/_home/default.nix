# GUI-specific home configuration for pietietjie host
{ pkgs, inputs, config, username, ... }:
let
    homeDirectory = "/home/${username}";
    dotfilesPath = "${homeDirectory}/.dotfiles";
in {
    imports = [
        ./valent.nix
    ];

    home.packages = with pkgs; [
        vimix-cursors
        vimix-icon-theme
        tokyonight-gtk-theme
    ];

    services.udiskie = {
        enable = true;
        automount = true;
        notify = true;
        tray = "auto";
    };

    systemd.user.services.notes-sync = {
        Unit = {
            Description = "Auto-commit, pull, and push ~/Notes";
            After = [ "network-online.target" ];
        };
        Service = {
            Type = "oneshot";
            ExecStart = toString (pkgs.writeShellScript "notes-sync" ''
                set -eu
                export PATH=${pkgs.git}/bin:${pkgs.openssh}/bin:$PATH
                cd ${homeDirectory}/Notes
                git add -A
                if ! git diff --cached --quiet; then
                    git commit -m "🗒"
                fi
                git pull --rebase --autostash
                git push
            '');
        };
    };

    systemd.user.timers.notes-sync = {
        Unit.Description = "Sync ~/Notes hourly";
        Timer = {
            OnCalendar = "hourly";
            OnStartupSec = "2min";
            Persistent = true;
        };
        Install.WantedBy = [ "timers.target" ];
    };

    systemd.user.services.hdmi-volume-default = {
        Unit = {
            Description = "Reset HDMI sink volume to 20% on sink appear (KVM reconnect fix)";
            After = [ "pipewire.service" "pipewire-pulse.service" "wireplumber.service" ];
            PartOf = [ "graphical-session.target" ];
        };
        Service = {
            Type = "simple";
            ExecStart = toString (pkgs.writeShellScript "hdmi-volume-default" ''
                set -eu
                export PATH=${pkgs.pulseaudio}/bin:${pkgs.coreutils}/bin:${pkgs.gawk}/bin:${pkgs.gnugrep}/bin

                pactl subscribe | while read -r event; do
                    case "$event" in
                        *"'new' on sink #"*)
                            num="''${event##*#}"
                            sleep 1
                            name=$(pactl list short sinks | awk -v n="$num" '$1==n {print $2}')
                            case "$name" in
                                *[Hh][Dd][Mm][Ii]*)
                                    pactl set-sink-volume "$num" 20% || true
                                    ;;
                            esac
                            ;;
                    esac
                done
            '');
            Restart = "on-failure";
            RestartSec = 5;
        };
        Install.WantedBy = [ "graphical-session.target" ];
    };

    gtk = {
        enable = true;

        theme = {
            name = "Tokyonight-Dark";
            package = pkgs.tokyonight-gtk-theme;
        };

        gtk4.theme = {
            name = "Tokyonight-Dark";
            package = pkgs.tokyonight-gtk-theme;
        };

        iconTheme = {
            name = "Vimix";
            package = pkgs.vimix-icon-theme;
        };

        cursorTheme = {
            name = "Vimix-cursors";
            package = pkgs.vimix-cursors;
            size = 24;
        };
    };

    home.pointerCursor = {
        gtk.enable = true;
        x11.enable = true;
        name = "Vimix-cursors";
        package = pkgs.vimix-cursors;
        size = 24;
    };

    qt = {
        enable = true;
        platformTheme.name = "adwaita";
        style.name = "adwaita-dark";
    };

    home.sessionVariables = {
        GTK_THEME = "Tokyonight-Dark";
    };

    services.kanshi.enable = true;

    xdg.configFile."gtk-3.0/settings.ini".text = ''
        [Settings]
        gtk-theme-name=Tokyonight-Dark
        gtk-icon-theme-name=Vimix
        gtk-cursor-theme-name=Vimix-cursors
        gtk-cursor-theme-size=24
        gtk-application-prefer-dark-theme=1
    '';

    xdg.configFile."gtk-4.0/settings.ini".text = ''
        [Settings]
        gtk-theme-name=Tokyonight-Dark
        gtk-icon-theme-name=Vimix
        gtk-cursor-theme-name=Vimix-cursors
        gtk-cursor-theme-size=24
        gtk-application-prefer-dark-theme=1
    '';

    xdg.configFile."kanshi/config".text = ''
        profile undocked {
            output eDP-1 enable
            exec niri msg action focus-workspace 1
        }

        profile docked {
            output eDP-1 disable
            output HDMI-A-1 enable
            exec niri msg action focus-workspace 1
        }
    '';

    xdg.configFile."noctalia" = {
        source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/noctalia";
        recursive = true;
        force = true;
    };

    xdg.configFile."kitty" = {
        source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/kitty";
        recursive = true;
        force = true;
    };

    xdg.configFile."niri" = {
        source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/niri";
        recursive = true;
        force = true;
    };

    home.activation.copyFcitx5Config = config.lib.dag.entryAfter [ "writeBoundary" ] ''
        fcitx5Dir="${config.xdg.configHome}/fcitx5"
        if [ -L "$fcitx5Dir" ]; then
            $DRY_RUN_CMD rm -f "$fcitx5Dir"
        fi
        $DRY_RUN_CMD mkdir -p "$fcitx5Dir"
        $DRY_RUN_CMD ${pkgs.rsync}/bin/rsync -a --no-perms --chmod=u+rwX "${dotfilesPath}/fcitx5/" "$fcitx5Dir/"
    '';

    home.file.".XCompose".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/nixos/etc/xcompose.conf";

    xdg.configFile."nemo" = {
        source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/nemo";
        recursive = true;
        force = true;
    };

    home.activation.cloneNotes = config.lib.dag.entryAfter [ "writeBoundary" ] ''
        if [ ! -d "${homeDirectory}/Notes/.git" ]; then
            run ${pkgs.git}/bin/git clone git@github.com:Pietietjie/Notes.git "${homeDirectory}/notes" || true
        fi
        if [ -d "${homeDirectory}/Notes" ]; then
            run ln -sfn "${dotfilesPath}/vim/.vimrc" "${homeDirectory}/Notes/.obsidian.vimrc"
        fi
    '';
}
