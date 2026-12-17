#!/usr/bin/env python3
"""
ACinema Home Media Server (Zero-dependency Python 3 server for your family LAN)

Usage:
    python server/acinema_server.py "C:\\Users\\YourName\\Videos" --port 8080

Folder structure supported:
  - Top-level video files (.mp4, .m4v, .mkv, .webm) become Movies.
  - Subfolders containing video files become TV Series (sorted into episodes).
  - Optional cover image beside a movie or inside a series folder
    (poster.jpg / poster.png / cover.jpg) is automatically used as artwork!

Then open ACinema on your Android TV -> Settings -> Home PC Server ->
enter http://<YOUR-PC-IP>:8080 and press Save & Connect.
"""

import argparse
import hashlib
import json
import mimetypes
import os
import re
import socket
import urllib.parse
import urllib.request
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

VIDEO_EXTENSIONS = {".mp4", ".m4v", ".webm", ".mkv", ".mov"}
IMAGE_NAMES = ("poster.jpg", "poster.png", "cover.jpg", "cover.png", "folder.jpg")
TMDB_CACHE: dict[str, dict | None] = {}


def lookup_tmdb(title: str, year: int, api_key: str) -> dict | None:
    if not api_key:
        return None
    cache_key = f"{title.lower()}|{year}"
    if cache_key in TMDB_CACHE:
        return TMDB_CACHE[cache_key]
    try:
        params = urllib.parse.urlencode(
            {"api_key": api_key, "query": title, "include_adult": "false"}
        )
        url = f"https://api.themoviedb.org/3/search/movie?{params}"
        with urllib.request.urlopen(url, timeout=6) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        results = data.get("results") or []
        if not results:
            TMDB_CACHE[cache_key] = None
            return None
        first = results[0]
        poster = first.get("poster_path")
        backdrop = first.get("backdrop_path")
        info = {
            "overview": first.get("overview") or "",
            "rating": round(float(first.get("vote_average") or 8.0), 1),
            "posterUrl": f"https://image.tmdb.org/t/p/w500{poster}" if poster else None,
            "backdropUrl": f"https://image.tmdb.org/t/p/w1280{backdrop}" if backdrop else None,
        }
        TMDB_CACHE[cache_key] = info
        return info
    except Exception:
        TMDB_CACHE[cache_key] = None
        return None


def get_local_ip() -> str:
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(("8.8.8.8", 80))
            return s.getsockname()[0]
    except Exception:
        return "127.0.0.1"


def clean_title(raw: str) -> str:
    title = re.sub(r"[._]+", " ", raw)
    title = re.sub(r"\s*\(\d{4}\)\s*", " ", title)
    return re.sub(r"\s+", " ", title).strip()


def extract_year(raw: str) -> int:
    match = re.search(r"(19\d{2}|20\d{2})", raw)
    return int(match.group(1)) if match else 2024


def stable_id(rel_path: str) -> str:
    return "pc_" + hashlib.md5(rel_path.encode("utf-8")).hexdigest()[:12]


def find_poster(directory: Path, stem: str | None = None) -> Path | None:
    if stem:
        for ext in (".jpg", ".jpeg", ".png", ".webp"):
            candidate = directory / f"{stem}{ext}"
            if candidate.exists():
                return candidate
    for name in IMAGE_NAMES:
        candidate = directory / name
        if candidate.exists():
            return candidate
    return None


def build_catalog(root: Path, tmdb_key: str = "") -> list[dict]:
    items = []
    if not root.exists():
        return items

    # 1. Top-level movies (sorted newest file first so new additions appear on top!)
    entries = sorted(
        root.iterdir(),
        key=lambda p: p.stat().st_mtime if p.exists() else 0,
        reverse=True,
    )
    for entry in entries:
        if entry.is_file() and entry.suffix.lower() in VIDEO_EXTENSIONS:
            rel = entry.relative_to(root).as_posix()
            title = clean_title(entry.stem)
            year = extract_year(entry.stem)
            poster = find_poster(root, entry.stem)
            poster_url = (
                "/media/" + urllib.parse.quote(poster.relative_to(root).as_posix())
                if poster
                else None
            )
            tmdb = lookup_tmdb(title, year, tmdb_key)
            final_poster = poster_url or (tmdb.get("posterUrl") if tmdb else None)
            final_backdrop = (tmdb.get("backdropUrl") if tmdb else None) or final_poster
            items.append(
                {
                    "id": stable_id(rel),
                    "title": title,
                    "overview": (tmdb.get("overview") if tmdb and tmdb.get("overview") else None)
                    or f"Streaming from your family computer ({entry.name}).",
                    "type": "movie",
                    "genres": ["Family Library"],
                    "year": year,
                    "maturityRating": "PG",
                    "durationMinutes": 95,
                    "rating": (tmdb.get("rating") if tmdb else None) or 8.5,
                    "posterUrl": final_poster,
                    "backdropUrl": final_backdrop,
                    "streamUrl": "/media/" + urllib.parse.quote(rel),
                    "isKidsFriendly": True,
                    "isFeatured": len(items) < 2,
                    "sourceLabel": "Home PC",
                }
            )

    # 2. Subfolders as TV Series or Movie folders (newest first)
    for folder in entries:
        if not folder.is_dir() or folder.name.startswith("."):
            continue
        videos = sorted(
            p
            for p in folder.rglob("*")
            if p.is_file() and p.suffix.lower() in VIDEO_EXTENSIONS
        )
        if not videos:
            continue

        poster = find_poster(folder)
        poster_url = (
            "/media/" + urllib.parse.quote(poster.relative_to(root).as_posix())
            if poster
            else None
        )

        if len(videos) == 1:
            video = videos[0]
            rel = video.relative_to(root).as_posix()
            items.append(
                {
                    "id": stable_id(rel),
                    "title": clean_title(folder.name),
                    "overview": f"Streaming from your family library ({video.name}).",
                    "type": "movie",
                    "genres": ["Family Library"],
                    "year": extract_year(folder.name),
                    "maturityRating": "PG",
                    "durationMinutes": 95,
                    "rating": 8.5,
                    "posterUrl": poster_url,
                    "backdropUrl": poster_url,
                    "streamUrl": "/media/" + urllib.parse.quote(rel),
                    "isKidsFriendly": True,
                    "isFeatured": len(items) < 2,
                    "sourceLabel": "Home PC",
                }
            )
        else:
            episodes = []
            for idx, video in enumerate(videos, start=1):
                rel = video.relative_to(root).as_posix()
                se_match = re.search(r"[Ss](\d+)[Ee](\d+)", video.stem)
                season_num = int(se_match.group(1)) if se_match else 1
                ep_num = int(se_match.group(2)) if se_match else idx
                episodes.append(
                    {
                        "id": stable_id(rel),
                        "seasonNumber": season_num,
                        "episodeNumber": ep_num,
                        "title": clean_title(video.stem),
                        "overview": f"Episode {ep_num} from {clean_title(folder.name)}.",
                        "durationMinutes": 30,
                        "streamUrl": "/media/" + urllib.parse.quote(rel),
                        "thumbnailUrl": poster_url,
                    }
                )
            items.append(
                {
                    "id": stable_id(folder.name),
                    "title": clean_title(folder.name),
                    "overview": f"{len(episodes)} episodes hosted on your family PC.",
                    "type": "series",
                    "genres": ["Family Library", "Series"],
                    "year": extract_year(folder.name),
                    "maturityRating": "PG",
                    "durationMinutes": 30 * len(episodes),
                    "rating": 8.7,
                    "posterUrl": poster_url,
                    "backdropUrl": poster_url,
                    "episodes": episodes,
                    "isKidsFriendly": True,
                    "isFeatured": len(items) < 2,
                    "sourceLabel": "Home PC",
                }
            )
    return items


def make_handler(media_root: Path, tmdb_key: str = ""):
    class ACinemaHandler(BaseHTTPRequestHandler):
        def _send_cors(self):
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Headers", "Range, Authorization")

        def do_OPTIONS(self):
            self.send_response(HTTPStatus.NO_CONTENT)
            self._send_cors()
            self.end_headers()

        def do_GET(self):
            parsed = urllib.parse.urlparse(self.path)
            if parsed.path in ("/", "/api/catalog.json"):
                catalog = build_catalog(media_root, tmdb_key=tmdb_key)
                body = json.dumps({"items": catalog}, indent=2).encode("utf-8")
                self.send_response(HTTPStatus.OK)
                self._send_cors()
                self.send_header("Content-Type", "application/json; charset=utf-8")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)
                return

            if parsed.path.startswith("/media/"):
                rel_path = urllib.parse.unquote(parsed.path[len("/media/") :])
                target = (media_root / rel_path).resolve()
                try:
                    target.relative_to(media_root.resolve())
                except ValueError:
                    self.send_error(HTTPStatus.FORBIDDEN)
                    return

                if not target.exists() or not target.is_file():
                    self.send_error(HTTPStatus.NOT_FOUND)
                    return

                self._serve_file_with_ranges(target)
                return

            self.send_error(HTTPStatus.NOT_FOUND)

        def _serve_file_with_ranges(self, file_path: Path):
            file_size = file_path.stat().st_size
            content_type, _ = mimetypes.guess_type(str(file_path))
            content_type = content_type or "application/octet-stream"

            range_header = self.headers.get("Range")
            start = 0
            end = file_size - 1
            status = HTTPStatus.OK

            if range_header and range_header.startswith("bytes="):
                spec = range_header[6:].split(",")[0].strip()
                parts = spec.split("-")
                if parts[0]:
                    start = int(parts[0])
                if len(parts) > 1 and parts[1]:
                    end = min(int(parts[1]), file_size - 1)
                if start >= file_size:
                    self.send_response(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                    self.send_header("Content-Range", f"bytes */{file_size}")
                    self.end_headers()
                    return
                status = HTTPStatus.PARTIAL_CONTENT

            length = end - start + 1
            self.send_response(status)
            self._send_cors()
            self.send_header("Content-Type", content_type)
            self.send_header("Accept-Ranges", "bytes")
            self.send_header("Content-Length", str(length))
            if status == HTTPStatus.PARTIAL_CONTENT:
                self.send_header("Content-Range", f"bytes {start}-{end}/{file_size}")
            self.end_headers()

            with file_path.open("rb") as f:
                f.seek(start)
                remaining = length
                chunk_size = 256 * 1024
                while remaining > 0:
                    data = f.read(min(chunk_size, remaining))
                    if not data:
                        break
                    try:
                        self.wfile.write(data)
                    except (BrokenPipeError, ConnectionResetError):
                        break
                    remaining -= len(data)

    return ACinemaHandler


def main():
    parser = argparse.ArgumentParser(description="ACinema Home Media Server")
    parser.add_argument("folder", help="Folder containing your family movies & shows")
    parser.add_argument("--port", type=int, default=8080, help="Port to listen on")
    parser.add_argument("--tmdb-key", default="", help="Optional TMDB v3 API key for automatic HD posters")
    args = parser.parse_args()

    root = Path(args.folder).expanduser().resolve()
    if not root.exists():
        raise SystemExit(f"Folder not found: {root}")

    ip = get_local_ip()
    server = ThreadingHTTPServer(("0.0.0.0", args.port), make_handler(root, tmdb_key=args.tmdb_key))
    print("\n==========================================")
    print("  ACinema Home Media Server is running!")
    print(f"  Media folder : {root}")
    print(f"  TV Server URL: http://{ip}:{args.port}")
    print("  Press Ctrl+C to stop")
    print("==========================================\n")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped ACinema Home Media Server.")


if __name__ == "__main__":
    main()
