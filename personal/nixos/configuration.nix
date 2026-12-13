{ config, lib, pkgs, ... }:

let
  mainUser = "d";
  mediaUser = "a";

  mediaXinitrc = pkgs.writeShellScript "media-xinitrc" ''
    systemctl --user import-environment DISPLAY XDG_SESSION_ID
    systemctl --user start nixos-fake-graphical-session.target
    ${pkgs.runtimeShell} ${pkgs.xfce4-session.xinitrc} &
    waitPID=$!
    wait "$waitPID"
    systemctl --user stop nixos-fake-graphical-session.target
  '';
in
{
  imports = [ ./hardware-configuration.nix ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.supportedFilesystems = [ "fuse.sshfs" ];

  networking.networkmanager.enable = true;
  hardware.graphics.enable = true;
  security.polkit.enable = true;
  security.rtkit.enable = true;

  time.timeZone = "America/Recife";

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    extraPackages = with pkgs; [ foot foot.themes wmenu mako kanshi swaybg swaylock i3status ];
  };

  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-wlr
      pkgs.xdg-desktop-portal-gtk
    ];
  };

  services.xserver.enable = true;
  services.xserver.autorun = false;
  services.xserver.xkb.layout = "br";
  systemd.defaultUnit = lib.mkForce "multi-user.target";
  services.xserver.desktopManager.xfce.enable = true;
  services.xserver.displayManager.startx.enable = true;

  environment.etc."sway/config".text = ''
    include ${pkgs.sway}/etc/sway/config
  '';

  services.openssh.enable = true;

  security.sudo.enable = true;

  users.users.${mainUser} = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    homeMode = "0700";
    createHome = true;
  };

  users.users.${mediaUser} = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    homeMode = "0700";
    createHome = true;
  };

  services.getty.autologinUser = mainUser;
  systemd.services."getty@tty1".restartIfChanged = false;

  systemd.services."getty@tty2" = {
    wantedBy = [ "multi-user.target" ];
    overrideStrategy = "asDropin";
    restartIfChanged = false;
    serviceConfig.ExecStart = [
      ""
      "@${pkgs.util-linux}/sbin/agetty agetty --login-program ${config.services.getty.loginProgram} --autologin ${mediaUser} --noclear --keep-baud %I 115200,38400,9600 $TERM"
    ];
  };

  environment.loginShellInit = ''
    umask 077
    case "$(tty):$(id -un)" in
      /dev/tty1:${mainUser})
        exec sway
        ;;
      /dev/tty2:${mediaUser})
        export XINITRC=${mediaXinitrc}
        exec startx -- :1 vt2 -keeptty
        ;;
    esac
  '';

  environment.systemPackages = with pkgs; [
    neovim
    wget
    firefox
    mpv
    ffmpeg
    btop
    git
    networkmanagerapplet
    gimp
    kdePackages.kdenlive
    sshfs
  ];

  fonts.packages = with pkgs; [
    fira-code
    jetbrains-mono
    nerd-fonts.jetbrains-mono
    dejavu_fonts
  ];

  environment.pathsToLink = [ "/share/foot" ];

  system.stateVersion = "26.05";
}
