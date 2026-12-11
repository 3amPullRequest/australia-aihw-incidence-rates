"""Run Power Query M from queries/ outside Excel, using Microsoft's PQTest.

  python tools/pq.py eval Rates                     first 20 rows of a query
  python tools/pq.py eval "Table.RowCount(Rates)"   any M expression
  python tools/pq.py test [--update]                snapshot tests in tests/cases/
"""
import argparse
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUERIES = ROOT / "queries"
OVERRIDES = ROOT / "tests" / "overrides"  # stand-ins for Excel-only queries
CASES = ROOT / "tests" / "cases"
SNAPSHOTS = ROOT / "tests" / "snapshots"
BUILD = ROOT / "build"
PQTEST = os.environ.get("PQTEST", rf"{os.environ['LOCALAPPDATA']}\PQSdkTools\tools\PQTest.exe")
EXTENSION = os.environ.get("PQ_EXTENSION")  # only needed if PQTest insists on a connector (.mez)


def ident(name):
    return '#"' + name.replace('"', '""') + '"'


def bundle(body):
    """Wrap an expression in a let that defines every query, so queries can reference each other."""
    files = {p.stem: p for d in (QUERIES, OVERRIDES) for p in sorted(d.glob("*.pq"))}
    formulas = {name: path.read_text(encoding="utf-8-sig").rstrip() for name, path in files.items()}
    if "DataFolder" in formulas and not (OVERRIDES / "DataFolder.pq").exists():
        # Supply the location cell that Excel normally provides.
        location = '"' + str(ROOT / "[dashboard.xlsx]Guide").replace("#(", "#(#)(").replace('"', '""') + '"'
        formulas["Excel.CurrentWorkbook"] = (
            '() => #table({"Name", "Content"}, {\n'
            '    {"DashboardWorkbookLocation", #table({"Column1"}, {{' + location + '}})}\n'
            '})'
        )
    parts = [f"{ident(name)} =\n{formula}\n" for name, formula in formulas.items()]
    parts.append(f'#"__result" =\n{body.rstrip()}\n')
    return "let\n" + ",\n".join(parts) + 'in\n#"__result"\n'


def pqtest(target):
    cmd = [PQTEST, "run-compare", "-q", str(target), "-p"]
    if EXTENSION:
        cmd += ["-e", EXTENSION]
    return subprocess.run(cmd).returncode


def evaluate(expr, rows):
    body = ident(expr) if (QUERIES / f"{expr}.pq").exists() else expr
    BUILD.mkdir(exist_ok=True)
    query, output = BUILD / "eval.query.pq", BUILD / "eval.query.pqout"
    output.unlink(missing_ok=True)
    query.write_text(bundle(f"let v = {body} in if v is table then Table.FirstN(v, {rows}) else v"), encoding="utf-8")
    code = pqtest(query)
    if output.exists():
        print(output.read_text(encoding="utf-8-sig"))
    return code


def test(update):
    SNAPSHOTS.mkdir(parents=True, exist_ok=True)
    for old in SNAPSHOTS.glob("*.query.pq"):
        old.unlink()
    for case in sorted(CASES.glob("*.pq")):
        (SNAPSHOTS / f"{case.stem}.query.pq").write_text(bundle(case.read_text(encoding="utf-8-sig")), encoding="utf-8")
        if update:
            (SNAPSHOTS / f"{case.stem}.query.pqout").unlink(missing_ok=True)
    return pqtest(SNAPSHOTS)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    e = sub.add_parser("eval")
    e.add_argument("expr", help="query name or M expression")
    e.add_argument("--rows", type=int, default=20)
    t = sub.add_parser("test")
    t.add_argument("--update", action="store_true", help="accept current output as the new snapshots")
    a = ap.parse_args()
    sys.exit(evaluate(a.expr, a.rows) if a.cmd == "eval" else test(a.update))
