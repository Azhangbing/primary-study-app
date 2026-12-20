#!/usr/bin/env python3
"""使用 SymPy 自动验算数学题库中的 verify_expr 表达式。"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from sympy import sympify

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    q_files = sorted((ROOT / "questions").glob("*math*.json"))
    checked = 0
    failed = 0

    for fp in q_files:
        items = json.loads(fp.read_text(encoding="utf-8"))
        for q in items:
            expr = q.get("verify_expr")
            if not expr:
                continue
            checked += 1
            try:
                # 允许安全的算术与 bool 表达式
                ok = bool(eval(expr, {"__builtins__": {"round": round, "abs": abs, "min": min, "max": max}}, {"sympify": sympify}))
            except Exception as exc:
                failed += 1
                print(f"[ERROR] {q['id']}: verify_expr='{expr}' 执行异常: {exc}")
                continue
            if not ok:
                failed += 1
                print(f"[FAIL]  {q['id']}: verify_expr='{expr}' 计算为 False")
            else:
                print(f"[PASS]  {q['id']}: {expr}")

    if failed:
        print(f"\nMATH VERIFY FAILED: {failed}/{checked} failed")
        return 1
    print(f"\nMATH VERIFY PASSED: {checked} expressions verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
