#!/usr/bin/env python3
"""
Compare device inventories from several security tools and show which devices each tool is missing.

Every tool exports hostnames a little differently: FQDN vs short name, upper vs lower case, stray
spaces. This script normalizes them, builds a presence matrix, and writes the gaps to CSV so you
can see what is patched but not protected, protected but not patched, and so on.

Usage:
    python compare_inventories.py EDR=edr.csv:Hostname RMM=rmm.csv:"Device Name" \
        Scanner=scanner.csv:hostname --out gaps.csv

    Each argument is TOOL=path.csv:column. Excel files (.xlsx) work too.

Output:
    gaps.csv          one row per device, a True/False column per tool, plus missing_from
    printed summary   device counts per tool and the number missing from each
"""
import argparse
import sys
from pathlib import Path

import pandas as pd


def normalize(name: str) -> str:
    """Lowercase, trim, and strip the domain suffix so FQDNs and short names match."""
    return str(name).strip().lower().split(".")[0]


def load(spec: str):
    try:
        tool, rest = spec.split("=", 1)
        path, column = rest.rsplit(":", 1)
    except ValueError:
        sys.exit(f"Bad argument '{spec}'. Use TOOL=path.csv:column")
    p = Path(path)
    if not p.exists():
        sys.exit(f"File not found: {p}")
    df = pd.read_excel(p) if p.suffix.lower() in (".xlsx", ".xls") else pd.read_csv(p)
    if column not in df.columns:
        sys.exit(f"Column '{column}' not in {p.name}. Columns: {', '.join(map(str, df.columns))}")
    hosts = {normalize(h) for h in df[column].dropna() if str(h).strip()}
    return tool, hosts


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("sources", nargs="+", help="TOOL=path.csv:column (two or more)")
    ap.add_argument("--out", default="gaps.csv", help="output CSV (default: gaps.csv)")
    args = ap.parse_args()
    if len(args.sources) < 2:
        sys.exit("Give at least two sources to compare.")

    inventories = dict(load(s) for s in args.sources)
    all_hosts = sorted(set().union(*inventories.values()))

    matrix = pd.DataFrame({"hostname": all_hosts})
    for tool, hosts in inventories.items():
        matrix[tool] = matrix["hostname"].isin(hosts)

    tools = list(inventories)
    matrix["missing_from"] = matrix[tools].apply(
        lambda row: ", ".join(t for t in tools if not row[t]), axis=1
    )
    gaps = matrix[matrix["missing_from"] != ""].sort_values(["missing_from", "hostname"])
    gaps.to_csv(args.out, index=False)

    print(f"Unique devices across all tools: {len(all_hosts)}")
    for tool in tools:
        missing = (~matrix[tool]).sum()
        print(f"  {tool:<15} has {len(inventories[tool]):>5}   missing {missing:>5}")
    print(f"Devices with at least one gap: {len(gaps)}  ->  {args.out}")


if __name__ == "__main__":
    main()
