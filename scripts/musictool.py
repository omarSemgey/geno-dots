#!/usr/bin/env python3
"""Tag, filename and sidecar-lyrics edits for the music player. Prints one JSON object."""
import json, os, sys
import mutagen

COMMON = ["title", "artist", "album", "albumartist", "date", "genre", "tracknumber"]
HIDDEN = {"metadata_block_picture", "coverart"}

def lrc_path(path):
    return os.path.splitext(path)[0] + ".lrc"

OFFSETS = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "quickshell-player", "offsets.json")

def load_offsets():
    try:
        with open(OFFSETS, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return {}

def store_offsets(data):
    os.makedirs(os.path.dirname(OFFSETS), exist_ok=True)
    with open(OFFSETS + ".tmp", "w", encoding="utf-8") as f:
        json.dump(data, f)
    os.replace(OFFSETS + ".tmp", OFFSETS)

def set_offset(path, seconds):
    data, value = load_offsets(), round(float(seconds), 3)
    if value:
        data[path] = value
    else:
        data.pop(path, None)
    store_offsets(data)
    return {"offset": value}

def open_audio(path):
    audio = mutagen.File(path, easy=True)
    if audio is None:
        raise ValueError("Unsupported audio file")
    return audio

def tags_of(audio):
    return {k: "; ".join(map(str, v)) for k, v in (audio.tags or {}).items() if k.lower() not in HIDDEN}

def read(path):
    audio = open_audio(path)
    name, ext = os.path.splitext(os.path.basename(path))
    tags = tags_of(audio)
    ordered = {k: tags.pop(k, "") for k in COMMON}
    ordered.update(sorted(tags.items()))
    return {"name": name, "ext": ext, "duration": audio.info.length, "tags": ordered, "lrc": os.path.exists(lrc_path(path))}

def save(path, payload):
    data = json.loads(payload)
    name = data["name"].strip()
    if not name or "/" in name or name.startswith("."):
        raise ValueError("That filename is not allowed")
    target = os.path.join(os.path.dirname(path), name + os.path.splitext(path)[1])
    if target != path and os.path.exists(target):
        raise ValueError("A file with that name already exists")
    audio = open_audio(path)
    if audio.tags is None:
        audio.add_tags()
    old, changed = tags_of(audio), False
    for key, value in data["tags"].items():
        value = value.strip()
        if value == old.get(key, ""):
            continue
        if value:
            try:
                audio[key] = [value]
            except (KeyError, ValueError):
                raise ValueError(f"This file type has no '{key}' tag")
        else:
            del audio[key]
        changed = True
    if changed:
        audio.save()
    if target != path:
        os.rename(path, target)
        offsets = load_offsets()
        if path in offsets:
            offsets[target] = offsets.pop(path)
            store_offsets(offsets)
        if os.path.exists(lrc_path(path)) and not os.path.exists(lrc_path(target)):
            os.rename(lrc_path(path), lrc_path(target))
    return {"path": target}

def write_lyrics(path, text):
    if not text.strip():
        raise ValueError("No lyrics to save")
    with open(lrc_path(path), "w", encoding="utf-8") as f:
        f.write(text.strip() + "\n")
    return {"ok": True}

def import_lyrics(path, source):
    source = os.path.expanduser(source.strip().removeprefix("file://"))
    with open(source, encoding="utf-8-sig", errors="replace") as f:
        return write_lyrics(path, f.read(200_000))

def remove_lyrics(path):
    if os.path.exists(lrc_path(path)):
        os.remove(lrc_path(path))
    return {"ok": True}

if __name__ == "__main__":
    commands = {"read": read, "save": save, "lyrics-set": write_lyrics, "lyrics-import": import_lyrics, "lyrics-rm": remove_lyrics, "offset": set_offset}
    try:
        print(json.dumps(commands[sys.argv[1]](*sys.argv[2:])))
    except Exception as e:
        print(json.dumps({"error": str(e)}))
