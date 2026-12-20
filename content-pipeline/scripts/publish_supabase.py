#!/usr/bin/env python3
"""将本地导出的数据包 upsert 到 Supabase（需环境变量 SUPABASE_URL 与 SUPABASE_SERVICE_ROLE_KEY）。"""
from __future__ import annotations

import json
import os
import sys
import urllib.request
from pathlib import Path

SEED_PATH = Path(__file__).resolve().parent.parent.parent / "app" / "assets" / "seed" / "seed_g4a.json"


def upsert(url: str, key: str, table: str, rows: list[dict]) -> None:
    if not rows:
        return
    endpoint = f"{url.rstrip('/')}/rest/v1/{table}"
    req = urllib.request.Request(
        endpoint,
        data=json.dumps(rows, ensure_ascii=False).encode("utf-8"),
        method="POST",
        headers={
            "apikey": key,
            "Authorization": f"Bearer {key}",
            "Content-Type": "application/json",
            "Prefer": "resolution=merge-duplicates",
        },
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        print(f"[OK] {table}: {len(rows)} rows (HTTP {resp.status})")


def main() -> int:
    url = os.environ.get("SUPABASE_URL", "").strip()
    key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "").strip()
    if not url or not key:
        print("请先设置环境变量 SUPABASE_URL 和 SUPABASE_SERVICE_ROLE_KEY", file=sys.stderr)
        return 1

    seed = json.loads(SEED_PATH.read_text(encoding="utf-8"))
    upsert(url, key, "textbook_versions", seed["textbook_versions"])
    upsert(url, key, "curriculum_nodes", seed["curriculum_nodes"])
    upsert(url, key, "knowledge_points", seed["knowledge_points"])
    upsert(url, key, "questions", seed["questions"])
    print("Supabase 内容同步完成。")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
