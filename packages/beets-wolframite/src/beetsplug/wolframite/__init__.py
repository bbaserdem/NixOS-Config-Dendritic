"""Wolframite beets plugin."""

from __future__ import annotations

from typing import Any, cast

from beets.plugins import BeetsPlugin

from . import alternatives, fields, templates


class WolframitePlugin(BeetsPlugin):
    """Personal beets plugin for Wolframite library conventions."""

    item_types = fields.ITEM_TYPES
    album_types = fields.ALBUM_TYPES

    def __init__(self) -> None:
        super().__init__()

        self._updated_alternatives: set[str] = set()
        self.register_listener(
            cast(Any, "alternatives.item_updated"),
            self._queue_alternative_playlists,
        )

        fields.install_store_compatibility()
        fields.register_media_fields(self)

        self.template_fields["tracknumber"] = templates.tracknumber
        self.template_fields["trackdate"] = templates.date
        self.template_fields["artistinitial"] = templates.initial
        self.template_fields["division"] = templates.division
        self.album_template_fields["albumdate"] = templates.date
        self.album_template_fields["artistinitial"] = templates.initial
        self.album_template_fields["albumdivision"] = templates.division

    def _queue_alternative_playlists(self, collection: str, **_kwargs) -> None:
        self._updated_alternatives.add(collection)
        self.register_listener("cli_exit", self._sync_alternative_playlists)

    def _sync_alternative_playlists(self, lib) -> None:
        for collection in sorted(self._updated_alternatives):
            alternatives.sync_collection_playlists(self, lib, collection)
        self._updated_alternatives.clear()
