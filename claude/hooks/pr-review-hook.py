#!/usr/bin/env python3
"""Claude Code PostToolUse hook: when a Claude Code session creates a PR that the
user authored, open a tmux review window with pr-review-open.

It reacts to `az repos pr create` and `gh pr create` in a Bash call, and to MCP
tools whose name contains "pull" or "pr" together with "create". The window name
is the Claude Code session name (`claude --name`, /rename) plus "-review". Without
a session name it is <work item>-<repo>-review.
The hook returns at once; a detached worker finds the PR and opens the window.
"""
import json
import os
import re
import shlex
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

ADO_ORG = os.environ.get("PR_REVIEW_ADO_ORG", "")
ADO_PROJECT = os.environ.get("PR_REVIEW_ADO_PROJECT", "")
ADO_REPOS = os.environ.get("PR_REVIEW_ADO_REPOS", "").split()
GH_REPOS = os.environ.get("PR_REVIEW_GH_REPOS", "").split()
REPO_SHORT = dict(e.split("=", 1) for e in os.environ.get("PR_REVIEW_REPO_SHORT", "").split() if "=" in e)
RECENT_SECONDS = 600
LOG = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "pr-review/log"

# The create command must start a command: at the start, or after ; & | ( or $(.
CMD_START = r"(?:^|[;&|(\n]|\$\()\s*"
ADO_CREATE = re.compile(CMD_START + r"az\s+repos\s+pr\s+create\b")
GH_CREATE = re.compile(CMD_START + r"gh\s+pr\s+create\b")
MCP_CREATE = re.compile(r"^mcp__.*(pull|_pr).*create|^mcp__.*create.*(pull|_pr)", re.IGNORECASE)
ADO_REMOTE = re.compile(r"dev\.azure\.com/([^/]+)/([^/]+)/_git/([^/]+?)(?:\.git)?$|"
                        r"ssh\.dev\.azure\.com:v3/([^/]+)/([^/]+)/([^/]+?)$")
GH_REMOTE = re.compile(r"github\.com[:/]([^/]+)/([^/]+?)(?:\.git)?$")


def log(msg):
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with LOG.open("a") as f:
        f.write(f"{time.strftime('%F %T')} hook: {msg}\n")


def run(args, cwd=None):
    try:
        out = subprocess.run(args, cwd=cwd, capture_output=True, text=True, timeout=60)
        return out.stdout if out.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def flags(command):
    """Literal values of --flag / -f options and of `cd`; values with $ are not literal."""
    try:
        tokens = shlex.split(command, comments=False, posix=True)
    except ValueError:
        tokens = command.split()
    values = {}
    for i, tok in enumerate(tokens[:-1]):
        nxt = tokens[i + 1]
        if (tok.startswith("-") or tok == "cd") and "$" not in nxt and not nxt.startswith("-"):
            values.setdefault(tok, nxt)
    return values


def recent(created):
    """ADO and GitHub return UTC timestamps; ADO adds 7 fractional digits."""
    try:
        ts = datetime.strptime(created[:19], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)
    except ValueError:
        return False
    return (datetime.now(timezone.utc) - ts).total_seconds() < RECENT_SECONDS


def my_email():
    return (run(["git", "config", "--global", "user.email"]).strip()
            or os.environ.get("PR_REVIEW_AUTHOR", "")).lower()


def local_repo(opts, cwd):
    """Top folder and origin URL of the checkout the command ran in."""
    base = Path(cwd or Path.home())
    if opts.get("cd"):
        d = Path(os.path.expanduser(opts["cd"]))
        base = d if d.is_absolute() else base / d
    top = run(["git", "-C", str(base), "rev-parse", "--show-toplevel"]).strip()
    origin = run(["git", "-C", top, "remote", "get-url", "origin"]).strip() if top else ""
    return top, origin


def ado_pr(stdout, opts, origin):
    """(url, repo, branch) of the new ADO PR, None if not found, False if it is not active anymore."""
    me = my_email()
    m = ADO_REMOTE.search(origin) if origin else None
    r_org, r_project, r_repo = (m.group(1) or m.group(4), m.group(2) or m.group(5), m.group(3) or m.group(6)) if m else (None, None, None)
    org = opts.get("--organization", opts.get("--org", f"https://dev.azure.com/{r_org}" if r_org else ADO_ORG)).rstrip("/")
    try:
        pr = json.loads(stdout)
        if isinstance(pr, dict) and pr.get("pullRequestId"):
            if pr.get("createdBy", {}).get("uniqueName", "").lower() != me:
                log(f"skip ADO PR {pr['pullRequestId']}: author is not {me}")
                return None
            repo = pr["repository"]["name"]
            project = pr["repository"]["project"]["name"]
            branch = pr["sourceRefName"].removeprefix("refs/heads/")
            return f"{org}/{project}/_git/{repo}/pullrequest/{pr['pullRequestId']}", repo, branch
    except (ValueError, KeyError, TypeError):
        pass
    project = opts.get("--project", opts.get("-p", r_project or ADO_PROJECT))
    repos = [opts["--repository"]] if "--repository" in opts else ([r_repo] if r_repo else ADO_REPOS)
    branch = opts.get("--source-branch", opts.get("-s", "")).removeprefix("refs/heads/")
    if not org or not project or not repos:
        log("skip ADO PR lookup: organization, project or repository unknown")
        return None
    for _ in range(3):
        for repo in repos:
            out = run(["az", "repos", "pr", "list", "--organization", org, "--project", project,
                       "--repository", repo, "--creator", me, "--status", "all", "--top", "10", "-o", "json"])
            try:
                prs = json.loads(out or "[]")
            except ValueError:
                prs = []
            for pr in prs:
                src = pr["sourceRefName"].removeprefix("refs/heads/")
                if (src == branch or not branch) and recent(pr.get("creationDate", "")):
                    url = f"{org}/{project}/_git/{repo}/pullrequest/{pr['pullRequestId']}"
                    if pr.get("status") != "active":
                        log(f"skip {url}: it is {pr.get('status')} already")
                        return False
                    return url, repo, src
        time.sleep(5)
    return None


def gh_pr(opts, origin):
    """(url, repo, branch) of the new GitHub PR, None if not found, False if it is not open anymore.

    `gh pr list --author @me` checks the author."""
    repos = []
    if "-R" in opts or "--repo" in opts:
        repos.append(opts.get("-R", opts.get("--repo")))
    m = GH_REMOTE.search(origin) if origin else None
    if m:
        repos.append(f"{m.group(1)}/{m.group(2)}")
    repos += GH_REPOS
    branch = opts.get("--head", opts.get("-H", ""))
    for _ in range(3):
        for repo in dict.fromkeys(repos):
            out = run(["gh", "pr", "list", "-R", repo, "--author", "@me", "--state", "all",
                       "--json", "url,headRefName,createdAt,state", "--limit", "10"])
            try:
                prs = json.loads(out or "[]")
            except ValueError:
                prs = []
            for pr in prs:
                if (pr["headRefName"] == branch or not branch) and recent(pr["createdAt"]):
                    if pr.get("state") != "OPEN":
                        log(f"skip {pr['url']}: it is {pr.get('state', '').lower()} already")
                        return False
                    return pr["url"], repo.split("/")[-1], pr["headRefName"]
        time.sleep(5)
    return None


def session_name(session_id):
    for f in (Path.home() / ".claude/sessions").glob("*.json"):
        try:
            data = json.loads(f.read_text())
        except (OSError, ValueError):
            continue
        if data.get("sessionId") == session_id and data.get("name"):
            return data["name"]
    return ""


def worker(payload):
    tool = payload.get("tool_name", "")
    command = (payload.get("tool_input") or {}).get("command", "")
    response = payload.get("tool_response") or {}
    stdout = response.get("stdout", "") if isinstance(response, dict) else str(response)
    opts = flags(command) if tool == "Bash" else {}
    top, origin = local_repo(opts, payload.get("cwd"))
    if tool == "Bash":
        ado = create_kind(command) == "ado"
    else:
        ado = "dev.azure.com" in origin or "azure" in tool.lower() or "ado" in tool.lower()
    found = ado_pr(stdout, opts, origin) if ado else gh_pr(opts, origin)
    if found is False:
        return
    if not found:
        log(f"no new PR by the user found for {tool}: {command[:160]!r}")
        return
    url, repo, branch = found
    name = session_name(payload.get("session_id", ""))
    if not name:
        item = re.search(r"#(\d+)", branch)
        name = f"{item.group(1) if item else url.rstrip('/').split('/')[-1]}-{REPO_SHORT.get(repo, repo.lower())}"
    log(f"open review for {url} as {name}")
    out = subprocess.run(["pr-review-open", url, name, top or ""], capture_output=True, text=True)
    if out.returncode != 0:
        log(f"pr-review-open failed: {out.stderr.strip()[:300]}")


HEREDOC = re.compile(r"<<-?\s*(['\"]?)(\w+)\1[^\n]*\n.*?\n[ \t]*\2[ \t]*(?=\n|$)", re.DOTALL)


def create_kind(command):
    """"ado" or "gh" when the command runs a PR create as a command, else None.

    Heredoc bodies are removed and quoted text is one token, so a create command
    that is only text does not count. A newline separates commands."""
    command = HEREDOC.sub("<<HEREDOC", command)
    try:
        lexer = shlex.shlex(command, posix=True, punctuation_chars=";&|()\n")
        lexer.whitespace = " \t\r"
        lexer.whitespace_split = True
        tokens = list(lexer)
    except ValueError:
        return "ado" if ADO_CREATE.search(command) else "gh" if GH_CREATE.search(command) else None
    for i, tok in enumerate(tokens):
        starts = i == 0 or set(tokens[i - 1]) <= set(";&|()\n") or tokens[i - 1].endswith("$")
        if not starts:
            continue
        if tokens[i:i + 4] == ["az", "repos", "pr", "create"]:
            return "ado"
        if tokens[i:i + 3] == ["gh", "pr", "create"]:
            return "gh"
    return None


def triggered(payload):
    tool = payload.get("tool_name", "")
    if tool == "Bash":
        return create_kind((payload.get("tool_input") or {}).get("command", "")) is not None
    return bool(MCP_CREATE.search(tool))


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--worker":
        path = Path(sys.argv[2])
        payload = json.loads(path.read_text())
        path.unlink(missing_ok=True)
        worker(payload)
        return
    try:
        payload = json.load(sys.stdin)
    except ValueError:
        return
    if not triggered(payload) or os.environ.get("BUILD_BUILDID") or os.environ.get("GITHUB_ACTIONS"):
        return
    LOG.parent.mkdir(parents=True, exist_ok=True)
    job = LOG.parent / f"job-{os.getpid()}-{int(time.time())}.json"
    job.write_text(json.dumps(payload))
    subprocess.Popen([sys.executable, __file__, "--worker", str(job)], start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    main()
