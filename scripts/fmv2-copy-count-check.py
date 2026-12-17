"""Produce only count assertions from original pg_dump COPY headers; no data printed."""
import re, sys
ident = r'(?:"(?:[^"]|"")+"|[a-zA-Z_][a-zA-Z0-9_$]*)'
pattern = re.compile(r'^COPY (' + ident + r'\.' + ident + r') \(.+\) FROM stdin;$')
counts = {}
active = None
with open(sys.argv[1], encoding="utf-8") as f:
    for raw in f:
        line = raw.rstrip("\n").rstrip("\r")
        if active is not None:
            if line == r"\.":
                active = None
            else:
                counts[active] += 1
            continue
        if line.startswith("COPY "):
            match = pattern.fullmatch(line)
            if not match:
                raise SystemExit("Unsupported COPY header")
            active = match.group(1)
            if active in counts:
                raise SystemExit("Duplicate COPY section")
            counts[active] = 0
if active is not None or not counts:
    raise SystemExit("Incomplete COPY sections")
print("DO $verify$ BEGIN")
for table, count in counts.items():
    print(f"IF (SELECT count(*) FROM {table}) <> {count} THEN RAISE EXCEPTION 'Archive row count mismatch'; END IF;")
print("END $verify$;")
print("SELECT 'FMV2_COPY_COUNTS_PASS';")
