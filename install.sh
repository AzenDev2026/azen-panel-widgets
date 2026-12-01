#!/bin/sh
# Install (or upgrade) both Azen panel widgets for the current user.
set -e
cd "$(dirname "$0")"

for pkg in clock notifycenter; do
    if kpackagetool6 -t Plasma/Applet -i "$pkg" >/dev/null 2>&1; then
        echo "installed: $pkg"
    else
        kpackagetool6 -t Plasma/Applet -u "$pkg" >/dev/null
        echo "upgraded:  $pkg"
    fi
done

echo
echo "Done. Add them from the panel: right-click → Enter Edit Mode → Add or Manage Widgets…"
