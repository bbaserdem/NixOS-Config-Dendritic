# Nixos; configuring the boot bootloader; UEFI only
{
  inputs,
  lib,
  den,
  ...
}: {
  den = {
    # Host schema additions for selecting bootloader behavior in nixos
    schema.host = {
      imports = [
        ({config, ...}: {
          options = {
            boot = lib.mkOption {
              description = "Bootloader info (NixOS only)";
              default =
                if config.class == "nixos"
                then {}
                else null;
              apply = value:
                if config.class == "nixos"
                then value
                else if (value != null)
                then
                  throw ''
                    Host ${config.name}'s boot must be null unless class is "nixos"
                    ${config.name}.class is currently `${config.class}`
                  ''
                else null;
              type = lib.types.nullOr (
                lib.types.submodule ({...}: {
                  options = {
                    configurationLimit = lib.mkOption {
                      description = "Number of entries to keep in the boot menu";
                      default = 10;
                      type = lib.types.int;
                    };
                    loader = lib.mkOption {
                      description = "Bootloader backend to enable.";
                      default = "grub";
                      type = lib.types.nullOr (lib.types.enum [
                        "systemd-boot"
                        "grub"
                        "limine"
                      ]);
                    };
                    microcode = lib.mkOption {
                      description = "Which microcode to update on boot";
                      default = null;
                      type = lib.types.nullOr (lib.types.enum [
                        "amd"
                        "intel"
                      ]);
                    };
                    bootvine = lib.mkOption {
                      description = "Whether to use bootvine (prettier log) during boot.";
                      default = false;
                      type = lib.types.bool;
                    };
                    grub = lib.mkOption {
                      description = "GRUB options";
                      default = {};
                      type = lib.types.submodule ({...}: {
                        options = {
                          stylix = lib.mkOption {
                            description = "Whether to use stylix to theme grub";
                            default = true;
                            type = lib.types.bool;
                          };
                          flavor = lib.mkOption {
                            description = "Grub theme variant to use outside stylix";
                            default = "dark";
                            type = lib.types.enum [
                              "orange"
                              "white"
                              "dark"
                              "bigSur"
                            ];
                          };
                        };
                      });
                    };
                    limine = lib.mkOption {
                      description = "Limine options";
                      default = {};
                      type = lib.types.submodule ({...}: {
                        options = {
                          stylix = lib.mkOption {
                            description = "Whether to use stylix to theme limine";
                            default = true;
                            type = lib.types.bool;
                          };
                        };
                      });
                    };
                  };
                })
              );
            };
          };
        })
      ];
    };

    aspects.system = {
      provides.nixos = {
        # Policy that enables the dispatch of boot loader type
        includes = [
          den.aspects.system._.nixos.policies.bootloader-dispatch
        ];
        policies.bootloader-dispatch = {host, ...}:
          lib.optionals
          (
            (host.class == "nixos")
            && (host.boot != null)
            && (host.boot.loader != null)
          )
          (
            (
              lib.optionals
              (host.boot.loader != null)
              [
                (
                  den.lib.policy.include
                  den.aspects.system._.nixos._.bootloader
                )
                (
                  den.lib.policy.include
                  den.aspects.system._.nixos._.bootloader._.${host.boot.loader}
                )
              ]
            )
            ++ (
              lib.optional
              (host.boot.microcode != null)
              (den.lib.policy.include den.aspects.system._.nixos._.microcode)
            )
            ++ (
              lib.optional
              host.boot.bootvine
              (den.lib.policy.include den.aspects.system._.nixos._.bootvine)
            )
          );

        # Bootloader implementation base aspect
        provides = {
          # Microcode updates enable for initrd
          microcode = {host}: {
            name = "system/nixos/microcode(@${host.name})";
            nixos = {...}: {
              config = {
                hardware.cpu.${host.boot.microcode}.updateMicrocode = true;
              };
            };
          };

          # Pretty list to show for boot screen
          bootvine = {host}: {
            name = "system/nixos/bootvine(@${host.name})";
            nixos = {...}: {
              imports = [
                inputs.self.modules.nixos.bootvine
              ];
            };
          };

          # Bootloader config
          bootloader = {
            name = "system/nixos/bootloader";
            nixos = {...}: {
              imports = [
                inputs.self.modules.nixos.nixos-bootloader
              ];
            };

            # Grub implementation
            provides = {
              grub = {host}: {
                name = "system/nixos/bootloader/grub(@${host.name})";
                # Nixos module enable for grub
                nixos = {
                  options,
                  pkgs,
                  ...
                }: {
                  imports = [
                    inputs.self.modules.nixos.nixos-grub
                  ];
                  config = lib.mkMerge [
                    {
                      # Host specific grub settings
                      boot.loader.grub.configurationLimit = host.boot.configurationLimit;
                    }
                    (
                      # If stylix is overriden, or unavailable, use config theme
                      lib.mkIf (!(
                        host.boot.grub.stylix
                        && (lib.hasAttrByPath ["stylix"] options)
                      )) {
                        boot.loader.grub.theme = pkgs.sleek-grub-theme.override {
                          withStyle = host.boot.grub.flavor;
                        };
                      }
                    )
                  ];
                };
                # Enable grub theming if required conditions are met
                stylix = lib.mkIf (host.boot.grub.stylix or false) {
                  targets.grub = {
                    enable = true;
                    useWallpaper = true;
                  };
                };
              };

              # Limine implementation
              limine = {host}: {
                name = "system/nixos/bootloader/limine(@${host.name})";
                # Configure systemd-boot for nixos
                nixos = {
                  lib,
                  config,
                  options,
                  ...
                }: {
                  imports = [
                    inputs.self.modules.nixos.nixos-limine
                  ];
                  config = lib.mkMerge [
                    {
                      # Host specific systemd-boot settings
                      boot.loader.limine = {
                        maxGenerations = host.boot.configurationLimit;
                      };
                    }
                    ( # Tweaks to the stylix theme;
                      lib.optionalAttrs
                      ((options ? stylix) && (host.boot.limine.stylix or false))
                      {
                        boot.loader.limine = {
                          style.graphicalTerminal = {
                            # Make margins smallers
                            margin = 192;
                            marginGradient = 24;
                            # Transparent background for the terminal
                            background = lib.mkForce "a0${config.lib.stylix.colors.base00}";
                          };
                        };
                      }
                    )
                  ];
                };
                stylix = lib.mkIf (host.boot.limine.stylix or false) {
                  targets.limine = {
                    enable = true;
                    image.enable = true;
                    imageScalingMode.enable = true;
                    colors.enable = true;
                  };
                };
              };

              # Systemd-boot implementation
              systemd-boot = {host}: {
                name = "system/nixos/bootloader/systemd-boot(@${host.name})";
                # Configure systemd-boot for nixos
                nixos = {...}: {
                  imports = [
                    inputs.self.modules.nixos.nixos-systemd-boot
                  ];
                  config = {
                    # Host specific systemd-boot settings
                    boot.loader.systemd-boot = {
                      configurationLimit = host.boot.configurationLimit;
                    };
                  };
                };
              };
            };
          };
        };
      };
    };
  };

  # Modules
  flake.modules.nixos = {
    # Base bootloader
    nixos-bootloader = {...}: {
      key = "nixos-bootloader#nixos";
      config = {
        boot = {
          loader = {
            efi = {
              canTouchEfiVariables = true;
              efiSysMountPoint = "/boot";
            };

            # Override defaults; needs to be done later!
            grub.enable = lib.mkDefault false;
            systemd-boot.enable = lib.mkDefault false;
            limine.enable = lib.mkDefault false;
          };
        };
      };
    };
    # Grub
    nixos-grub = {...}: {
      key = "nixos-grub#nixos";
      config = {
        # Grub settings
        boot.loader.grub = {
          enable = true;
          efiSupport = true;
          useOSProber = true;
          memtest86.enable = true;
          devices = ["nodev"];
        };
      };
    };
    # Limine
    nixos-limine = {...}: {
      key = "nixos-limine#nixos";
      config = {
        # Grub settings
        boot.loader.limine = {
          enable = true;
          efiSupport = true;
        };
      };
    };
    # Bootvine
    bootvine = {...}: {
      key = "bootvine#nixos";
      config = {
        services.bootvine.enable = true;
        boot.consoleLogLevel = 3;
      };
    };
    # Systemd-boot
    nixos-systemd-boot = {...}: {
      key = "nixos-systemd-boot#nixos";
      config = {
        # Systemd-boot settings
        # Not currently used, but can switch to in the future
        boot.loader.systemd-boot = {
          enable = true;
          edk2-uefi-shell = {
            enable = true;
            sortKey = "y_edk2-uefi-shell";
          };
          memtest86 = {
            enable = true;
            sortKey = "z_memtest86";
          };
          netbootxyz = {
            enable = true;
            sortKey = "x_netbookxyz";
          };
        };
      };
    };
  };
}
