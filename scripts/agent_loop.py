#!/usr/bin/env python3
"""Runs the local model on one task at a time and only keeps work that passes the gates.

  python3 scripts/agent_loop.py --doctor        check the setup, change nothing
  python3 scripts/agent_loop.py                 logic tasks only (Studio not needed)
  python3 scripts/agent_loop.py --studio        also Studio tasks (Studio open, Rojo connected)
  Options: --max-tasks N  --audits N  --retry T04
"""
import argparse, json, os, platform, re, shutil, subprocess, sys, time, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BACKLOG = ROOT / "tasks" / "backlog.json"
STATE = ROOT / "tasks" / "state.json"
WORK = ROOT / ".agent"
VERDICT = WORK / "verdict.json"
PROPOSALS = WORK / "proposals.json"
BASE_URL = os.environ.get("SA_BASE_URL", "http://127.0.0.1:1234/v1")
ATTEMPTS = 3
TIMEOUT = int(os.environ.get("SA_TIMEOUT_MINUTES", "120")) * 60
# The building model may not change these. Anything it changes here is thrown away.
PROTECTED = ("AGENTS.md", "opencode.json", ".gitignore", "rokit.toml", "selene.toml", "stylua.toml", ".luaurc",
             "README.md", "SETUP.md", "scripts/", "tests/run.luau", "tests/unit/", "tests/acceptance/", "tasks/",
             "help/", ".github/", "docs/")
ALLOWED = ("docs/notes/",)

def log(message):
    print(f"[{time.strftime('%H:%M:%S')}] {message}", flush=True)
    WORK.mkdir(exist_ok=True)
    with open(WORK / "progress.log", "a", encoding="utf-8") as f:
        f.write(f"{time.strftime('%Y-%m-%d %H:%M')} {message.strip()}\n")

def write_progress():
    """tasks/PROGRESS.md: where the work stands, saved to GitHub with every commit."""
    tasks, state = read_json(BACKLOG, []), read_json(STATE, {})
    history = WORK / "progress.log"
    lines = history.read_text(encoding="utf-8").splitlines()[-150:] if history.exists() else []
    rows = "".join(f"- {t['id']} {t['title']}: {state.get(t['id'], 'to do')}\n" for t in tasks)
    (ROOT / "tasks" / "PROGRESS.md").write_text(
        "# Progress\n\n## Tasks\n" + rows + "\n## Recent activity\n```\n" + "\n".join(lines) + "\n```\n",
        encoding="utf-8")

def recover():
    """If the loop was stopped mid-task, set the half-done work aside so it can start again."""
    marker = WORK / "current"
    if not marker.exists():
        return
    task_id = marker.read_text(encoding="utf-8").strip()
    if git("status", "--porcelain").strip():
        git("stash", "push", "--include-untracked", "--message", f"interrupted {task_id}")
    marker.unlink()
    log(f"{task_id} was interrupted; starting it again (old work is in git stash)")

def git(*args, check=True):
    result = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if check and result.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout

def read_json(path, default):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return default

def write_json(path, data):
    path.parent.mkdir(exist_ok=True)
    path.write_text(json.dumps(data, indent=1) + "\n", encoding="utf-8")

# ---------- model server ----------

def api(path, body=None, timeout=30):
    data = json.dumps(body).encode() if body else None
    request = urllib.request.Request(BASE_URL + path, data=data, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.load(response)

def find_model():
    ids = [m["id"] for m in api("/models")["data"]]
    wanted = os.environ.get("SA_MODEL")
    if wanted:
        return wanted
    for model in ids:
        if "bonsai" in model.lower():
            return model
    raise RuntimeError(f"No Bonsai model found. Server lists: {ids}. Set SA_MODEL to choose one.")

def sanity_check(model):
    """An old llama.cpp loads this model without complaint and outputs gibberish. Catch that."""
    reply = api("/chat/completions", {"model": model, "max_tokens": 4000, "temperature": 0.2, "messages": [
        {"role": "user", "content": "What is 17 + 25? Reply with the number."}]}, timeout=900)
    text = reply["choices"][0]["message"].get("content") or ""
    if "42" not in text:
        raise RuntimeError(f"Model sanity check failed. Reply was: {text[:200]!r}. "
                           "Update the llama.cpp runtime (b11556 or newer) and use the Q2_0 file.")

def doctor():
    problems = []
    for tool, fix in {"git": "install git", "opencode": "npm i -g opencode-ai@1.19.6", "rojo": "rokit install",
                      "selene": "rokit install", "stylua": "rokit install", "lune": "rokit install",
                      "luau-lsp": "rokit install"}.items():
        if shutil.which(tool) is None:
            problems.append(f"{tool} missing: {fix}")
    model = None
    try:
        model = find_model()
        log(f"model: {model}")
        sanity_check(model)
        log("model sanity check ok")
    except Exception as error:  # report every setup problem at once
        problems.append(f"model server at {BASE_URL}: {error}")
    if not (ROOT / ".git").exists():
        problems.append("not a git repository")
    elif git("status", "--porcelain").strip():
        problems.append("uncommitted changes: commit or stash them first")
    if not problems:
        if subprocess.run([sys.executable, "scripts/check.py"], cwd=ROOT).returncode != 0:
            problems.append("scripts/check.py fails on the current commit: fix that first")
    for problem in problems:
        log(f"PROBLEM: {problem}")
    return model, problems

# ---------- one agent run ----------

def run_agent(model, agent, prompt, studio):
    mac = platform.system() == "Darwin"
    command = (["/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"] if mac
               else ["cmd.exe", "/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"])
    override = {
        "provider": {"lmstudio": {"options": {"baseURL": BASE_URL},
                                  "models": {model: {"name": model, "temperature": True, "reasoning": True, "tool_call": True,
                                             "limit": {"context": 65536, "output": 16384}}}}},
        "mcp": {"roblox": {"type": "local", "command": command, "enabled": studio},
                "github": {"enabled": bool(os.environ.get("GITHUB_PAT"))}},
    }
    env = {**os.environ, "OPENCODE_CONFIG_CONTENT": json.dumps(override)}
    cmd = [shutil.which("opencode") or "opencode", "run", "--auto", "--agent", agent, "-m", f"lmstudio/{model}",
           "--title", f"shatter-{agent}"]  # a fixed title skips a slow title-writing request
    WORK.mkdir(exist_ok=True)
    with open(WORK / f"{agent}.log", "a", encoding="utf-8") as out:
        try:
            # The prompt goes through stdin: Windows cuts off multi-line command arguments.
            code = subprocess.run(cmd, cwd=ROOT, env=env, stdout=out, stderr=subprocess.STDOUT,
                                  input=prompt, text=True, encoding="utf-8", timeout=TIMEOUT).returncode
        except subprocess.TimeoutExpired:
            return f"agent run timed out after {TIMEOUT // 60} minutes"
    return None if code == 0 else f"opencode exited with code {code}, see .agent/{agent}.log"

def changed_files():
    out = git("status", "--porcelain", "-z", "--untracked-files=all", "--no-renames")
    return [entry[3:] for entry in out.split("\0") if entry]

def is_protected(path):
    return path.startswith(PROTECTED) and not path.startswith(ALLOWED)

def undo_protected():
    """Put protected files back and return their names."""
    bad = [p for p in changed_files() if is_protected(p)]
    for path in bad:
        if git("ls-tree", "HEAD", "--", path).strip():
            git("checkout", "HEAD", "--", path)
        else:
            git("rm", "--cached", "--force", "--quiet", "--ignore-unmatch", "--", path)
            (ROOT / path).unlink(missing_ok=True)
    return bad

def keep_head(head):
    """Turn anything the model staged or committed back into plain uncommitted changes."""
    git("reset", "--quiet", head)  # mixed reset: files stay, the index matches the old commit

def fingerprint():
    git("add", "--all")
    return git("diff", "--cached", "HEAD")

def checks(task_id):
    result = subprocess.run([sys.executable, "scripts/check.py", "--task", task_id], cwd=ROOT,
                            capture_output=True, text=True, encoding="utf-8", errors="replace")
    return None if result.returncode == 0 else result.stdout[-5000:]

def task_text(task):
    accept = "\n".join(f"- {a}" for a in task["accept"])
    return f"Task {task['id']}: {task['title']}\nRead {task['doc']} first.\nGoal: {task['goal']}\nDone when:\n{accept}"

def build_prompt(task, attempt, failure):
    prompt = task_text(task) + f"\nRun `python3 scripts/check.py --task {task['id']}` before you finish."
    if failure:
        prompt += (f"\n\nAttempt {attempt} of {ATTEMPTS}. The last attempt was rejected:\n{failure}\n"
                   "Read docs/09-debugging.md. Before editing, write down the exact symptom, two possible "
                   "causes and the one test that tells them apart. Run it, then fix the proven cause.")
    if attempt == ATTEMPTS:
        prompt += "\nThe earlier approach was thrown away. Choose a clearly different, simpler design."
    return prompt

def review(model, task, studio):
    VERDICT.unlink(missing_ok=True)
    before = fingerprint()
    prompt = (task_text(task) + "\n\nReview the uncommitted change (`git diff HEAD`). You did not write it. "
              "Follow docs/agent-reviewer.md and write .agent/verdict.json.")
    error = run_agent(model, "reviewer", prompt, studio and task["kind"] == "studio")
    undo_protected()
    if fingerprint() != before:
        return "reviewer changed the code, so its verdict is not trusted"
    if error:
        return error
    verdict = read_json(VERDICT, None)
    if not isinstance(verdict, dict) or verdict.get("verdict") not in ("PASS", "FAIL"):
        return "reviewer did not write a valid .agent/verdict.json"
    if verdict["verdict"] == "FAIL":
        return "review failed: " + json.dumps(verdict.get("reasons", []))[:3000]
    if task["kind"] == "studio" and not str(verdict.get("evidence", "")).strip():
        return "studio task passed without playtest evidence"
    return None

# ---------- outcomes ----------

def notify(message):
    log(f"NOTIFY: {message}\a")
    if platform.system() == "Darwin":
        script = f"display notification {json.dumps(message)} with title \"Shatter Armor\" sound name \"Glass\""
        subprocess.run(["osascript", "-e", script], capture_output=True)

def save(message):
    log(f"saving: {message}")
    write_progress()
    git("add", "--all")
    git("commit", "--quiet", "-m", message)
    if git("remote").strip():
        result = subprocess.run(["git", "push", "--quiet"], cwd=ROOT, capture_output=True, text=True)
        if result.returncode != 0:
            log(f"push failed (work is committed locally): {result.stderr.strip()[:200]}")

def set_state(task_id, value):
    state = read_json(STATE, {})
    state[task_id] = value
    write_json(STATE, state)

def give_up(task, failures, patch):
    (ROOT / "help").mkdir(exist_ok=True)
    report = ROOT / "help" / f"{task['id']}.md"
    report.write_text(
        f"# Need help from Claude: {task['id']} {task['title']}\n\n"
        "Paste this whole file to Claude.\n\n"
        f"## Task\n{task_text(task)}\n\n## What failed, per attempt\n"
        + "".join(f"\n### Attempt {i}\n```\n{f[-2500:]}\n```\n" for i, f in enumerate(failures, 1))
        + f"\n## Last attempted change (not kept)\n```diff\n{patch[-12000:]}\n```\n", encoding="utf-8")
    set_state(task["id"], "blocked")
    save(f"{task['id']}: blocked, help requested")
    notify(f"{task['id']} is stuck. Send help/{task['id']}.md to Claude.")

def discard():
    git("reset", "--hard", "--quiet", "HEAD")
    git("clean", "-fdq")  # ignored folders such as .agent and .tools are kept

def do_task(model, task, studio):
    head = git("rev-parse", "HEAD").strip()
    WORK.mkdir(exist_ok=True)
    (WORK / "current").write_text(task["id"], encoding="utf-8")
    failures, failure, patch = [], None, ""
    for attempt in range(1, ATTEMPTS + 1):
        log(f"{task['id']} attempt {attempt}: {task['title']}")
        if attempt == ATTEMPTS:
            discard()
        failure = run_agent(model, "build", build_prompt(task, attempt, failure), studio and task["kind"] == "studio")
        keep_head(head)
        if failure and (WORK / "build.log").exists():  # keep the real error, not just the exit code
            failure += "\n" + (WORK / "build.log").read_text(encoding="utf-8", errors="replace")[-700:]
        tampered = undo_protected()
        if tampered:
            failure = f"You changed protected files (now restored): {tampered}"
        if not failure and task["kind"] == "logic" and not any(p.startswith("src/") for p in changed_files()):
            failure = "No code in src/ was changed."
        failure = failure or checks(task["id"]) or review(model, task, studio)
        keep_head(head)
        if not failure:
            set_state(task["id"], "done")
            if task.get("human"):
                (ROOT / "help").mkdir(exist_ok=True)
                with open(ROOT / "help" / "PLAYTEST_ME.md", "a", encoding="utf-8") as f:
                    f.write(f"- [ ] {task['id']} {task['title']}: {task['human']}\n")
            log(f"{task['id']} DONE")
            save(f"{task['id']}: {task['title']}")
            (WORK / "current").unlink(missing_ok=True)
            return True
        log(f"rejected: {failure.strip().splitlines()[-1][:200] if failure.strip() else 'unknown'}")
        failures.append(failure)
        patch = fingerprint() or patch
    discard()
    give_up(task, failures, patch)
    (WORK / "current").unlink(missing_ok=True)
    return False

def next_task(studio):
    tasks, state = read_json(BACKLOG, []), read_json(STATE, {})
    for task in tasks:
        ready = task["id"] not in state and all(state.get(d) == "done" for d in task["depends"])
        if ready and (studio or task["kind"] == "logic"):
            return task
    return None

def audit(model, studio):
    """Look for problems in finished work and add up to 3 small fix tasks."""
    PROPOSALS.unlink(missing_ok=True)
    head = git("rev-parse", "HEAD").strip()
    error = run_agent(model, "auditor", "Follow docs/agent-auditor.md. Write .agent/proposals.json.", studio)
    keep_head(head)
    discard()
    found = read_json(PROPOSALS, [])
    if error or not isinstance(found, list):
        log(f"audit produced nothing usable: {error or 'bad file'}")
        return 0
    tasks = read_json(BACKLOG, [])
    titles = {t["title"].lower() for t in tasks}
    number = sum(1 for t in tasks if t["id"].startswith("A"))
    added = 0
    for item in found[:3]:
        if not (isinstance(item, dict) and all(isinstance(item.get(k), str) and item[k] for k in ("title", "goal", "evidence"))
                and isinstance(item.get("accept"), list) and item["accept"] and item["title"].lower() not in titles):
            continue
        titles.add(item["title"].lower())
        number += 1
        added += 1
        tasks.append({"id": f"A{number:02d}", "kind": "studio" if item.get("kind") == "studio" else "logic",
                      "depends": [], "title": item["title"][:120], "doc": "docs/08-quality-bar.md",
                      "goal": f"{item['goal']} Evidence: {item['evidence']}", "accept": [str(a) for a in item["accept"]]})
    if added:
        write_json(BACKLOG, tasks)
        save(f"audit: {added} new task(s)")
    return added

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--studio", action="store_true")
    parser.add_argument("--doctor", action="store_true")
    parser.add_argument("--max-tasks", type=int, default=50)
    parser.add_argument("--audits", type=int, default=2, help="audit rounds when the backlog is empty")
    parser.add_argument("--retry", help="forget the blocked state of one task")
    args = parser.parse_args()
    if not args.doctor:
        recover()

    if args.retry:
        state = read_json(STATE, {})
        if state.pop(args.retry, None) is not None:
            write_json(STATE, state)
            save(f"retry {args.retry}")
    model, problems = doctor()
    if problems or args.doctor:
        return 1 if problems else 0

    server = None
    if args.studio:
        server = subprocess.Popen(["rojo", "serve"], cwd=ROOT, stdout=subprocess.DEVNULL)
        input("Open your place in Roblox Studio, click Connect in the Rojo plugin, then press Enter here. ")
    done, audits, failed_in_a_row = 0, 0, 0
    try:
        while done < args.max_tasks:
            task = next_task(args.studio)
            if task is None:
                if audits >= args.audits:
                    break
                audits += 1
                if audit(model, args.studio) == 0:
                    break
                continue
            failed_in_a_row = 0 if do_task(model, task, args.studio) else failed_in_a_row + 1
            done += 1
            if failed_in_a_row >= 3:
                notify("Three tasks failed in a row. Stopping so you can check the setup.")
                break
    finally:
        if server:
            server.terminate()
    state = read_json(STATE, {})
    left = [t["id"] for t in read_json(BACKLOG, []) if t["id"] not in state]
    notify(f"Loop finished. Done: {sum(v == 'done' for v in state.values())}. "
           f"Stuck: {[k for k, v in state.items() if v == 'blocked']}. Not run: {left}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
