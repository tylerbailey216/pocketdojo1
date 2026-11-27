"""Inspect/deploy Pages using the existing Git credential helper; never log credentials."""
import json
import subprocess
import sys
import urllib.request

REPO = "tylerbailey216/pocketdojo1"
credential = subprocess.run(
    ["git", "credential", "fill"], input="protocol=https\nhost=github.com\n\n",
    text=True, capture_output=True, check=True,
)
fields = dict(line.split("=", 1) for line in credential.stdout.splitlines() if "=" in line)

def api(path, method="GET", data=None):
    request = urllib.request.Request(
        "https://api.github.com/repos/" + REPO + path,
        data=json.dumps(data).encode() if data is not None else None,
        headers={"Authorization": "Bearer " + fields["password"],
                 "Accept": "application/vnd.github+json", "User-Agent": "Pocket-Dojo-build"},
        method=method,
    )
    with urllib.request.urlopen(request) as response:
        body = response.read()
        return json.loads(body) if body else {"status": response.status}

if sys.argv[1:] == ["enable-actions"]:
    print(json.dumps(api("/pages", "PUT", {"build_type": "workflow"}), indent=2))
else:
    print(json.dumps(api("/pages"), indent=2))
    runs = api("/actions/runs?per_page=3")
    print(json.dumps([{k: r.get(k) for k in ["id", "head_sha", "status", "conclusion", "html_url"]}
                      for r in runs["workflow_runs"]], indent=2))
