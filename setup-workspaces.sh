#!/bin/bash
#
# 接続中のモニターを aerospace list-monitors で取得し、
# ワークスペースを左から順に割り当てる。
#
# 割り当て:
#   3台: 左=1-6, 中央=A-G, 右=S-V
#   2台: 左=1-6, 右=A-G,S-V
#   1台: すべて左モニター
#

set -e
LOG="$HOME/.config/aerospace/setup-workspaces.log"
exec 1> >(tee -a "$LOG") 2>&1
echo "--- $(date '+%Y-%m-%d %H:%M:%S') ---"

# 接続モニター一覧を取得（ID と名前、1モニター1行）
RAW=$(aerospace list-monitors --format "%{monitor-id}%{tab}%{monitor-name}%{newline}" 2>/dev/null | sed '/^$/d' || true)
if [ -z "$RAW" ]; then
  echo "Error: aerospace list-monitors returned nothing (AeroSpace may not be running)."
  exit 1
fi

# モニター数を取得
MONITOR_COUNT=$(aerospace list-monitors --count 2>/dev/null || echo "0")
echo "Monitor count: $MONITOR_COUNT"

# 行ごとに分け、先頭の数値(ID)でソート → 左から 1, 2, 3 番目
# ソート後の1行目=左、2行目=中央/右、3行目=右
SORTED=$(echo "$RAW" | while IFS= read -r line; do
  id=$(echo "$line" | cut -f1)
  name=$(echo "$line" | cut -f2-)
  [ -n "$id" ] && printf "%s\t%s\n" "$id" "$name"
done | sort -n)

MONITOR_1=$(echo "$SORTED" | sed -n '1p' | cut -f1)
MONITOR_2=$(echo "$SORTED" | sed -n '2p' | cut -f1)
MONITOR_3=$(echo "$SORTED" | sed -n '3p' | cut -f1)

echo "Left  (1-6):   monitor id = $MONITOR_1"
echo "Center(A-G):  monitor id = $MONITOR_2"
echo "Right (S-V):  monitor id = $MONITOR_3"

move() {
  [ -z "$2" ] && return
  aerospace move-workspace-to-monitor --workspace "$1" "$2" 2>/dev/null || true
}

case "$MONITOR_COUNT" in
  1)
    for w in A B C D E F G S T U V; do move "$w" "$MONITOR_1"; done
    echo "Applied: 1 monitor (all workspaces on one)."
    ;;
  2)
    for w in 1 2 3 4 5 6; do move "$w" "$MONITOR_1"; done
    for w in A B C D E F G S T U V; do move "$w" "$MONITOR_2"; done
    echo "Applied: 2 monitors (1-6 left, A-V right)."
    ;;
  3)
    for w in 1 2 3 4 5 6; do move "$w" "$MONITOR_1"; done
    for w in A B C D E F G; do move "$w" "$MONITOR_2"; done
    for w in S T U V; do move "$w" "$MONITOR_3"; done
    echo "Applied: 3 monitors (1-6 left, A-G center, S-V right)."
    ;;
  *)
    echo "No change (monitor count $MONITOR_COUNT not 1/2/3)."
    ;;
esac

echo "Done."
