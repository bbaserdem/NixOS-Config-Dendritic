# Beets Wolframite

Personal beets plugin for metadata fields, path templates, and playlist
synchronization for beets-alternatives collections.

## Fields

The database stores `collection`, `lossy`, `mood`, and `introducer` on both
items and albums.

`collection`, `mood`, and `introducer` also round-trip through media-file tags.
`lossy` is database-only because it controls generated alternatives subsets.

## Templates

- `$tracknumber`: disc-aware, padded track number.
- `$trackdate`, `$albumdate`: most specific of `YYYY`, `YYYY-MM`, `YYYY-MM-DD`.
- `$artistinitial`: initial bucket of the album artist, `@` for various artists.
- `$division`, `$albumdivision`: one subdirectory per album, chosen from `albumtypes`;
  - Singles
  - EPs
  - Remixes
  - Live
  - Demos
  - Streams
  - Compilations

## Alternatives playlists

After beets-alternatives updates a collection, the plugin also creates m3u copies
from the existing playlists to the target directory.
