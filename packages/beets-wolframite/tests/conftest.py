from __future__ import annotations

from collections.abc import Iterator

import pytest
from beets import config


@pytest.fixture(autouse=True)
def beets_config(tmp_path, monkeypatch) -> Iterator[None]:
    """Give every test beets' default config, isolated from the user's."""
    monkeypatch.setenv("BEETSDIR", str(tmp_path / "beetsdir"))
    config.clear()
    config.read(user=False, defaults=True)
    yield
    config.clear()
