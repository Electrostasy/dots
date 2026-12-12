{ pkgs, ... }:

# TODO: Switch back to using iwd when its scan requests are not seemingly
# rejected by the rtw89 and/or rtw89_8852cu drivers (scans initiated with iw
# work fine, so the problem must lie with iwd, because the LT regdom permits
# active scans). Settings for iwd can handle the regdom/country and driver
# quirks (power saving).

{
  nixpkgs.config.allowUnfreePackages = [
    "steam"
    "steam-unwrapped"
  ];

  boot = {
    kernelModules = [ "ntsync" ];

    extraModprobeConfig = ''
      # Set the regulatory domain to Lithuania to enable permitted 6 GHz scans.
      options cfg80211 ieee80211_regdom=LT
    '';
  };

  services.lact.enable = true;

  hardware = {
    enableRedistributableFirmware = true;
    wirelessRegulatoryDatabase = true;

    amdgpu.overdrive = {
      enable = true;

      ppfeaturemask = "0xFFF7FFFF"; # enables overclocking.
    };
  };

  networking.networkmanager.wifi = {
    # Scans for the Steam Frame's hidden 6 GHz AP fail with iwd.
    backend = "wpa_supplicant";

    # Connections cannot be initiated while power saving is enabled on the
    # Steam Frame Wireless Adapter.
    powersave = false;
  };

  preservation.preserveAt = {
    "/persist/cache".users.electro.directories = [
      ".cache/mesa_shader_cache"
    ];

    "/persist/state".users.electro.directories = [
      ".config/Mumble"
      ".config/PCSX2"
      ".config/gpu-screen-recorder"
      ".local/share/Mumble"
      ".local/share/Steam"
      ".local/share/dolphin-emu"
      ".local/share/umu"
      "Games"
    ];
  };

  environment.systemPackages = with pkgs; [
    dualsensectl
    mangohud
    mumble
    pcsx2
    umu-launcher
  ];

  # TODO: Convert to dedicated MangoHud NixOS module.
  # TODO: Refactor to `systemd.user.tmpfiles.settings` when
  # https://github.com/NixOS/nixpkgs/pull/317383 is merged.
  systemd.user.tmpfiles.rules = [
    "L+ %h/.config/MangoHud/MangoHud.conf - - - - ${pkgs.writeText "MangoHud.conf" ''
      toggle_hud=F12
      fps_color_change
      frame_timing
      cpu_load_change
      cpu_temp
      gpu_junction_temp
      gpu_load_change
      gpu_temp
      ram
      vram
      swap
      graphs=gpu_load,cpu_load
      histogram
      throttling_status_graph
      wine
      winesync

      fps_limit=143
      fps_limit_method=early
      show_fps_limit
      vsync=0
      gl_vsync=-1
    ''}"
  ];

  programs = {
    gpu-screen-recorder = {
      enable = true;
      ui.enable = true;
    };

    steam = {
      enable = true;

      package = pkgs.steam.override {
        extraArgs = "-pipewire-dmabuf";

        extraEnv = {
          PROTON_ENABLE_WAYLAND = 1;
        };
      };

      remotePlay.openFirewall = true;

      protontricks.enable = true;
    };
  };

  services.ananicy = {
    enable = true;

    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };
}
