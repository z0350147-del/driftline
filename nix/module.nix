# Driftline на NixOS: усі програми, служби й шрифти, які потрібні оболонці.
# Сама оболонка лежить у ~/.config/driftline, бо тримає там твої налаштування й оновлюється кнопкою; її ставить install.sh
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.driftline;
  # назви в nixpkgs інколи міняються: чого нема, без того система все одно збереться
  some = names: lib.concatMap (n: lib.optional (pkgs ? ${n}) pkgs.${n}) names;
  # webp, avif і звук із QML: самому Quickshell у nixpkgs їх не дають
  plugins = [ pkgs.qt6.qtimageformats pkgs.qt6.qtsvg pkgs.qt6.qtmultimedia ];
  quickshell = pkgs.symlinkJoin {
    name = "quickshell-driftline";
    paths = [ cfg.quickshell ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for b in quickshell qs; do
        [ -e "$out/bin/$b" ] || continue
        rm "$out/bin/$b"
        makeWrapper ${cfg.quickshell}/bin/$b "$out/bin/$b" \
          --prefix QT_PLUGIN_PATH : ${lib.makeSearchPath pkgs.qt6.qtbase.qtPluginPrefix plugins} \
          --prefix NIXPKGS_QT6_QML_IMPORT_PATH : ${lib.makeSearchPath pkgs.qt6.qtbase.qtQmlPrefix plugins}
      done
    '';
  };
  # лише сама команда: разом із пакетом NixOS бралася б ще й збирати документацію Python
  python = pkgs.runCommand "driftline-python" { } ''
    mkdir -p $out/bin
    ln -s ${pkgs.python3.withPackages (p: [ p.python-dateutil p.pygobject3 ])}/bin/python3 $out/bin/python3
  '';
in
{
  options.programs.driftline = {
    enable = lib.mkEnableOption "the programs and services Driftline needs";
    terminal = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Also install what the Driftline terminal look uses: fish, starship, fastfetch and a Nerd Font.";
    };
    quickshell = lib.mkPackageOption pkgs "quickshell" { };
    windowManager = lib.mkOption {
      type = lib.types.enum [ "hyprland" "niri" "sway" "other" ];
      default = "hyprland";
      description = "The window manager to enable. Choose other if you set it up yourself, for example driftwm.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.hyprland.enable = lib.mkIf (cfg.windowManager == "hyprland") (lib.mkDefault true);
    programs.niri.enable = lib.mkIf (cfg.windowManager == "niri") (lib.mkDefault true);
    programs.sway.enable = lib.mkIf (cfg.windowManager == "sway") (lib.mkDefault true);
    programs.dconf.enable = lib.mkDefault true;
    programs.gpu-screen-recorder.enable = lib.mkDefault true;
    networking.networkmanager.enable = lib.mkDefault true;
    hardware.bluetooth.enable = lib.mkDefault true;
    hardware.i2c.enable = lib.mkDefault true; # яскравість зовнішніх моніторів
    services.upower.enable = lib.mkDefault true;
    services.udisks2.enable = lib.mkDefault true;
    security.polkit.enable = lib.mkDefault true;
    security.rtkit.enable = lib.mkDefault true;
    services.pipewire = {
      enable = lib.mkDefault true;
      alsa.enable = lib.mkDefault true;
      pulse.enable = lib.mkDefault true;
      wireplumber.enable = lib.mkDefault true;
    };

    environment.systemPackages = [
      quickshell
      (lib.lowPrio python)
    ] ++ some ([
      "git" "curl" "kitty" "cava" "grim" "slurp" "cliphist" "imagemagick" "ffmpeg" "tesseract" "matugen" "hyprsunset" "gammastep" "ddcutil" "wlopm"
      "wl-clipboard" "poppler-utils" "libnotify" "xdg-utils" "xdg-user-dirs" "upower" "bluez" "glib" "libarchive" "procps" "file" "xz" "xkeyboard-config"
      "adwaita-icon-theme" "gsettings-desktop-schemas" "pipewire" "wireplumber"
    ] ++ lib.optionals cfg.terminal [ "fish" "starship" "fastfetch" ])
    ++ lib.optional (pkgs ? thunar) pkgs.thunar;

    fonts.packages = some [ "noto-fonts" "noto-fonts-color-emoji" ] ++ lib.optional cfg.terminal pkgs.nerd-fonts.jetbrains-mono;

    # розкладки для списку в налаштуваннях і схеми, без яких gsettings не бачить теми й курсора
    environment.pathsToLink = [ "/share/X11/xkb" "/share/icons" "/share/hypr" ];
    environment.sessionVariables.XDG_DATA_DIRS = [ "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}" ];
  };
}
