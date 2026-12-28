#!/usr/bin/env python3
"""The search engines' verification values, read from Vercel's production variables by name, for the home page's
head (searchreach, 2026-12-28; tools/site.py with_verification).

    python3 tools/release/site_verification.py      NAME=value lines on stdout, what it found said on stderr

tools/deploy.sh runs it before tools/site.py and exports what it prints, so the page a deploy builds carries
GOOGLE_SITE_VERIFICATION's and BING_SITE_VERIFICATION's tags exactly when Vercel's production variables hold
them. Only those two names are asked for by value; the project's other variables are read by name and target
only, in this process, and nothing of them is kept, printed or sent (as tools/release/env_names.sh reads them).
Each value is public by design (the home page shows it), so it is printed. A variable marked Sensitive cannot be
read back from Vercel: that is said, and the page carries no tag for it.

Reads VERCEL_TOKEN from the environment (deploy.sh sources .env) and the project from .vercel/project.json in the
working folder, as deploy.sh deploys. Never fails a deploy: a read that fails is said and prints nothing.
"""

from __future__ import annotations

import importlib.util
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

# tools/site.py, the one reader of a value (by its path: "site" is also Python's own module).
_spec = importlib.util.spec_from_file_location("brickworks_site", Path(__file__).resolve().parent.parent / "site.py")
_site = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_site)
VERIFICATION, verification_token = _site.VERIFICATION, _site.verification_token

API = "https://api.vercel.com"
NAMES = [name for name, _ in VERIFICATION]


def ask(path: str, token: str, team: str) -> dict:
    query = urllib.parse.urlencode({"teamId": team}) if team else ""
    request = urllib.request.Request(f"{API}{path}{'&' if '?' in path else '?'}{query}",
                                     headers={"authorization": f"Bearer {token}", "accept": "application/json"})
    last = None
    for _ in range(3):
        try:
            with urllib.request.urlopen(request, timeout=20) as reply:
                return json.loads(reply.read().decode() or "{}")
        except urllib.error.HTTPError as trouble:
            raise RuntimeError(f"Vercel answered {trouble.code}") from None
        except (urllib.error.URLError, OSError, ValueError) as trouble:
            last = trouble
    raise RuntimeError(f"Vercel was not reached ({last})")


def production_values(envs: list[dict], read_one) -> tuple[dict[str, str], list[str]]:
    """{NAME: token} for each of NAMES that Vercel's production variables [envs] hold readably, and what was said.
    [read_one](id) is one variable's record with its value. Pure but for read_one."""
    found: dict[str, str] = {}
    said: list[str] = []
    for name in NAMES:
        rows = [one for one in envs if one.get("key") == name and "production" in (one.get("target") or [])]
        if not rows:
            said.append(f"{name}: not in Vercel's production variables, so the home page carries no tag for it")
            continue
        row = rows[0]
        if row.get("type") == "sensitive":
            said.append(f"{name}: marked Sensitive in Vercel, so its value cannot be read back and the home page carries no tag "
                        "for it: add it again with Sensitive off (it is public: the page shows it)")
            continue
        value = row.get("value") if row.get("type") == "plain" else None
        if value is None or row.get("type") == "encrypted":
            value = (read_one(row.get("id")) or {}).get("value")
        token = verification_token(value)
        if token:
            found[name] = token
            said.append(f"{name}: in Vercel, carried in the home page's head")
        else:
            said.append(f"{name}: in Vercel, but not a verification token (letters, digits, - and _), so the home page carries none")
    return found, said


def main() -> int:
    token = os.environ.get("VERCEL_TOKEN", "")
    try:
        project = json.loads(Path(".vercel/project.json").read_text())
    except (OSError, ValueError):
        print("site_verification: no .vercel/project.json here, so the home page carries no verification tag", file=sys.stderr)
        return 0
    if not token:
        print("site_verification: no VERCEL_TOKEN, so the home page carries no verification tag", file=sys.stderr)
        return 0
    pid, team = project.get("projectId", ""), project.get("orgId", "")
    try:
        envs = ask(f"/v10/projects/{urllib.parse.quote(pid)}/env", token, team).get("envs") or []
        found, said = production_values(envs, lambda one: ask(f"/v1/projects/{urllib.parse.quote(pid)}/env/{urllib.parse.quote(str(one))}",
                                                              token, team))
    except RuntimeError as trouble:
        print(f"site_verification: Vercel's variables could not be read ({trouble}), so the home page carries no verification tag",
              file=sys.stderr)
        return 0
    for line in said:
        print(f"site_verification: {line}", file=sys.stderr)
    for name, value in found.items():
        print(f"{name}={value}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
