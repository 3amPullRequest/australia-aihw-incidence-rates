"""Sync queries/*.pq with dashboard.xlsx through Excel itself (COM).

  python tools/sync.py push [Name ...]   push some or all queries, refresh, report errors
  python tools/sync.py watch             push each query whenever its file is saved
  python tools/sync.py pull              copy the workbook's queries into queries/
"""
import sys
import time
from pathlib import Path

import pywintypes
import win32com.client as win32

ROOT = Path(__file__).resolve().parent.parent
QUERIES = ROOT / "queries"
WORKBOOK = ROOT / "dashboard.xlsx"
XL_CONNECTION_OLEDB = 1


def err_text(e):
    return (e.excepinfo and e.excepinfo[2]) or e.strerror


def get_workbook():
    try:
        xl = win32.GetActiveObject("Excel.Application")
    except pywintypes.com_error:
        xl = win32.Dispatch("Excel.Application")
        xl.Visible = True
    for wb in xl.Workbooks:
        if Path(wb.FullName) == WORKBOOK:
            return wb
    return xl.Workbooks.Open(str(WORKBOOK))


def push(wb, names):
    existing = {q.Name for q in wb.Queries}
    for name in names:
        m = (QUERIES / f"{name}.pq").read_text(encoding="utf-8-sig")
        if name in existing:
            wb.Queries.Item(name).Formula = m
            print(f"updated  {name}")
        else:
            wb.Queries.Add(name, m)
            print(f"created  {name}  (connection only: pick Load To... in Excel once)")
    ok = True
    for conn in wb.Connections:
        if not conn.Name.startswith("Query - "):
            continue
        try:
            if conn.Type == XL_CONNECTION_OLEDB:
                conn.OLEDBConnection.BackgroundQuery = False  # so errors raise here
            conn.Refresh()
            print(f"  ok      {conn.Name[8:]}")
        except pywintypes.com_error as e:
            ok = False
            print(f"  FAILED  {conn.Name[8:]}: {err_text(e)}")
    return ok


def watch():
    seen = {p.stem: p.stat().st_mtime_ns for p in QUERIES.glob("*.pq")}
    print("watching queries/ (Ctrl+C to stop)")
    while True:
        current = {p.stem: p.stat().st_mtime_ns for p in QUERIES.glob("*.pq")}
        changed = [n for n, t in current.items() if seen.get(n) != t]
        if changed:
            try:
                push(get_workbook(), changed)
                seen.update({n: current[n] for n in changed})
            except pywintypes.com_error as e:
                print(f"Excel busy or closed ({err_text(e)}), retrying")
        time.sleep(1)


def pull(wb):
    QUERIES.mkdir(exist_ok=True)
    for q in wb.Queries:
        (QUERIES / f"{q.Name}.pq").write_text(q.Formula.replace("\r\n", "\n"), encoding="utf-8")
        print(f"pulled   {q.Name}")


if __name__ == "__main__":
    cmd, *names = sys.argv[1:] or ["push"]
    if cmd == "watch":
        watch()
    elif cmd == "pull":
        pull(get_workbook())
    elif cmd == "push":
        sys.exit(0 if push(get_workbook(), names or [p.stem for p in QUERIES.glob("*.pq")]) else 1)
    else:
        sys.exit(__doc__)
