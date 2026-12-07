#!/usr/bin/env python3
"""Bangun docs/erd_rapatin_v3.dbml dari supabase/migrations/*_schema.sql."""
import re, glob
sql = open(glob.glob('supabase/migrations/*_schema.sql')[0]).read()
out = [
    "// Rapatin v3 — dibangkitkan dari supabase/migrations/*_schema.sql (scripts/gen_dbml.py).",
    "// Ubah skema di SQL lalu jalankan ulang skrip; v2 sudah usang.", "",
    "Project rapatin { database_type: 'PostgreSQL' }", "",
]
for m in re.finditer(r"create type public\.(\w+) as enum \((.*?)\);", sql, re.S):
    out.append(f"Enum {m.group(1)} {{")
    out += [f"  {v}" for v in re.findall(r"'([^']+)'", m.group(2))]
    out.append("}\n")
refs = []
for m in re.finditer(r"create table public\.(\w+) \((.*?)\n\);", sql, re.S):
    t, body = m.groups()
    out.append(f"Table {t} {{")
    for line in body.split("\n"):
        line = line.strip().rstrip(',')
        if not line or line.startswith('--'):
            continue
        if re.match(r"(constraint|check|unique|primary key|exclude|foreign key)\b", line, re.I):
            out.append(f"  // {line}")
            continue
        mm = re.match(r"(\w+)\s+([\w\.\(\)\[\]]+(?:\s+with time zone)?)(.*)", line)
        if not mm:
            out.append(f"  // {line}")
            continue
        c, ty, rest = mm.groups()
        ty = ty.replace('public.', '')
        notes = []
        if 'primary key' in rest: notes.append('pk')
        elif 'not null' in rest: notes.append('not null')
        if re.search(r"\bunique\b", rest): notes.append('unique')
        d = re.search(r"default ([^,]+?)(?: references| check|$)", rest)
        if d: notes.append(f"default: `{d.group(1).strip()}`")
        r = re.search(r"references public\.(\w+) \((\w+)\)", rest)
        if r: refs.append(f"Ref: {t}.{c} > {r.group(1)}.{r.group(2)}")
        out.append(f"  {c} {ty}" + (f" [{', '.join(notes)}]" if notes else ""))
    out.append("}\n")
out += sorted(set(refs))
open('docs/erd_rapatin_v3.dbml', 'w').write("\n".join(out) + "\n")
