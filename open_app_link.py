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

# herdr-core writes a terminal's number in digits and consonants other than l.
TERMINAL_ADDRESS = re.compile(r"(?:[A-Za-z0-9][A-Za-z0-9._ -]*/)?t[0-9bcdfghjkmnpqrstvwxyz]+")


def parse_link(url):
    """Return the terminal address an app pane link names, or None for any other link.

    Any web page can open a link, so the address is checked after it is decoded.
    """
    parts = urlsplit(url)
    if (parts.scheme, parts.netloc, parts.query, parts.fragment) != ("herdr-pane", "app", "", ""):
        return None
    address = unquote(parts.path.removeprefix("/"))
    return address if TERMINAL_ADDRESS.fullmatch(address) else None


def main(argv):
    url = argv[1] if len(argv) > 1 else ""
    address = parse_link(url)
    if address is None:
        print(f"not an app pane link: {url!r}", file=sys.stderr)
        return 1
    return subprocess.run(["herdr-app", "do", "pane.focus", "--terminal", address]).returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv))
