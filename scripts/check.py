#!/usr/bin/env python3
"""The quality gate. Every change must pass this. Usage: python3 scripts/check.py [--task T02]"""
import json, re, shutil, subprocess, sys, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TYPES = ROOT / ".tools" / "globalTypes.d.luau"
TYPES_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau"
BANNED = {
    r"\brequire\s*\(\s*\d": "require by asset id (common backdoor)",
    r"\bloadstring\b": "loadstring",
    r"\b[gs]etfenv\b": "getfenv/setfenv",
    r"\bHttpGet\b|HttpService[^\n]*(GetAsync|PostAsync|RequestAsync)": "outbound web request",
    r"--!(nocheck|nonstrict)": "type checking turned off",
}

def safety_scan():
    problems = []
    for path in sorted((ROOT / "src").rglob("*.luau")):
        text = path.read_text(encoding="utf-8")
        name = path.relative_to(ROOT)
        if not text.startswith("--!strict"):
            problems.append(f"{name}: first line must be --!strict")
        for pattern, why in BANNED.items():
            if re.search(pattern, text):
                problems.append(f"{name}: banned: {why}")
    return problems

def specs(task):
    """Unit tests, the model's own tests, acceptance tests of finished tasks and of the current task."""
    files = list((ROOT / "tests" / "unit").glob("*.spec.luau"))
    files += list((ROOT / "tests" / "added").glob("*.spec.luau"))
    wanted = {task} if task else set()
    state_file = ROOT / "tasks" / "state.json"
    if state_file.exists():
        state = json.loads(state_file.read_text(encoding="utf-8"))
        wanted |= {k for k, v in state.items() if v == "done"}
    for tid in sorted(t for t in wanted if t):
        spec = ROOT / "tests" / "acceptance" / f"{tid}.spec.luau"
        if spec.exists():
            files.append(spec)
    return [f.relative_to(ROOT).as_posix() for f in files]

def run(name, cmd):
    if shutil.which(cmd[0]) is None:
        print(f"FAIL {name}: '{cmd[0]}' is not installed (run: rokit install)")
        return False
    result = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if result.returncode == 0:
        print(f"ok   {name}")
        return True
    print(f"FAIL {name}\n{(result.stdout + result.stderr)[-4000:]}")
    return False

def main():
    task = sys.argv[sys.argv.index("--task") + 1] if "--task" in sys.argv else None
    if not TYPES.exists():
        TYPES.parent.mkdir(exist_ok=True)
        urllib.request.urlretrieve(TYPES_URL, TYPES)
    ok = True
    problems = safety_scan()
    print("\n".join(f"FAIL safety: {p}" for p in problems) if problems else "ok   safety scan")
    ok &= not problems
    ok &= run("format", ["stylua", "--check", "src"])
    ok &= run("lint", ["selene", "src"])
    (ROOT / "build").mkdir(exist_ok=True)
    ok &= run("sourcemap", ["rojo", "sourcemap", "default.project.json", "-o", "sourcemap.json"])
    ok &= run("build", ["rojo", "build", "default.project.json", "-o", "build/game.rbxlx"])
    ok &= run("types", ["luau-lsp", "analyze", f"--definitions={TYPES}", "--sourcemap=sourcemap.json", "src"])
    ok &= run("tests", ["lune", "run", "tests/run", "--", *specs(task)])
    print("ALL CHECKS PASSED" if ok else "CHECKS FAILED")
    return 0 if ok else 1

if __name__ == "__main__":
    sys.exit(main())
