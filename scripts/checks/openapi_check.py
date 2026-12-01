"""Compare the routes implemented in backend/server.py with the operations in docs/week17/W17_OPENAPI.yaml."""
import os, re
root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
code = open(os.path.join(root, "backend", "server.py"), encoding="utf-8").read()
spec = open(os.path.join(root, "docs", "week17", "W17_OPENAPI.yaml"), encoding="utf-8").read()
impl = sorted(set(re.findall(r'\("(GET|POST)", "(/[a-z/-]*)"\)', code)), key=lambda r: (r[1], r[0]))
doc, path = set(), None
for line in spec.splitlines():
    m = re.match(r"^  (/[a-z/-]*):\s*$", line)
    if m: path = m.group(1); continue
    m = re.match(r"^    (get|post|put|delete|patch):", line)
    if m and path: doc.add((m.group(1).upper(), path))
print(f"{'Method':6} {'Path':30} In OpenAPI")
for method, p in impl:
    print(f"{method:6} {p:30} {'yes' if (method, p) in doc else 'MISSING'}")
extra = sorted(doc - set(impl))
print(f"\nImplemented operations: {len(impl)}   Documented operations: {len(doc)}")
print("Documented but not implemented:", ", ".join(f"{m} {p}" for m, p in extra) if extra else "none")
print("RESULT:", "spec matches the code" if not extra and all(r in doc for r in impl) else "MISMATCH")
