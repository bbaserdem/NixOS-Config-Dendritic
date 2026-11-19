# Desktop setup
{
  den,
  lib,
  ...
}: {
  # Dispatch modules in aspect
  den = {
    # Host schema settings regarding enabled desktops
    schema = {
      host = {
        includes = [
          den.aspects.desktop.policies.desktop-host-dispatch
        ];
        options = {
          desktop = lib.mkOption {
            description = "Desktop related metadata";
            default = {};
            type = lib.types.submodule {
              options = {
                enable = lib.mkOption {
                  description = "Whether to enable desktop modules for this host.";
                  default = true;
                  type = lib.types.bool;
                };
                defaultSession = lib.mkOption {
                  description = "Default desktop session.";
                  default = null;
                  type = lib.types.nullOr (lib.types.enum [
                    "gnome"
                    "plasma"
                    "hyprland"
                    "mango"
                  ]);
                };
              };
            };
          };
        };
      };
      user = {
        includes = [
          den.aspects.desktop.policies.desktop-user-dispatch
        ];
      };
    };

    aspects.desktop = {
      # Base aspect
      name = "desktop";
      includes = [
        den.aspects.desktop._.defaults
      ];
      provides.to-users = {
        host,
        user,
      }: {
        name = "desktop(${user.userName}@${host.name})";
        homeManager = {...}: {
          config = {
            # Fix for tray icon race condition that
            systemd.user.targets.tray.Unit = {
              PartOf = ["graphical-session.target"];
              StopWhenUnneeded = true;
            };
          };
        };
      };

      # Policy for adding base aspect to user scope
      policies = {
        desktop-host-dispatch = {host, ...}:
          lib.optionals
          host.desktop.enable
          (
            [
              (den.lib.policy.include den.aspects.desktop)
            ]
            # Default session additions
            ++ (
              lib.optional
              (host.desktop.defaultSession == "gnome")
              (den.lib.policy.include den.aspects.desktop._.gnome)
            )
            ++ (
              lib.optional
              (host.desktop.defaultSession == "plasma")
              (den.lib.policy.include den.aspects.desktop._.plasma)
            )
            ++ (
              lib.optional
              (host.desktop.defaultSession == "mango")
              (den.lib.policy.include den.aspects.desktop._.mango)
            )
          );
        desktop-user-dispatch = {host, ...}:
          lib.optionals
          host.desktop.enable
          (
            [
              (den.lib.policy.include den.aspects.desktop._.to-users)
            ]
            # Default session additions
            ++ (
              lib.optional
              (host.desktop.defaultSession == "gnome")
              (den.lib.policy.include den.aspects.desktop._.gnome._.to-users)
            )
            ++ (
              lib.optional
              (host.desktop.defaultSession == "plasma")
              (den.lib.policy.include den.aspects.desktop._.plasma._.to-users)
            )
            ++ (
              lib.optional
              (host.desktop.defaultSession == "mango")
              (den.lib.policy.include den.aspects.desktop._.mango._.to-users)
            )
          );
      };

      provides.defaults = {host}: {
        name = "desktop/defaults(@${host.name})";
        # In nixos; declare the defaultSession; but with uwsm if needed
        nixos = {...}: {
          config = lib.mkIf (host.desktop.defaultSession != null) {
            services.displayManager.defaultSession =
              # Custom parsing
              if host.desktop.defaultSession == "hyprland"
              then "hyprland-uwsm"
              else if host.desktop.defaultSession == "mango"
              then "mango-uwsm"
              else host.desktop.defaultSession;
          };
        };
      };
    };
  };
}
