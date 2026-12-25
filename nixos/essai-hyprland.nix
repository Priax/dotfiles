{
  lib,
  pkgs,
  modulesPath,
  ...
}:

let
  surcouche = nom: lowerdir: {
    overlay = {
      lowerdir = [ lowerdir ];
      upperdir = "/var/lib/surcouches/${nom}/haut";
      workdir = "/var/lib/surcouches/${nom}/travail";
    };
  };
  ladybird = pkgs.callPackage ../nix/pkgs/ladybird.nix { };
  lanceur = pkgs.writeShellScript "ladybird" ''
    d=/mnt/ladybird-panneaux
    if [[ $(< $d/VERSION) != ${ladybird.version} ]]; then
      ${pkgs.libnotify}/bin/notify-send Ladybird "Version officielle ouverte: les panneaux sont à recompiler."
      exec ${ladybird}/bin/ladybird "$@"
    fi
    exec $d/bin/ladybird "$@"
  '';
  ladybird-panneaux =
    pkgs.runCommand "ladybird-panneaux"
      {
        nativeBuildInputs = [ pkgs.qt6.wrapQtAppsHook ];
        inherit (ladybird) buildInputs;
      }
      ''
        install -D ${lanceur} $out/bin/ladybird
        wrapQtApp $out/bin/ladybird
        mkdir -p $out/share/applications
        substitute {${ladybird},$out}/share/applications/org.ladybird.Ladybird.desktop \
          --replace-fail ${ladybird}/bin $out/bin
      '';
in
{
  imports = [
    (modulesPath + "/virtualisation/qemu-vm.nix")
    ./hyprland.nix
    ./faith/tablette.nix
  ];
  nixpkgs.hostPlatform = "x86_64-linux";
  system.stateVersion = "26.11";
  boot.kernelPackages = pkgs.linuxPackages_latest;
  networking = {
    hostName = "essai";
    networkmanager.enable = true;
  };
  documentation.doc.enable = false;
  time.timeZone = "Europe/Paris";
  i18n = {
    defaultLocale = "fr_FR.UTF-8";
    inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        addons = [ pkgs.qt6Packages.fcitx5-chinese-addons ];
        settings.inputMethod = {
          GroupOrder."0" = "Groupe 2";
          "Groups/0" = {
            Name = "Groupe 2";
            "Default Layout" = "fr-oss";
            DefaultIM = "pinyin";
          };
          "Groups/0/Items/0".Name = "keyboard-fr-oss";
          "Groups/0/Items/1".Name = "pinyin";
        };
      };
    };
  };
  console.keyMap = "fr";
  services = {
    xserver.xkb.layout = "fr";
    displayManager = {
      defaultSession = "hyprland";
      sddm = {
        enable = true;
        wayland.enable = true;
      };
    };
    pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
  };
  programs = {
    firefox.enable = true;
    fish.enable = true;
    nix-ld = {
      enable = true;
      libraries = [ pkgs.icu ] ++ map (p: p.lib or p.out) ladybird.buildInputs;
    };
  };
  environment.systemPackages = with pkgs; [
    fastfetch
    gcc
    git
    kitty
    krita
    ladybird
    (lib.hiPrio ladybird-panneaux)
    neovim
    nodejs_24
    python3
    tree-sitter
  ];
  systemd.tmpfiles.rules = [
    "L+ /opt/ladybird - - - - ${ladybird}"
    "L+ /mnt/nvim/mason/bin/clang-format - - - - ${pkgs.clang-tools}/bin/clang-format"
    "z /mnt/autocollants 0755 priax users"
    "z /mnt/fonds 0755 priax users"
    "z /mnt/nvim 0755 priax users"
    "z /mnt/nvim-config 0755 priax users"
  ];
  users.users.priax = {
    isNormalUser = true;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    initialPassword = "tempo";
  };
  home-manager.backupFileExtension = "bak";
  home-manager.users.priax =
    { config, lib, ... }:
    {
      imports = [
        ../home.nix
        ../nix/hyprland.nix
      ];
      home = {
        activation.ladybird = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if [[ ! -e ~/.config/Ladybird && -d /mnt/ladybird/config ]]; then
            run mkdir -p ~/.config/Ladybird ~/.local/share/Ladybird
            run cp -r --no-preserve=mode /mnt/ladybird/config/. ~/.config/Ladybird/
            run cp -r --no-preserve=mode /mnt/ladybird/donnees/. ~/.local/share/Ladybird/
          fi
        '';
        file = {
          "Images/autocollants".source = config.lib.file.mkOutOfStoreSymlink "/mnt/autocollants";
          "Images/wallpapers".source = config.lib.file.mkOutOfStoreSymlink "/mnt/fonds";
        };
      };
      xdg = {
        configFile."nvim".source = lib.mkForce (config.lib.file.mkOutOfStoreSymlink "/mnt/nvim-config");
        dataFile."nvim".source = config.lib.file.mkOutOfStoreSymlink "/mnt/nvim";
        userDirs = {
          enable = true;
          pictures = "${config.home.homeDirectory}/Images";
        };
      };
    };
  virtualisation = {
    memorySize = 4096;
    cores = 4;
    diskSize = 4096;
    diskImage = "./hyprland.qcow2";
    sharedDirectories = {
      dotfiles = {
        source = ''"$HOME"/delivery/dotfiles/home'';
        target = "/mnt/dotfiles/home";
      };
      fonds = {
        source = ''"$HOME"/Images/wallpapers'';
        target = "/mnt/fonds-pc";
      };
      autocollants = {
        source = ''"$HOME"/Images/autocollants'';
        target = "/mnt/autocollants-pc";
      };
      ladybird = {
        source = ''"$HOME"/.local/share/essai-hyprland/ladybird'';
        target = "/mnt/ladybird";
      };
      ladybird-panneaux = {
        source = ''"$HOME"/.local/opt/ladybird-panneaux'';
        target = "/mnt/ladybird-panneaux";
      };
      nvim = {
        source = ''"$HOME"/.local/share/nvim'';
        target = "/mnt/nvim-pc";
      };
    };
    fileSystems = {
      "/mnt/autocollants" = surcouche "autocollants" "/mnt/autocollants-pc";
      "/mnt/fonds" = surcouche "fonds" "/mnt/fonds-pc";
      "/mnt/nvim" = surcouche "nvim" "/mnt/nvim-pc";
      "/mnt/nvim-config" = surcouche "nvim-config" "/mnt/dotfiles/home/.config/nvim";
    };
    qemu.options = [
      "-device virtio-balloon-pci,free-page-reporting=on"
      "-device virtio-vga-gl"
      "-display gtk,gl=on,zoom-to-fit=on"
      "-device qemu-xhci,id=xppen"
      "-device usb-host,bus=xppen.0,vendorid=0x28bd,productid=0x0202"
      "-device usb-host,bus=xppen.0,vendorid=0x28bd,productid=0x0944"
    ];
  };
}
