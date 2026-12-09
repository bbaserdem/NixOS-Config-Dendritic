# Discord through nixcord
{inputs, ...}: {
  # Flake source for nixcord
  flake-file = {
    inputs.nixcord = {
      url = "github:4evy/nixcord";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
        nix-darwin.follows = "nix-darwin";
        nixpkgs-packages.follows = "nixpkgs-unstable";
      };
    };
  };

  # Aspect
  den = {
    aspects.networking = {
      provides.discord = {
        name = "networking/discord";
        provides.to-users = {
          user,
          host,
        }: {
          # Dedupe and name usage
          name = "networking/discord(${user.userName}@${host.name})";
          # Darwin needs to install by brew
          darwin = {...}: {
            imports = [
              inputs.self.modules.darwin.discord-settings
            ];
          };
          homeManager = {...}: {
            imports = [
              inputs.self.modules.homeManager.discord-settings
            ];
          };
          stylix = {
            targets.nixcord = {
              enable = true;
              colors.enable = true;
              fonts.enable = true;
            };
          };
        };
      };
    };
  };

  # Modules
  flake.modules = {
    darwin.discord-settings = {...}: {
      key = "discord-settings#darwin";
      config = {
        # Nothing here, moved away from legcord
      };
    };

    # Home-Manager module
    homeManager.discord-settings = {
      lib,
      options,
      ...
    }: {
      key = "discord-settings#homeManager";
      imports = [
        (inputs.nixcord.homeModules.nixcord or {})
      ];

      config = lib.optionalAttrs (options.programs ? nixcord) {
        # Enable discord we only want to use one frontend
        programs.nixcord = {
          enable = true;

          # Use regular discord until move to phoenix happens
          discord.electron = {
            enable = true;
            clientMod = "equicord";
          };

          # Common config
          config = {
            frameless = true;
            transparent = true;
            disableMinSize = true;
          };

          # TODO: Needed for stylix; remove when fixed
          discord.equicord.enable = true;
        };
      };
    };
  };
}
