from __future__ import annotations

from collections import defaultdict

from beets import plugins
from beets.library import Item, Library

from beetsplug.wolframite import WolframitePlugin, fields


def test_album_database_change_uses_native_item_inheritance(
    tmp_path,
    monkeypatch,
) -> None:
    monkeypatch.setattr(plugins.BeetsPlugin, "_raw_listeners", defaultdict(list))
    monkeypatch.setattr(plugins.BeetsPlugin, "listeners", defaultdict(list))
    monkeypatch.setattr(fields, "register_media_fields", lambda _plugin: None)

    WolframitePlugin()
    library = Library(
        path=tmp_path / "library.db",
        directory=str(tmp_path / "music"),
    )
    item = Item(
        path=tmp_path / "track.flac",
        album="Album",
        albumartist="Artist",
        artist="Artist",
        title="Track",
    )

    album = library.add_album([item])
    album["collection"] = "Archive"
    album.store()

    stored_item = library.items().get()
    assert stored_item is not None
    assert stored_item.get("collection", with_album=False) == "Archive"


def test_partial_store_accepts_wolframite_flexible_fields(tmp_path) -> None:
    fields.install_store_compatibility()
    library = Library(
        path=tmp_path / "library.db",
        directory=str(tmp_path / "music"),
    )
    item = Item(path=tmp_path / "track.flac", title="Track")
    library.add(item)

    item["collection"] = "Archive"
    item.store(fields={"collection"})

    assert item.id is not None
    stored_item = library.get_item(item.id)
    assert stored_item is not None
    assert stored_item.get("collection", with_album=False) == "Archive"


def test_partial_store_defers_unselected_custom_fields(tmp_path) -> None:
    fields.install_store_compatibility()
    library = Library(
        path=tmp_path / "library.db",
        directory=str(tmp_path / "music"),
    )
    item = Item(path=tmp_path / "track.flac", title="Track")
    library.add(item)
    item["collection"] = "Archive"
    item["mood"] = ["heavy"]

    item.store(fields={"collection"})

    assert item.id is not None
    stored_item = library.get_item(item.id)
    assert stored_item is not None
    assert stored_item.get("collection", with_album=False) == "Archive"
    assert stored_item.get("mood", with_album=False) is None
    assert "mood" in item._dirty
