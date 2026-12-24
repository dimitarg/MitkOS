{ config, lib, pkgs, osConfig, inputs, ... }:

# COSMIC installed side by side with GNOME. GDM stays the display manager;
# COSMIC appears as a session in GDM's session picker (gear icon).
#
# COSMIC is a sub-setting of gui (osConfig.gui.cosmic.enable); with gui off it
# is always off, whatever the flag says.
#
# The nixpkgs COSMIC module turns on a number of system-wide "good to have"
# defaults (all mkDefault). The ones below are overridden so the GNOME session
# behaves exactly as it does without COSMIC installed.
{
  config = lib.mkIf (osConfig.gui.enable && (osConfig.gui.cosmic.enable or false)) {

    services.desktopManager.cosmic.enable = true;

    # Keep GDM; don't use cosmic-greeter.
    services.displayManager.cosmic-greeter.enable = false;

    # Would be enabled because power-profiles-daemon is off, and would then
    # fight with TLP (see laptop.nix).
    hardware.system76.power-daemon.enable = false;

    # Re-nices processes system-wide, so it would affect the GNOME session too.
    services.system76-scheduler.enable = false;

    # Would set QT_QPA_PLATFORMTHEME=qt5ct globally, changing how Qt apps look
    # under GNOME as well.
    qt.enable = false;

    # Would make "Cosmic" the default X cursor theme for apps that don't read
    # GNOME's cursor setting.
    xdg.icons.fallbackCursorThemes = [ ];

    # Redundant with systemd-logind (power button, lid, suspend keys); with no
    # handlers configured it would just be an idle daemon.
    services.acpid.enable = false;

    # Only useful on dual-GPU machines (picks the discrete GPU for apps); the
    # main laptop has Intel graphics only.
    services.switcherooControl.enable = false;

    # Apps that duplicate ones we already use; they'd otherwise also show up
    # in the GNOME app grid. Core COSMIC packages (files, settings, ...) can't
    # be excluded.
    environment.cosmic.excludePackages = with pkgs; [
      cosmic-term    # ghostty
      cosmic-edit    # gnome-text-editor / IDEs
      cosmic-player
      cosmic-reader  # papers
      cosmic-viewer
      cosmic-monitor
      cosmic-store   # gnome-software for flatpak
    ];
  };
}
