"""Focus the Herdr desktop app's pane for the terminal an app pane link names.

An app pane link is herdr-pane://app/<address>, where <address> is a terminal
address as the app gives it: t7 for a terminal on this computer, or vps/t7 for
one on another machine. The operating system runs this handler with the link
as its only argument.
"""

import re
import subprocess
import sys
from urllib.parse import unquote, urlsplit

ADDRESS = re.compile(r"/(?P<address>[^/]+(?:/[^/]+)?)")


def parse_link(url):
    """Return the terminal address an app pane link names, or None for any other link."""
    parts = urlsplit(url)
    if (parts.scheme, parts.netloc, parts.query, parts.fragment) != ("herdr-pane", "app", "", ""):
        return None
    match = ADDRESS.fullmatch(parts.path)
    return unquote(match["address"]) if match else None


def main(argv):
    url = argv[1] if len(argv) > 1 else ""
    address = parse_link(url)
    if address is None:
        print(f"not an app pane link: {url!r}", file=sys.stderr)
        return 1
    return subprocess.run(["herdr-app", "do", "pane.focus", "--terminal", address]).returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv))
