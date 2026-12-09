# Listenbrainz scrobbling using rescrobbled
{inputs, ...}: {
  den = {
    aspects.audio = {
      provides.rescrobbled = {
        provides.to-users = {
          host,
          user,
        }: {
          name = "audio/rescrobbled(${user.userName}@${host.name})";
          homeManager = {...}: {
            imports = [
              inputs.self.modules.homeManager.rescrobbled
            ];
          };
        };
      };
    };
  };

  # Module
  flake.modules.homeManager.rescrobbled = {
    config,
    lib,
    options,
    pkgs,
    ...
  }: {
    key = "rescrobbled#homeManager";
    config = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (lib.mkMerge [
      {
        # Enable scrobbler
        services.rescrobbled = {
          enable = true;
          settings = {
            player-whitelist = [
              "^strawberry$"
              "^mpd$"
            ];
          };
        };
      }
      (
        # Link secret if sops secrets are available in the environment
        lib.optionalAttrs (options ? sops) (
          lib.mkIf
          (config.sops.secrets ? "musicbrainz/listenbrainz-token")
          {
            services.rescrobbled.settings = {
              listenbrainz = [
                {
                  token-file =
                    config.sops.secrets."musicbrainz/listenbrainz-token".path;
                }
              ];
            };
            systemd.user.services.rescrobbled = {
              Unit = {
                After = ["sops-nix.service"];
                Wants = ["sops-nix.service"];
              };
            };
          }
        )
      )
    ]);
  };
}
