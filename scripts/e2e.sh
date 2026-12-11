#!/bin/zsh
# End-to-end proof on a pretend Mac: scan, uninstall and restore one dummy app through the real app logic.
# Nothing outside the fixture is touched, except that the dummy files pass through the real Trash and back.
# Usage: scripts/e2e.sh Uproot <folder> [thorough]
#        For the sandboxed "Uproot Lite" the folder must be inside its container, after it has run once,
#        e.g. ~/Library/Containers/io.github.jipjacob.uproot.lite/Data/tmp
#        With "thorough" the thorough search is switched on and everything it finds is removed and restored too.
set -e
cd "$(dirname "$0")/.."
BASE="$2/uproot-e2e-$$"; L="$BASE/Users/tester/Library"
mkdir -p "$BASE/Applications/UprootDummy.app/Contents/MacOS" "$L/Preferences" "$L/Caches/com.example.uprootdummy" \
  "$L/Application Support/UprootDummy" "$L/Saved Application State/com.example.uprootdummy.savedState" \
  "$BASE/Users/tester/Documents"
cat > "$BASE/Applications/UprootDummy.app/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.example.uprootdummy</string><key>CFBundleExecutable</key><string>UprootDummy</string><key>CFBundleShortVersionString</key><string>1.0</string></dict></plist>
PL
echo x > "$BASE/Applications/UprootDummy.app/Contents/MacOS/UprootDummy"
echo x > "$L/Preferences/com.example.uprootdummy.plist"; echo x > "$L/Caches/com.example.uprootdummy/data"
echo x > "$L/Application Support/UprootDummy/db"; echo x > "$L/Saved Application State/com.example.uprootdummy.savedState/w"
echo keep > "$L/Preferences/com.example.other.plist"; echo keep > "$BASE/Users/tester/Documents/report.txt"
echo keep > "$L/Preferences/com.example.uprootdummy2.plist"
# Only a thorough search may find these; the last two must never be touched.
H="$BASE/Users/tester"
mkdir -p "$H/.uprootdummy" "$H/.config/UprootDummy" "$BASE/Users/Shared/UprootDummy" "$BASE/usr/local/bin" "$BASE/etc/paths.d" "$H/.ssh" "$H/UprootDummy"
echo x > "$H/.uprootdummy/state"; echo x > "$H/.config/UprootDummy/conf"; echo x > "$BASE/Users/Shared/UprootDummy/shared"
ln -s "$BASE/Applications/UprootDummy.app/Contents/MacOS/UprootDummy" "$BASE/usr/local/bin/uprootdummy"
echo keep > "$H/.ssh/id"; echo keep > "$H/UprootDummy/mine.txt"
( "build/Build/Products/Debug/$1.app/Contents/MacOS/$1" --e2e "$BASE" ${3:+--thorough} > "$BASE/stdout.log" 2>&1 & PID=$!
  for i in $(seq 1 40); do kill -0 $PID 2>/dev/null || break; sleep 1; done; kill $PID 2>/dev/null ) || true
cat "$BASE/e2e.log" 2>/dev/null || { echo "NO LOG"; tail -5 "$BASE/stdout.log"; }
echo
echo "bystanders intact: $(cat "$L/Preferences/com.example.other.plist" "$BASE/Users/tester/Documents/report.txt" "$L/Preferences/com.example.uprootdummy2.plist" "$H/.ssh/id" "$H/UprootDummy/mine.txt" | tr '\n' ' ')"
echo "dummy left in real Trash: $(ls ~/.Trash 2>/dev/null | grep -ci uprootdummy)"
rm -rf "$BASE"
