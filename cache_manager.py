"""Optional JSON cache with atomic writes and graceful corrupt-cache recovery."""
import json
import os
from pathlib import Path

CACHE_FILE = "local_cache.json"


def save_cache(data):
    path = Path(CACHE_FILE)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(json.dumps(data), encoding="utf-8")
    os.replace(temporary, path)


def load_cache():
    try:
        return json.loads(Path(CACHE_FILE).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
