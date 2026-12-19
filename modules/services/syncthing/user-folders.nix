# Syncthing; folder information is collected in a attribute
{
  den,
  lib,
  flib,
  ...
}: {
  den = {
    # User schema additions
    schema.user = {
      includes = [
        den.aspects.syncthing.policies.user-node-folder-collection
        den.aspects.syncthing.policies.user-node-global-folder-dispatch
      ];
      # Hook into user mediaDirs to enable syncthing metadata emission
      imports = [
        ({config, ...}: {
          options.mediaDirs = lib.mkOption {
            type = lib.types.nullOr (lib.types.attrsOf (
              lib.types.submodule ({name, ...}: {
                options.sync = lib.mkOption {
                  default = {};
                  description = "Syncthing settings for this media folder";
                  type = lib.types.submodule {
                    options = {
                      enable = lib.mkOption {
                        type = lib.types.bool;
                        default = false;
                        description = "Sync this media folder with Syncthing";
                      };
                      id = lib.mkOption {
                        type = lib.types.str;
                        default = "${config.userName}-${name}";
                        readOnly = true;
                        description = "Internal folder ID name used by syncthing";
                      };
                      label = lib.mkOption {
                        type = lib.types.str;
                        default = "${flib.capitalize name} (${flib.capitalize config.userName})";
                        readOnly = true;
                        description = "Display label used by syncthing for this folder";
                      };
                      ignore = lib.mkOption {
                        default = {};
                        description = "Ignore pattern usage for this folder";
                        type = lib.types.submodule {
                          options = {
                            enable = lib.mkOption {
                              default = true;
                              description = "Whether to enable creating .stignore file";
                              type = lib.types.bool;
                            };
                            external = lib.mkOption {
                              default = false;
                              description = "Whether to enable external file inclusion";
                              type = lib.types.bool;
                            };
                            text = lib.mkOption {
                              default = [];
                              description = "Lines to include";
                              type = lib.types.oneOf [
                                lib.types.lines
                                (lib.types.listOf lib.types.str)
                              ];
                              apply = value:
                                if builtins.isList value
                                then value
                                else if value == ""
                                then []
                                else
                                  value
                                  |> lib.removeSuffix "\n"
                                  |> lib.splitString "\n";
                            };
                          };
                        };
                      };
                      type = lib.mkOption {
                        type = lib.types.enum [
                          "sendreceive"
                          "sendonly"
                          "receiveonly"
                          "receiveencrypted"
                        ];
                        default = "sendreceive";
                        description = "Syncthing folder type";
                      };
                      versioning = lib.mkOption {
                        type = lib.types.nullOr (lib.types.submodule {
                          freeformType = lib.types.attrsOf lib.types.anything;
                          options.type = lib.mkOption {
                            type = lib.types.enum [
                              "external"
                              "simple"
                              "trashcan"
                              "staggered"
                            ];
                          };
                        });
                        default = {
                          type = "trashcan";
                          params.cleanoutDays = "100";
                        };
                        description = "Versioning settings for this media folder";
                      };
                    };
                  };
                };
              })
            ));
          };
        })
      ];
    };

    aspects.syncthing = {
      policies = {
        # Global share folder
        user-node-global-folder-dispatch = {user, ...}:
          lib.optional
          (user.syncthing.enable && user.syncthing.globalShare)
          (den.lib.policy.include den.aspects.syncthing._.user-node._.global-share);
        # Pipe collection
        user-node-folder-collection = {user, ...}:
          lib.optional
          user.syncthing.enable
          ( # Collect all relevant folders across the fleet to this scope
            den.lib.policy.pipe.from
            den.attributes.syncthing-folders
            [
              (
                den.lib.policy.pipe.collectAll
                ({user, ...}: user.syncthing.enable)
              )
              den.lib.policy.pipe.withProvenance
            ]
          );
      };

      provides.user-node = {
        # Always do the media folders dispatch
        includes = [
          den.aspects.syncthing._.user-node._.media-folders
        ];

        # Global share folder aspect
        provides.global-share = {
          host,
          user,
          ...
        }: {
          name = "syncthing/user-node/global-share(${user.userName}@${host.name})";
          homeManager = {
            syncthing-devices,
            pkgs,
            lib,
            ...
          }: let
            sharePath =
              if pkgs.stdenv.hostPlatform.isDarwin
              then "Syncthing"
              else "Shared/Syncthing";
          in {
            # Add global share folder to this node
            services.syncthing.settings.folders.global-share = {
              id = "global-share";
              label = "Syncthing Global Share";
              enable = true;
              path = "~/${sharePath}";
              type = "sendreceive";
              versioning = {
                type = "staggered";
                # One week
                params.maxAge = builtins.toString (7 * 24 * 60 * 60);
              };
              # Share to all nodes with global share turned on
              devices =
                syncthing-devices
                |> builtins.filter (q: q.value.globalShare or false)
                |> builtins.map (q: q.value.label)
                |> lib.lists.unique;
            };

            # Create stignore file at location
            home = {
              file.globalShareStignore = {
                target = "${sharePath}/.stignore";
                text = ''
                  // Ignore file for global syncthing share directory
                  // Managed by home-manager
                  // - Host:    ${host.name}
                  // - User:    ${user.userName}
                  // - Node:    ${user.syncthing.label}
                  // - Folder:  global-share

                  // Do not ignore any extra stignore files; these get synced
                  /.stignore.hm-backup
                  !/.stignore.*
                  // Host-specific ignore file (created empty if missing)
                  #include .stignore.${host.name}.${user.userName}

                  // No VCS stuff ever
                  (?d).git
                  (?d).gitmodules
                  (?d).jj

                  // OS related

                  // Nix and dev tooling that might appear around
                  (?i)*.lock
                  .direnv
                  result

                  // Files that I use for different things around
                  (?i)keep
                  (?i).keep
                  (?i).nomedia
                  (?i).*ignore

                  // Trash-cli actions move files here
                  .Trash-*
                  // No thumbnails
                  .thumbnails
                  .thumbnails/**
                  // MacOS stuff
                  (?d).DS_Store
                  .localized
                '';
              };

              activation.globalSharedStignore =
                lib.hm.dag.entryBetween
                ["linkGeneration"]
                ["writeBoundary"]
                ''
                  path="$HOME/${sharePath}/.stignore.${host.name}.${user.userName}"

                  if [[ ! -e "$path" && ! -L "$path" ]]; then
                    $DRY_RUN_CMD mkdir -p "$(dirname "$path")"
                    $DRY_RUN_CMD touch "$path"
                  fi
                '';
            };
          };
        };

        provides.media-folders = {
          host,
          user,
          ...
        }: {
          # Collision protection
          name = "syncthing/user-node/media-folders(${user.userName}@${host.name})";

          # Emit our nodes' folders to the folders attribute
          syncthing-folders = {lib, ...}:
            if user.mediaDirs == null
            then []
            else
              user.mediaDirs
              |> lib.filterAttrs (_: dir: dir.sync.enable)
              |> lib.mapAttrsToList (name: dir: {
                # Required metadata, attribute resolution will use this info
                type = "media";
                # Media type folders should just pass through their mediaDir option
                # And their location
                # Ownership etc. will be determined from provenence data
                mediaDir = name;
                # (Don't need this) location = "${user.homeDirectory}/${dir.location}";
              });

          # Establish folders to share. all should be connected with provenance
          homeManager = {
            syncthing-folders,
            lib,
            ...
          }: let
            # Specifically get the media folders in this scope
            mediaFolders =
              syncthing-folders
              # Filter to items that has provenance
              |> lib.filter (f: ((f ? value) && (f ? source)))
              # Filter to items of type media, and of this user
              |> lib.filter (f: (
                (f.value.type == "media")
                && (f.source.user.userName == user.userName)
              ))
              # Morph into an attrset keyed by folder id
              |> builtins.groupBy (q: q.source.user.mediaDirs."${q.value.mediaDir}".sync.id)
              # We have <id> = [ {folderattribute1} {folderattribute2}]
              # Morph each attribute list to valid syncthing setttings
              |> lib.mapAttrs (id: mediaList: (
                let
                  refAttribute = builtins.head mediaList;
                  refFolder = refAttribute.source.user.mediaDirs.${refAttribute.value.mediaDir};
                  localAttribute =
                    lib.findFirst
                    (q: q.source.host.name == host.name)
                    null
                    mediaList;
                  localFolder =
                    if localAttribute != null
                    then localAttribute.source.user.mediaDirs.${localAttribute.value.mediaDir}
                    else null;
                in (
                  {
                    # Redundant, but make it explicit
                    inherit id;
                    # Inherit joint values
                    inherit (refAttribute.value) mediaDir;
                    inherit (refFolder.sync) label;
                    # List of nodes this folder is shared with
                    devices = lib.mkDefault (
                      mediaList
                      |> lib.map (q: q.source.user.syncthing.label)
                      |> lib.unique
                    );
                    # Whether this folder is enabled on this host or not
                    enable =
                      lib.any
                      (q: q.source.host.name == host.name)
                      mediaList;
                    # Realization path
                    path =
                      if localFolder != null
                      then "${user.homeDirectory}/${localFolder.location}"
                      else "~/Syncthing/${flib.capitalize refAttribute.value.mediaDir}";
                  }
                  // (lib.optionalAttrs (localFolder != null) {
                    # Get additional data
                    inherit (localFolder) location;
                    inherit (localFolder.sync) type versioning ignore;
                  })
                )
              ));
          in {
            # Put syncthing folders into our config; ignore is not in hm so filter out
            services.syncthing.settings.folders =
              lib.mapAttrs
              (_: v: builtins.removeAttrs v ["location" "ignore" "mediaDir"])
              mediaFolders;

            # Create default ignore files at target locations
            home = {
              # Create the stignore file
              file =
                mediaFolders
                |> lib.filterAttrs (_: v: (v.enable or false))
                |> lib.filterAttrs (_: v: (v.ignore.enable or false))
                |> lib.mapAttrs' (
                  _: v: (
                    lib.nameValuePair
                    "${v.mediaDir}-stignore"
                    {
                      target = "${v.location}/.stignore";
                      text = ''
                        // Global stignore for ${v.label}
                        // Managed by home-manager
                        // - Host:    ${host.name}
                        // - User:    ${user.userName}
                        // - Node:    ${user.syncthing.label}
                        // - Folder:  ${v.id}

                        // Do not ignore any extra stignore files
                        /.stignore.hm-backup
                        !/.stignore.*
                        ${
                          if v.ignore.external
                          then ''
                            // Host-specific ignore file
                            #include .stignore.${host.name}
                          ''
                          else ""
                        }

                        // No thumbnails
                        .thumbnails
                        .thumbnails/**

                        // No VCS
                        (?d).git
                        (?d).gitmodules
                        (?d).jj

                        // OS Junk
                        .Trash-*
                        (?d).DS_Store
                        .localized

                        // Ignore lines set by home-manager for this node
                        // BEGIN (ignore lines for [${v.id}] @ [${user.syncthing.label}])

                        ${lib.concatStringsSep "\n" v.ignore.text}

                        // END   (ignore lines for [${v.id}] @ [${user.syncthing.label}])
                      '';
                    }
                  )
                );
              # For files that want an external ignore file too; generate it
              activation =
                mediaFolders
                |> lib.filterAttrs (_: v: (v.enable or false))
                |> lib.filterAttrs (_: v: (v.ignore.enable or false))
                |> lib.filterAttrs (_: v: (v.ignore.external or false))
                |> lib.mapAttrs' (
                  _: v: (
                    lib.nameValuePair
                    "${v.mediaDir}-stignore"
                    (
                      lib.hm.dag.entryBetween
                      ["linkGeneration"]
                      ["writeBoundary"]
                      ''
                        path="$HOME/${v.location}/.stignore.${host.name}"

                        if [[ ! -e "$path" && ! -L "$path" ]]; then
                          $DRY_RUN_CMD mkdir -p "$(dirname "$path")"
                          $DRY_RUN_CMD touch "$path"
                        fi
                      ''
                    )
                  )
                );
            };
          };
        };
      };
    };
  };
}
