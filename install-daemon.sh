#!/bin/zsh
# Usage: ./install-daemon.sh [user]     let Coffee toggle sleep without sudo or a password prompt
#        ./install-daemon.sh uninstall  remove it and re-enable sleep
#
# Installs a tiny root LaunchDaemon. Coffee writes "0" or "1" to $STATE, which is owned by the
# user but lives in a root-owned folder, so it can't be swapped for a symlink. launchd notices
# the change and runs the inline script below as root. The script accepts only "0" or "1" and
# passes it to `pmset -a disablesleep`. Nothing is run from the (user-writable) app bundle.
set -e
[[ $EUID -eq 0 ]] || exec sudo "$0" "$@"

LABEL=com.michaljach.coffee.daemon
PLIST=/Library/LaunchDaemons/$LABEL.plist
DIR="/Library/Application Support/Coffee"
STATE="$DIR/wanted"

if [[ $1 == uninstall ]]; then
  launchctl bootout system/$LABEL 2>/dev/null || true
  rm -f $PLIST /etc/sudoers.d/coffee
  rm -rf "$DIR"
  pmset -a disablesleep 0
  echo "Removed the Coffee daemon; sleep is re-enabled."
  exit
fi

U=${1:-$SUDO_USER}
[[ -n $U && $U != root ]] || { echo "usage: $0 [user]   (run as the user who uses Coffee)" >&2; exit 1; }
id -u "$U" >/dev/null

# State file: seeded with the current setting, so loading the daemon changes nothing.
rm -rf "$DIR"
mkdir -m 755 "$DIR"
pmset -g | awk '/SleepDisabled/ { v = $2 } END { printf "%s", (v == "1" ? "1" : "0") }' > "$STATE"
chown "$U" "$STATE"
chmod 644 "$STATE"

cat > $PLIST <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>AssociatedBundleIdentifiers</key><array><string>com.michaljach.coffee</string></array>
  <key>ProgramArguments</key><array>
    <string>/bin/sh</string>
    <string>-c</string>
    <string>v=\$(/usr/bin/head -c 1 "$STATE"); case "\$v" in 0|1) exec /usr/bin/pmset -a disablesleep "\$v";; esac</string>
  </array>
  <key>WatchPaths</key><array><string>$STATE</string></array>
  <key>ThrottleInterval</key><integer>1</integer>
</dict></plist>
PLIST
chown root:wheel $PLIST
chmod 644 $PLIST
plutil -lint -s $PLIST

launchctl bootout system/$LABEL 2>/dev/null || true
for i in {1..10}; do
  launchctl bootstrap system $PLIST 2>/dev/null && break
  (( i < 10 )) || { echo "launchctl bootstrap failed" >&2; exit 1; }
  sleep 0.5   # a just-booted-out job can take a moment to go away
done

# Superseded by the daemon (Coffee 1.2 and earlier).
rm -f /etc/sudoers.d/coffee
echo "Installed the Coffee daemon for $U."
