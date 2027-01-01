#!/bin/sh
# Puts tools/shots_looks pictures side by side: one sheet per dungeon and one of all of them.
#   tools/looks_sheet.sh <out word> [sheet name]   ->  screens/<sheet>_<dungeon>_<out>.png and screens/<sheet>_all_<out>.png
cd "$(dirname "$0")/.." || exit 1
o="$1"; s="${2:-pt11_looks}"
t=$(mktemp -d)
rows=""
for d in sanctum shrine forge heartwood keep aerie understair thehollow; do
	f=""
	for w in room hall floor wall; do
		[ -f "screens/looks_${o}_${d}_${w}.png" ] && f="$f screens/looks_${o}_${d}_${w}.png"
	done
	[ -z "$f" ] && continue
	n=$d; [ "$d" = keep ] && n=burntkeep; [ "$d" = thehollow ] && n=hollow
	montage $f -depth 8 -tile 2x2 -geometry +4+4 -background '#222' -title "$n ($o)" -fill white -pointsize 20 "screens/${s}_${n}_${o}.png"
	montage $f -tile 4x1 -geometry 480x270+2+2 -background '#222' "$t/row_$d.png"
	rows="$rows -label $n $t/row_$d.png"
done
montage $rows -depth 8 -tile 1x -geometry +0+2 -background '#222' -fill white -pointsize 18 "screens/${s}_all_${o}.png"
rm -rf "$t"
