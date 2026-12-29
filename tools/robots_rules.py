"""robots.txt read as RFC 9309 reads it, for the tests that hold web/robots.txt (test_seo, test_indexnow).

A crawler keeps the group whose User-agent lines name it, else the `*` group; a group of SEO tools' crawlers
shut out with `Disallow: /` (botcut, 2026-12-29) is theirs alone, never every crawler's.
"""

from __future__ import annotations

import re


def allows(text: str, path: str, agent: str = "*") -> bool:
    """Whether robots.txt lets the crawler named [agent] fetch path, as RFC 9309 reads it: the crawler keeps the
    group whose User-agent lines name it (case aside), else the `*` group; `*` in a rule is any run of characters, a
    final `$` ends the path, the longest matching rule wins, and Allow wins a tie."""
    groups, names, rules, starting = [], [], [], False
    for line in text.splitlines():
        line = line.split("#", 1)[0].strip()
        if not line or ":" not in line:
            continue
        key, value = (part.strip() for part in line.split(":", 1))
        if key.lower() == "user-agent":
            if not starting:  # a User-agent line after rules starts the next group
                names, rules = [], []
                groups.append((names, rules))
            names.append(value.lower())
            starting = True
        elif key.lower() in ("allow", "disallow"):
            starting = False
            if value and groups:
                ended = value.endswith("$")
                pattern = "".join(".*" if c == "*" else re.escape(c) for c in value.rstrip("$"))
                rules.append((len(value), key.lower() == "allow", re.compile(pattern + ("$" if ended else ""))))
    mine = [r for n, r in groups if agent.lower() in n] or [r for n, r in groups if "*" in n]
    found = [(length, allow) for rs in mine for length, allow, pattern in rs if pattern.match(path)]
    return max(found)[1] if found else True
