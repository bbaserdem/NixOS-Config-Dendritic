# Setup the music syncthing folder
{lib, ...}: let
  dirName = "music";
in {
  den = let
    mobileStignore = ''
      // Get the mobile directory only
      /Mobile/.mpdignore
      !/Mobile/*.m3u
      !/Mobile/*
      !/Mobile/**

      // Ignore everything else
      /*
    '';
  in {
    # Establish defaults for wolframite user
    users.wolframite.mediaDirs.${dirName} = {
      sync = {
        # TODO: We are working on this; turn off for now
        enable = lib.mkDefault false;
        ignore = {
          external = lib.mkDefault false;
          text = ''
            // Ignore mpdignore files; we do this with home-manager
            .mpdignore

            // Apple bullshit; recurses
            /Music
            /Music/*
          '';
        };
      };
    };

    # Host specific config
    hosts =
      {
        erlik = {
          enable = false;
          ignore.text = mobileStignore;
        };
        yertengri = {enable = false;};
        od-ata = {enable = false;};
        yel-ana = {enable = false;};
        su-ana = {
          enable = false;
          ignore.text = mobileStignore;
        };
      }
      |> lib.mapAttrs (_: v: {users.wolframite.mediaDirs.${dirName}.sync = v;});
  };
}
