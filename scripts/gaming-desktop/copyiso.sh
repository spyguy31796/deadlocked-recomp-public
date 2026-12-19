set -e
mkdir -p ~/deadlocked/private ~/deadlocked/src ~/deadlocked/tools ~/deadlocked/logs
chmod 700 ~/deadlocked/private
cd ~/deadlocked/private
: "${DEADLOCKED_ISO:?set DEADLOCKED_ISO to the path of your own disc image}"
[ -f disc.iso ] || { cp "$DEADLOCKED_ISO" disc.iso.part && mv disc.iso.part disc.iso; }
stat -c %s disc.iso
sha1sum disc.iso | tee disc.iso.sha1   # expect a85482348f741d848dd2ff4e4c3ba7c2c40f431d (Redump 15053)
