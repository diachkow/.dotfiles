"""Inspect or restructure a Jira Cloud work item description (ADF) through the REST API.

  uv run python3 adf.py show ED-123
  uv run python3 adf.py wrap ED-123 "Implementation details" [--dry-run]

`wrap` moves the top-level heading with that title, and everything after it, into a
collapsible expand block with the same title, preceded by a horizontal rule. Credentials come from the jira-cli config
(server, login) and $JIRA_API_TOKEN.
"""

import base64
import json
import os
import re
import sys
import urllib.request
from pathlib import Path


def config() -> tuple[str, str]:
    path = Path(os.environ.get("JIRA_CONFIG_FILE", Path.home() / ".config/.jira/.config.yml"))
    text = path.read_text()
    server = re.search(r"^server:\s*(\S+)", text, re.M)
    login = re.search(r"^login:\s*(\S+)", text, re.M)
    if not (server and login):
        raise SystemExit(f"server or login missing in {path}")
    return server.group(1).rstrip("/"), login.group(1)


def request(key: str, method: str = "GET", body: dict | None = None) -> dict:
    server, login = config()
    token = base64.b64encode(f"{login}:{os.environ['JIRA_API_TOKEN']}".encode()).decode()
    req = urllib.request.Request(
        f"{server}/rest/api/3/issue/{key}" + ("?fields=description" if method == "GET" else ""),
        method=method,
        data=json.dumps(body).encode() if body else None,
        headers={"Authorization": f"Basic {token}", "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req) as resp:
        raw = resp.read()
    return json.loads(raw) if raw else {}


def text_of(node: dict) -> str:
    return "".join(c.get("text", "") for c in node.get("content", []))


def outline(doc: dict) -> list[str]:
    lines = []
    for node in doc["content"]:
        label = node.get("attrs", {}).get("title") or text_of(node)[:60]
        lines.append(f"{node['type']}: {label}".rstrip(": "))
        if node["type"] == "expand":
            lines += [f"  {child['type']}" for child in node["content"]]
    return lines


def wrap(doc: dict, title: str) -> dict:
    content = doc["content"]
    for i, node in enumerate(content):
        if node["type"] == "heading" and text_of(node).strip() == title:
            if i + 1 == len(content):
                raise SystemExit(f'section "{title}" is empty')
            before = content[:i] if i and content[i - 1]["type"] == "rule" else content[:i] + [{"type": "rule"}]
            return {**doc, "content": before + [{"type": "expand", "attrs": {"title": title}, "content": content[i + 1 :]}]}
    raise SystemExit(f'no top-level heading "{title}" (already wrapped?)')


def main() -> None:
    args = [a for a in sys.argv[1:] if a != "--dry-run"]
    if len(args) < 2 or args[0] not in {"show", "wrap"} or (args[0] == "wrap" and len(args) != 3):
        raise SystemExit(__doc__)
    key = args[1]
    doc = request(key)["fields"]["description"]
    if args[0] == "wrap":
        doc = wrap(doc, args[2])
        if "--dry-run" not in sys.argv:
            request(key, "PUT", {"fields": {"description": doc}})
            doc = request(key)["fields"]["description"]
    print("\n".join(outline(doc)))


if __name__ == "__main__":
    main()
