{
  description = "Dimitar's NixOS Configurations";

  inputs = {
    # this tracks nixos-unstable, as opposed to master, which would cause breakage
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # NixOS profiles to optimize settings for different hardware.
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # home-manager, used for managing user configuration
    home-manager = {
      # home-manager master is built against nixos-unstable, so this is correct
      url = "github:nix-community/home-manager";
      # , but also explicitly pin home-manager's nixpkgs input to this flake's nixpkgs
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "git+https://gitlab.com/rycee/nur-expressions?dir=pkgs/firefox-addons";
      # unable to download 'https://gitlab.com/api/v4/projects/rycee%2Fnur-expressions/repository/commits?ref_name=HEAD': HTTP error 403
      # https://github.com/NixOS/nix/pull/16588 - try to roll back to this once it lands
      # url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zsh-nix-shell = {
      url = "github:chisui/zsh-nix-shell";
      flake = false;
    };

    # SAML authentication wrapper for AWS Client VPN, see
    # ./system-common/modules/aws-vpn. Source only; we deliberately do not use
    # this repo's own flake outputs, as its flake pins nixpkgs 22.05 in order to
    # get an OpenVPN old enough for the 2.5.1 patch it carries.
    #
    # Deliberately pinned to an immutable rev rather than a branch. This code
    # handles the SAML assertion and invokes `sudo openvpn`, and `update.sh`
    # runs a blanket `nix flake update` and auto-commits the result. Tracking a
    # branch would let an unreviewed upstream change to a single-maintainer
    # repository land on both laptops silently. Bumping this must be a
    # deliberate, reviewed edit of the rev below.
    aws-vpn-client-src = {
      url = "github:imgrant/aws-vpn-client/1e677b412385c97b281c38f36ee941e371a0c2e2";
      flake = false;
    };
    # Workaround for https://github.com/NixOS/nixpkgs/issues/171054
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };


    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, disko, ... } @ inputs : {

    nixosConfigurations = let

      makeSystem = { osConfig, guestUserConfig, system, modules } : nixpkgs.lib.nixosSystem {
        inherit system;

        specialArgs = {
          inherit osConfig;
          inherit inputs;
          inherit guestUserConfig;
        }; # pass custom arguments into all sub module.

        inherit modules;

      };
      makeHmConfig = { osConfig, guestUserConfig, system } : {
        # see https://discourse.nixos.org/t/home-manager-useuserpackages-useglobalpkgs-settings/34506/3
        # basically, true / true the sane defaults if the system is a NixOS system
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;

        home-manager.backupFileExtension = "backup";

        home-manager.extraSpecialArgs = {
          inherit inputs;
          inherit osConfig;
          inherit guestUserConfig;
          inherit system;
        };

        home-manager.users.${osConfig.hostSettings.userName} = import ./system-common/home.nix;
      };
    in {

      # Main laptop
      "nixos" = let
        osConfig = {
          hostSettings = {
            hostName = "nixos";
            userName = "imap";
            userFullName = "Dimitar Georgiev";
          };
          virt-manager = {
            enable = true;
          };
          gaming = {
            enable = true;
          };
          gui = {
            enable = true;
            # change this to get cosmic alongside gnome, in GDM
            cosmic.enable = false;
          };
          extraHomeModules = [];
        };
        guestUserConfig = {
          enable = false;
        };
        system = "x86_64-linux";

        hmConfig = makeHmConfig {
          inherit osConfig;
          inherit guestUserConfig;
          inherit system;
        };

      in makeSystem {
        inherit osConfig;
        inherit guestUserConfig;
        inherit system;

        modules = [

          ./system-common/sys.nix # common config
          ./system-common/modules/cloudflare-dns
          ./system-common/modules/aws-vpn
          ./hosts/nixos
          home-manager.nixosModules.home-manager hmConfig
        ];
      };

      # Spare hardware
      "spare" = let
        osConfig = {
          hostSettings = {
            hostName = "spare";
            userName = "fmap";
            userFullName = "Dimitar Georgiev";
          };
          virt-manager = {
            enable = true;
          };
          gaming = {
            enable = false;
          };
          gui = {
            enable = true;
            cosmic.enable = false;
          };
          extraHomeModules = [];
        };
        guestUserConfig = {
          enable = false;
        };
        system = "x86_64-linux";

        hmConfig = makeHmConfig {
          inherit osConfig;
          inherit guestUserConfig;
          inherit system;
        };

      in makeSystem {

        inherit osConfig;
        inherit guestUserConfig;
        inherit system;

        modules = [

          ./system-common/sys.nix # common config
          ./system-common/modules/aws-vpn
          ./hosts/spare

          home-manager.nixosModules.home-manager hmConfig
        ];
      };

      # Remote hardware
      "cloudy" = let
        osConfig = {
          hostSettings = {
            hostName = "cloudy";
            userName = "imap";
            userFullName = "Dimitar Georgiev";
          };
          virt-manager = {
            enable = false;
          };
          gaming = {
            enable = false;
          };
          gui = {
            enable = false;
          };
          extraHomeModules = [
            ./system-common/modules/zed-server/home.nix
          ];
        };
        guestUserConfig = {
          enable = false;
        };
        system = "x86_64-linux";

        hmConfig = makeHmConfig {
          inherit osConfig;
          inherit guestUserConfig;
          inherit system;
        };

      in makeSystem {

        inherit osConfig;
        inherit guestUserConfig;
        inherit system;

        modules = [

          ./system-common/sys.nix # common config
          ./hosts/cloudy
          home-manager.nixosModules.home-manager hmConfig
        ];
      };

    };
  };
}
