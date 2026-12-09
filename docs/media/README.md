# Media

Guide on how media is controlled and distributed across my computers.

## General

The general context about media usage is that; I want to have a central,
non-user owned source of media; that's then either provided with local services
or sent to individual users seperately.

Currently, [Od-Ata](../hosts/od-ata.md) is the planned host for the media master source.
In the future, I want to move my media to a NAS.

General planned setup for media is the root media directory in `od-ata`.

```
  /srv/                     # Od-Ata local directory
  ├── download              # Local (always) directory for active downloads
  └── media                 # Entry location for media files
      ├── inbox/<class>/            # shared inbox for future automatic imports
      ├── torrents/<category>/      # completed downloads
      ├── audio/
      ├── video/
      └── image/
```

The purpose for this directory structure is that `/srv/media` in the future
can be a network mount instead of using `od-ata` SSD; and the transition would be easy.
