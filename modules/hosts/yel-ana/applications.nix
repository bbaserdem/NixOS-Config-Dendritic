# System applications for yel-ana, available on all users
{den, ...}: {
  den = {
    aspects.yel-ana = {
      includes = with den.aspects; [
        # Audio applications
        audio
        audio._.tenacity
        audio._.musescore
        audio._.fluidsynth
        audio._.strawberry
        audio._.mpd
        audio._.rescrobbled
        # Desktop apps
        desktop._.keepassxc
        desktop._.kdeconnect
        desktop._.mango
        desktop._.noctalia
        # Documents
        documents
        documents._.calibre
        documents._.okular
        # TODO: Broken on nixpkgs; check if fixed
        documents._.zotero
        documents._.foliate
        documents._.newsboat
        documents._.obsidian
        documents._.libreoffice
        documents._.zathura
        # Images
        image
        image._.gwenview
        image._.gimp
        # Networking
        networking
        networking._.discord
        networking._.remmina
        networking._.signal
        networking._.slack
        networking._.zoom
        networking._.ferdium
        # Video
        video
        video._.editing
        video._.transcoding
        video._.yt-dlp
        video._.mpv
        video._.obs
      ];
    };
  };
}
