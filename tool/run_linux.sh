#!/usr/bin/env bash
# Launch the Linux desktop build with the backend URL.
#
# Ubuntu 24.04 / GNOME 46 crashes GTK apps with:
#   Settings schema 'org.gnome.settings-daemon.plugins.xsettings'
#   does not contain a key named 'antialiasing'
# Running with the X11 GDK backend avoids that crash.
set -euo pipefail

cd "$(dirname "$0")/.."

export GDK_BACKEND="${GDK_BACKEND:-x11}"

exec flutter run -d linux "$@"
