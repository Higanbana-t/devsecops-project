import json
import os
import re
from urllib.request import Request, urlopen


expected = os.environ.get("GITHUB_SHA", "")
if not re.fullmatch(r"[0-9a-f]{40}", expected):
    raise SystemExit("Cannot verify release: GITHUB_SHA is invalid.")

try:
    request = Request(
        f"{os.environ['GITHUB_API_URL']}/repos/{os.environ['GITHUB_REPOSITORY']}"
        "/git/ref/heads/main",
        headers={
            "Accept": "application/vnd.github+json",
            "Authorization": f"Bearer {os.environ['GH_TOKEN']}",
            "Cache-Control": "no-cache",
        },
    )
    with urlopen(request, timeout=15) as response:
        head = json.load(response)["object"]["sha"]
except (OSError, ValueError, KeyError, TypeError) as error:
    raise SystemExit(f"Cannot verify current main HEAD ({type(error).__name__}).") from None

if head != expected:
    raise SystemExit(
        "Release blocked: this workflow commit is no longer the current main HEAD."
    )
print(f"Verified current main HEAD: {expected}")
