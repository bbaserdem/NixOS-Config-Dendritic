# Universal shell prompt
{
  inputs,
  den,
  lib,
  ...
}: {
  den = {
    # Schema registry
    schema = {
      host.includes = [den.aspects.shell.policies.starship-host-dispatch];
      user.includes = [den.aspects.shell.policies.starship-user-dispatch];
    };

    aspects.shell = {
      policies = {
        starship-host-dispatch = {host, ...}:
          lib.optional
          host.shell.extras
          (den.lib.policy.include den.aspects.shell._.starship);
        starship-user-dispatch = {host, ...}:
          lib.optional
          host.shell.extras
          (den.lib.policy.include den.aspects.shell._.starship._.to-users);
      };

      provides.starship = {
        name = "shell/starship";
        nixos = {...}: {
          imports = [
            inputs.self.modules.generic.shell-starship
            inputs.self.modules.nixos.shell-starship
          ];
        };
        provides.to-users = {
          host,
          user,
        }: {
          name = "shell/starship(${user.userName}@${host.name})";
          homeManager = {...}: {
            imports = [
              inputs.self.modules.generic.shell-starship
              inputs.self.modules.homeManager.shell-starship
            ];
          };
        };
      };
    };
  };

  # Modules
  flake.modules = {
    # Generic for both nixos and *home-manager*
    generic.shell-starship = {
      pkgs,
      lib,
      ...
    }: {
      key = "shell-starship#generic";
      config = {
        programs.starship = {
          enable = true;
          package = pkgs.starship;
          # Presets loaded
          presets = [
            #"jetpack"
            "nerd-font-symbols"
          ];
          settings = {
            follow_symlinks = true;
            # TODO: replace format with "$shell$all" once vcs module is default
            format = lib.concatStrings [
              # Shell icon module; if enabled
              "$shell"
              # Starship 1.28's $all doesn't use vcs module; we redefine it here
              "$username$hostname$localip$shlvl$singularity$kubernetes$nats"
              "$directory$vcsh$vcs"
              "$docker_context$package"
              "$bun$c$cmake$cobol$cpp$daml$dart$deno$dotnet$elixir$elm$erlang"
              "$fennel$fortran$gleam$golang$gradle$haskell$haxe$helm$java$julia"
              "$kotlin$lua$maven$mojo$nim$nodejs$ocaml$odin$opa$perl$php$pulumi"
              "$purescript$python$quarto$raku$rlang$red$ruby$rust$scala$solidity"
              "$swift$terraform$typst$vlang$vagrant$xmake$zig$buf"
              "$guix_shell$nix_shell$conda$pixi$meson$spack$memory_usage"
              "$aws$gcloud$openstack$azure$scaleway$direnv$env_var$mise$crystal"
              "$custom$sudo$cmd_duration$line_break$jobs$battery$time$status"
              "$container$netns$os$character"
            ];
            # Shell icons; though I think I prefer not having this
            shell = {
              disabled = true;
              bash_indicator = " ";
              zsh_indicator = "󱉸 ";
              fish_indicator = "󰈺 ";
              powershell_indicator = " ";
              ion_indicator = " ";
              style = "cyan";
            };
            # Disable unused
            buf.disabled = true;
            cobol.disabled = true;
            conda.disabled = true;
            crystal.disabled = true;
            daml.disabled = true;
            dart.disabled = true;
            dotnet.disabled = true;
            fortran.disabled = true;
            gleam.disabled = true;
            haxe.disabled = true;
            helm.disabled = true;
            mojo.disabled = true;
            solidity.disabled = true;
            spack.disabled = true;
            vcsh.disabled = true;
            # Enable used
            direnv = {
              disabled = false;
            };
            memory_usage = {
              disabled = false;
            };
            os = {
              disabled = true; # Prefer this to be off actually
            };
            sudo = {
              disabled = false;
            };
            vcs = {
              disabled = false;
              order = [
                "jj"
                "git"
                "hg"
                "pijul"
                "fossil"
              ];
            };
          };
        };
      };
    };
    # Some options are nixos-only
    nixos.shell-starship = {...}: {
      key = "shell-starship#nixos";
      config = {
        programs.starship = {
          interactiveOnly = true;
          transientPrompt = {
            enable = false;
          };
        };
      };
    };
    # Some options are home-manager only
    homeManager.shell-starship = {...}: {
      key = "shell-starship#homeManager";
      config = {
        programs.starship = {
          enableInteractive = true;
          enableTransience = false;
          # Shell integrations in home-manager module only
          enableBashIntegration = true;
          enableZshIntegration = true;
          enableFishIntegration = true;
          enableNushellIntegration = true;
          enableIonIntegration = true;
        };
      };
    };
  };
}
