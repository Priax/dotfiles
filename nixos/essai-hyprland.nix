{ pkgs, modulesPath, ... }:

let
  surcouche = nom: lowerdir: {
    overlay = {
      lowerdir = [ lowerdir ];
      upperdir = "/var/lib/surcouches/${nom}/haut";
      workdir = "/var/lib/surcouches/${nom}/travail";
    };
  };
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
      libraries = [ pkgs.icu ];
    };
  };
  environment.systemPackages = with pkgs; [
    fastfetch
    gcc
    git
    kitty
    krita
    (callPackage ../nix/pkgs/ladybird.nix { })
    neovim
    nodejs_24
    python3
    tree-sitter
  ];
  systemd.tmpfiles.rules = [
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
        # À retirer après un démarrage de la VM: reprend widgets, notes et autocollants aux anciens noms
        activation.renameDesktopState = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          state=~/.local/state/bureau
          if [[ -f $state/widgets.json && ! -f $state/desktop.json ]]; then
            run ${lib.getExe pkgs.jq} -f ${./essai-rename-state.jq} $state/widgets.json > $state/desktop.json
            [[ ! -f $state/fond ]] || run cp $state/fond $state/wallpaper
            [[ ! -f $state/modes ]] || run cp $state/modes $state/fit-modes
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
      "-device virtio-vga-gl"
      "-display gtk,gl=on,zoom-to-fit=on"
      "-device qemu-xhci,id=xppen"
      "-device usb-host,bus=xppen.0,vendorid=0x28bd,productid=0x0202"
      "-device usb-host,bus=xppen.0,vendorid=0x28bd,productid=0x0944"
    ];
  };
}
