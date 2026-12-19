#!/bin/bash
# CI: click the title bar buttons (hyprbars) with a virtual mouse and see what happens.
# Needs a running Hyprland (HYPRLAND_INSTANCE_SIGNATURE) and wlrctl. Writes to $1.
LOG=${1:-/tmp/titlebar.log}
win() { hyprctl -j clients | python3 -c "import json,sys; c=[x for x in json.load(sys.stdin) if x['title']=='$1']; print(json.dumps(c[0]) if c else '{}')"; }
field() { python3 -c "import json,sys; d=json.loads(sys.argv[1]); print(eval(sys.argv[2]))" "$1" "$2"; }
click_at() { hyprctl dispatch movecursor "$1" "$2" >/dev/null; sleep 0.3; wlrctl pointer click left; sleep 1; }
{
echo "== hyprbars loaded: $(hyprctl plugin list 2>&1 | head -3 | tr '\n' ' ')"
echo "== options: bar_height=$(hyprctl getoption plugin:hyprbars:bar_height -j 2>&1 | tr -d '\n ')"
MON=$(hyprctl -j monitors | python3 -c "import json,sys; print(json.load(sys.stdin)[0]['name'])")
for scale in 1 1.25 1.5; do
hyprctl keyword monitor "$MON,preferred,0x0,$scale" >/dev/null; sleep 1.5
echo "== scale $scale"
for mode in tiled floating; do
  for btn in min max close; do
    title="TB-$mode-$btn"
    hyprctl dispatch exec "[workspace 3 silent] foot -T $title" >/dev/null; sleep 2
    hyprctl dispatch workspace 3 >/dev/null; sleep 0.5
    [ $mode = floating ] && { hyprctl dispatch setfloating "title:^$title\$" >/dev/null; hyprctl dispatch resizewindowpixel "exact 700 450,title:^$title\$" >/dev/null; hyprctl dispatch centerwindow >/dev/null; sleep 0.8; python3 "$(dirname "$0")/../iso/config/includes.chroot/usr/lib/udaya/fit-windows"; sleep 0.5; }
    hyprctl dispatch focuswindow "title:^$title\$" >/dev/null; sleep 0.5
    W=$(win "$title"); X=$(field "$W" "d['at'][0]"); Y=$(field "$W" "d['at'][1]"); WW=$(field "$W" "d['size'][0]")
    # hyprbars: padding 12, buttons 15 wide with 9 between, right to left: close, max, min; bar 30 high, above the window
    case $btn in close) k=0;; max) k=1;; min) k=2;; esac
    BX=$((X + WW - 12 - 7 - k * 24)); 
    for BY in $((Y - 15)) $((Y + 15)); do
      W1=$(win "$title"); [ "$W1" = "{}" ] && break
      before="ws=$(field "$W1" "d['workspace']['name']") fs=$(field "$W1" "d['fullscreen']")"
      click_at $BX $BY
      W2=$(win "$title")
      after=$([ "$W2" = "{}" ] && echo closed || echo "ws=$(field "$W2" "d['workspace']['name']") fs=$(field "$W2" "d['fullscreen']")")
      echo "s$scale $mode $btn window at=$X,$Y size=$WW click=$BX,$BY : $before -> $after"
      [ "$after" != "${before}" ] && break
    done
    hyprctl dispatch closewindow "title:^$title\$" >/dev/null 2>&1; sleep 0.5
  done
done
done
hyprctl keyword monitor "$MON,preferred,0x0,1" >/dev/null; sleep 1
hyprctl dispatch workspace 2 >/dev/null
} >> "$LOG" 2>&1
