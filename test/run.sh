#!/bin/bash

# steam-theme rewrites files Steam checks at startup and downloads again when
# their size is off, so the sizes, the way back, and the files it must not touch
# are held here, along with how a color finds its place. Nothing outside a
# temporary folder is touched.

set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

pass() { echo "ok - $1"; }
fail() {
  echo "not ok - $1" >&2
  [[ -z ${2:-} ]] || echo "$2" >&2
  exit 1
}

test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT

ui="$test_dir/.local/share/Steam/steamui"
plugin="$test_dir/.config/omarchy/plugins/rndaom.steam-theme"
copy="$test_dir/.local/state/omarchy/steam-theme"
mkdir -p "$ui/css" "$ui/../package" "$ui/../steamrt64" "$ui/../steamrtarm64" "$plugin" "$test_dir/runtime" "$test_dir/shipped/css" "$test_dir/bin"
cp -r "$ROOT"/{manifest.json,steam-theme,steam.css.tpl,client.js,pages} "$plugin/"
echo '{ "plugins": [{ "id": "rndaom.steam-theme" }] }' >"$test_dir/.config/omarchy/shell.json"

colors="$test_dir/colors"
printf '%s\t%s\n' background '#101010' foreground '#f0f0f0' accent '#3366ff' red '#ff0000' orange '#ff8800' yellow '#ffff00' \
  green '#00ff00' cyan '#00ffff' magenta '#ff00ff' selection '#333333' bright_foreground '#ffffff' >"$colors"
printf '#!/bin/bash\ncat "%s"\n' "$colors" >"$test_dir/bin/omarchy-theme-color"
cat >"$test_dir/bin/systemctl" <<EOF
#!/bin/bash
[[ \$* != *is-active* ]] || { [[ -e $test_dir/watching ]]; exit; }
echo "systemctl \$*" >>"$test_dir/units"
[[ \$* != *.path ]] || rm -f "$test_dir/watching"
EOF
printf '#!/bin/bash\necho "systemd-run $*" >>"%s/units"\ntouch "%s/watching"\n' "$test_dir" "$test_dir" >"$test_dir/bin/systemd-run"
printf '#!/bin/bash\necho monospace\n' >"$test_dir/bin/omarchy-font-current"
printf '#!/bin/bash\necho "{\\"int\\": 0}"\n' >"$test_dir/bin/hyprctl"
chmod +x "$test_dir/bin/"*

theme() {
  env -u XDG_DATA_HOME HOME="$test_dir" XDG_RUNTIME_DIR="$test_dir/runtime" PATH="$test_dir/bin:$PATH" "$@"
}
run() {
  theme "$plugin/steam-theme" start
}

run
[[ ! -e $ui/omarchy && ! -e $ui/css/omarchy.css ]] || fail "a Steam that has not finished installing is left alone"

cat >"$test_dir/shipped/index.html" <<'HTML'
<!doctype html>
<html>
	<head>
	<link rel="modulepreload" href="/chunk~1111111111.js?contenthash=AAAAAAAA"><link rel="modulepreload" href="/chunk~2222222222.js?contenthash=BBBBBBBB"><script type="module" src="/library.js"></script></head>
	<body></body>
</html>
HTML
cat >"$test_dir/shipped/css/chunk~aaaaaaaaaa.css" <<'CSS'
@font-face{font-family:Motiva Sans;src:url(/fonts/a.ttf)}.a:hover{color:#ffffff;background:#0e141b;border-radius:3px;&.b{color:#1a9fff80}}.c\"{background:#1a9fff;box-shadow:0 2px 8px #000;font-family:Motiva Sans,sans-serif}.d{content:"#ffffff";color:#000;background:#1a9fff;mask-image:linear-gradient(#000,#0000)}.f ._DialogInputContainer{color:#fff;background:0 0}.g ._DialogInputContainer{background:#0e141b}.h{color:#ffff00;background:#da9500}.i{color:#000}.i:hover{background:#1a9fff}.j{color:#ffffff52;background:#ffffff52}.k{background:radial-gradient(#1a9fffbb 0%,#1a9fff 100%)}.l{background:linear-gradient(#0e141b,#0000)}.k:hover{background:#47bfff}.m{color:var(--color-blue-10)}.m:hover{background:var(--color-blue-10)}
CSS
printf '.e{color:#fff}/* long enough to hold the import */' >"$test_dir/shipped/css/chunk~bbbbbbbbbb.css"

ship() {
  cp -r "$test_dir/shipped/." "$ui/"
}

python3 - "$test_dir/shipped" >"$ui/../package/steam_client_test.installed" <<'PY'
import sys, zlib
from pathlib import Path
root = Path(sys.argv[1])
for path in sorted(root.rglob("*")):
  if path.is_file():
    data = path.read_bytes()
    print(f"steamui/{path.relative_to(root)},{len(data)};1;{zlib.crc32(data)}")
PY

# What starts Steam's browser, on x86 and on ARM.
steam="$ui/.."
mkdir "$test_dir/launchers"
cat >"$test_dir/launchers/steamrt64" <<'SH'
#!/bin/bash

set -eu

DIR="$(dirname "$0")"
cd "${DIR}"

exec ./steamwebhelper "$@"
SH
cat >"$test_dir/launchers/steamrtarm64" <<'SH'
#!/bin/bash

SCRIPTPATH="$(dirname -- "${BASH_SOURCE[0]}")"
cd $SCRIPTPATH

if [ -z "$DISPLAY" ]; then
 echo "steamwebhelper: DISPLAY not set -- defaulting to :0"
 export DISPLAY=:0
fi

exec taskset 0x7c $(pwd)/steamwebhelper "$@" &> /dev/null
SH
for launcher in "$test_dir"/launchers/*; do
  cp "$launcher" "$steam/${launcher##*/}/steamwebhelper.sh"
  python3 -c 'import sys, zlib; data = open(sys.argv[1], "rb").read(); print(f"{sys.argv[2]}/steamwebhelper.sh,{len(data)};1;{zlib.crc32(data)}")' "$launcher" "${launcher##*/}" >>"$ui/../package/steam_client_test.installed"
done

# A client of an older kind leaves its list behind, and Steam still touches it.
printf 'ubuntu12_32/steam,1;1;1\n' >"$ui/../package/steam_client_older.installed"
touch -d '+1 minute' "$ui/../package/steam_client_older.installed"

ship
run
for file in index.html css/chunk~aaaaaaaaaa.css css/chunk~bbbbbbbbbb.css; do
  cmp -s "$ui/$file" "$test_dir/shipped/$file" && fail "Steam's $file is themed"
  [[ $(stat -c %s "$ui/$file") == "$(stat -c %s "$test_dir/shipped/$file")" ]] || fail "Steam's $file keeps the size Steam checks"
done
grep -q '/css/omarchy.css.*/omarchy.js.*library.js' "$ui/index.html" || fail "Steam's page loads the palette and the retint script before its own"
pass "Steam's files are themed at their original size"

css=$(<"$ui/css/omarchy~aaaaaaaaaa.css")
expect() {
  [[ $css == *"$1"* ]] || fail "$2" "$css"
}
expect '@font-face{font-family:Motiva Sans;' "a font Steam declares keeps its name"
expect '.a:hover{color:var(--om-n100,#ffffff);background:var(--om-n0,#0e141b);border-radius:var(--om-radius,3px);' "grays land on the background-to-foreground ramp beside a nested rule"
expect 'color:rgb(from var(--om-accent-text,#1a9fff) r g b/0.751)' "faded text is lifted to where it can be read"
expect '.j{color:rgb(from var(--om-n100,#ffffff) r g b/0.661);background:rgb(from var(--om-n100,#ffffff) r g b/0.322)}' "only text is lifted, a translucent background keeps its alpha"
expect '.k{background:linear-gradient(var(--om-accent-fill,#1a9fff),var(--om-accent-fill,#1a9fff))}' "a gradient that shades one color becomes that color"
expect '.k:hover{background:color-mix(in srgb,var(--om-accent-fill,#47bfff) 80%,var(--om-n0,#000))}' "a solid still changes when it is pointed at"
expect '.m{color:var(--color-blue-11)}.m:hover{background:var(--color-blue-10)}' "text in a named color takes its text step, a solid keeps its own"
expect '.l{background:linear-gradient(var(--om-n0,#0e141b),#0000)}' "a fade to transparent stays"
expect '.c\"{background:var(--om-accent-fill,#1a9fff);box-shadow:none;font-family:var(--om-font,Motiva Sans,sans-serif)}' "a rule after an escaped quote is themed and flat"
expect '.d{content:"#ffffff";color:var(--om-accent-on,#000);background:var(--om-accent,#1a9fff);mask-image:linear-gradient(#000,#0000)}' "a solid under dark text stays strong, and text and masks stay as they are"
expect '.f ._DialogInputContainer{background-color:transparent!important;box-shadow:none!important;color:' "a field Steam draws without a box gets no frame"
expect '.g ._DialogInputContainer{background:var(--om-n0,#0e141b)}' "a boxed field keeps its box"
expect '.h{color:var(--om-n100,#ffff00);background:var(--om-orange-fill,#da9500)}' "a color on a color becomes the theme's text on it"
expect '.i:hover{background:var(--om-accent,#1a9fff)}' "a solid stays strong when another rule gives it dark text"
pass "colors, corners, shadows and fonts are rewritten"

[[ $(node -e 'process.stdout.write(require(process.argv[1])(require("fs").readFileSync(process.argv[2], "utf8")))' \
  "$ROOT/pages/rewrite.js" "$test_dir/shipped/css/chunk~aaaaaaaaaa.css") == "${css#*$'\n'}" ]] || fail "store pages are rewritten like the client"
pass "store pages are rewritten like the client"

for launcher in "$test_dir"/launchers/*; do
  started="$steam/${launcher##*/}/steamwebhelper.sh"
  [[ $(stat -c %s "$started") == "$(stat -c %s "$launcher")" ]] || fail "${launcher##*/}'s browser script keeps the size Steam checks"
  printf '#!/bin/bash\nprintf "%%s\\n" "$PWD" "$@" >"%s/started"\n' "$test_dir" >"$steam/${launcher##*/}/steamwebhelper"
  chmod +x "$steam/${launcher##*/}/steamwebhelper"
  (cd / && bash "$started" -one "two words")
  [[ $(tail -n +2 "$test_dir/started") == $'-one\ntwo words\n--load-extension=../omarchy' && -f "$(head -1 "$test_dir/started")/../omarchy/manifest.json" ]] ||
    fail "${launcher##*/}'s browser starts with the extension that themes the store" "$(<"$test_dir/started")"
done
pass "Steam's browser starts with the extension that themes the store"

touch "$test_dir/before"
run
[[ -z $(find "$ui" "$steam"/{omarchy,steamrt64,steamrtarm64} -type f -newer "$test_dir/before") ]] || fail "a second run writes nothing"
pass "a second run writes nothing"
[[ $(grep -c "^systemd-run" "$test_dir/units") == 1 ]] || fail "a watcher that is running is left alone"
pass "a watcher that is running is left alone"

cp "$colors" "$test_dir/colors.whole"
sed -i '/^accent/d' "$colors"
run 2>/dev/null || fail "a theme whose colors can't be read is skipped, not an error"
[[ -z $(find "$ui" -type f -newer "$test_dir/before") ]] || fail "a skipped theme leaves Steam as it was"
mv "$test_dir/colors.whole" "$colors"
pass "a theme whose colors can't be read is skipped"

# A file of an update still in progress, over one that is already themed: longer
# than the import, and once the size the old manifest names.
chunk=css/chunk~bbbbbbbbbb.css
for partial in '.new{color:#abcdef;background:#fedcba;border:0}' "$(sed 's/fff/eee/' "$test_dir/shipped/$chunk")"; do
  ship
  run
  printf '%s' "$partial" >"$ui/$chunk"
  run
  [[ $(<"$ui/$chunk") == "$partial" ]] || fail "a file an update is writing is left alone" "$(<"$ui/$chunk")"
done
pass "a file an update is writing is left alone"

ship
run
echo '{ "plugins": [' >"$test_dir/.config/omarchy/shell.json"
theme "$copy/steam-theme" sync
cmp -s "$ui/index.html" "$test_dir/shipped/index.html" && fail "a shell.json still being written turns nothing off"
echo '{ "plugins": [] }' >"$test_dir/.config/omarchy/shell.json"
theme "$copy/steam-theme" sync
diff -r "$test_dir/shipped" "$ui" >/dev/null || fail "turning the plugin off puts every file of Steam's back" "$(diff -r "$test_dir/shipped" "$ui")"
for launcher in "$test_dir"/launchers/*; do
  cmp "$launcher" "$steam/${launcher##*/}/steamwebhelper.sh" || fail "turning the plugin off puts the browser's script back"
done
[[ ! -e $steam/omarchy ]] || fail "turning the plugin off removes the extension"
[[ ! -e $copy && $(tail -1 "$test_dir/units") == "systemctl --user stop omarchy-steam-theme.path" ]] || fail "turning the plugin off stops the watcher"
echo '{ "plugins": [{ "id": "rndaom.steam-theme" }] }' >"$test_dir/.config/omarchy/shell.json"
pass "turning the plugin off puts every file of Steam's back"

ship
run
mv "$plugin" "$test_dir/removed"
theme "$copy/steam-theme" sync
diff -r "$test_dir/shipped" "$ui" >/dev/null || fail "removing the plugin's folder puts every file of Steam's back"
mv "$test_dir/removed" "$plugin"
pass "removing the plugin's folder puts every file of Steam's back"

ship
run
page="<html>another theme, longer than what Steam's own page takes up once it is patched to load ours</html>"
printf '%s' "$page" >"$ui/index.html"
sed -i 's/#101010/#202020/' "$colors"
touch "$test_dir/before"
run
[[ -z $(find "$ui" -type f -newer "$test_dir/before") ]] || fail "a Steam another theme manages is left alone"
pass "a Steam another theme manages is left alone"

ship
sed -i 's/#3366ff/rgb(51, 102, 255)/' "$colors"
run
grep -q -- '--om-accent:#3366ff' "$ui/css/omarchy.css" || fail "a theme color can be written as rgb()"
pass "a theme color can be written as rgb()"
