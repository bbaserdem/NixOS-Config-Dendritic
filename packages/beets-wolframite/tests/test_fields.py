from __future__ import annotations

from beets.dbcore import types

from beetsplug.wolframite import fields


def test_mood_is_multivalue_on_items_and_albums() -> None:
    assert fields.ALBUM_TYPES["mood"] is types.MULTI_VALUE_DSV
    assert fields.ITEM_TYPES["mood"] is types.MULTI_VALUE_DSV


def test_lossy_is_database_only() -> None:
    assert fields.ALBUM_TYPES["lossy"] is types.BOOLEAN
    assert fields.ITEM_TYPES["lossy"] is types.BOOLEAN
    assert "lossy" not in fields.MEDIA_FIELDS


def test_media_fields_include_only_synced_metadata() -> None:
    assert set(fields.MEDIA_FIELDS) == {
        "collection",
        "mood",
        "introducer",
    }


def test_mood_mp3_field_splits_id3v23_values() -> None:
    mood = fields.MEDIA_FIELDS["mood"]
    mp3_style = next(
        style
        for style in mood._styles
        if isinstance(style, fields.mediafile.MP3ListDescStorageStyle)
    )
    assert mp3_style.split_v23
