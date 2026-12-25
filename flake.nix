{
  description = "Unleash the Beast";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # brave was dropped from nixpkgs (no committer among its maintainers)
    brave = {
      url = "git+https://codeberg.org/buckley310/brave-browser-nix?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    whitesur-src = {
      url = "github:vinceliuice/WhiteSur-icon-theme";
      flake = false;
    };
    slimmer-icons = {
      url = "github:selimbucher/WhiteSur-steam-icons";
      flake = false;
    };

    native-instruments = {
      url = "github:selimbucher/native-instruments";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # In-house informaticon apps, developed in nixomaticon's ./custom.
    # voiper keeps its own nixpkgs lock (Go toolchain, vendor and pnpm hashes).
    voiper.url = "github:megakuul/nixomaticon?dir=custom/voiper";
    vibebender = {
      url = "github:megakuul/nixomaticon?dir=custom/vibebender";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The alles Nix language server, from the local checkout. Refresh with
    # `nix flake update alles` after changing it.
    alles = {
      url = "path:/home/linus/Documents/repos/alles";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Shotgun (avantiris), the video editor and DAW, from the local checkout.
    # git+file takes only the files git tracks (no build output); refresh with
    # `nix flake update shotgun` after changing it. Its Wine for Windows
    # plugins is the one of native-instruments above, so it is built once.
    shotgun = {
      url = "git+file:///home/linus/Documents/repos/shotgun";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.ni-wine.follows = "native-instruments";
    };
  };

  outputs = {...} @ inputs: let
    theme = {
      profile = "${./assets/profile.png}";
      wallpaper = "${./assets/white.jpg}";
      lockpaper = "${./assets/white.jpg}";
      bootloader = "${./assets/bootloader.png}";
    };
  in {
    nixosModules.default = {lib, ...}: {
      options.beast = {
        nixomaticon = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable informaticon tools";
        };
        system = lib.mkOption {
          type = lib.types.str;
          default = "x86_64-linux";
          description = "NixOS System";
        };
        host = lib.mkOption {
          type = lib.types.str;
          default = "beast";
          description = "System hostname";
        };
        profile = {
          username = lib.mkOption {
            type = lib.types.str;
            default = "localadmin";
            description = "System username";
          };
          git = {
            username = lib.mkOption {
              type = lib.types.str;
              description = "Git username";
            };
            email = lib.mkOption {
              type = lib.types.str;
              description = "Git email";
            };
            configPath = lib.mkOption {
              type = lib.types.str;
              description = "Path to git configurations and keys";
              default = "~/.config/git";
            };
          };
          startup = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [];
            description = "Shell command lines started with the desktop session";
          };
          apps = {
            browser = lib.mkOption {
              type = lib.types.str;
              default = "brave";
              description = "Default system browser";
            };
            terminal = lib.mkOption {
              type = lib.types.str;
              default = "kitty";
              description = "Default system terminal";
            };
            explorer = lib.mkOption {
              type = lib.types.str;
              default = "nautilus";
              description = "Default system explorer";
            };
          };
        };
      };

      imports = [
        inputs.home-manager.nixosModules.home-manager
        ./modules/core
        ./modules/informaticon
      ];

      config = {
        _module.args = {
          inherit inputs theme;
        };
      };
    };
  };
}
