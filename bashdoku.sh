#!/usr/bin/env bash

declare -a board     # 81 cells in a flat array: cell i is row i/9, column i%9. 0 = empty
cur=0                # cursor position, 0..80

for ((i=0; i<81; i++)); do board[i]=0; done


cat << "EOF"
 ____       __
|  _ \     /  \ 
| |_) )   / /\ \ 
|  _ <   / /__\ \
| |_) ) /  ____  \
|____/ /__/    \__\
EOF
echo


draw() {
  local r c i ch line
  clear
  echo "┌───────┬───────┬───────┐"
  for ((r=0; r<9; r++)); do
    # separator line for 3x3
    ((r > 0 && r % 3 == 0)) && echo "├───────┼───────┼───────┤"
    line="│"
    for ((c=0; c<9; c++)); do
      i=$((r*9 + c))
      ch=${board[i]}
      ((ch == 0)) && ch="."
      line+=" $ch"
      ((c % 3 == 2)) && line+=" │"   # 3rd cell insert 
    done
    echo "$line"
  done
  echo "└───────┴───────┴───────┘"
}

move() {      
  local r=$((cur/9 + $1)) c=$((cur%9 + $2))
  ((r < 0 || r > 8 || c < 0 || c > 8)) && return
  cur=$((r*9 + c))
}

while true; do
  draw
  read -rsn1 key        # -r raw, -s silent (no echo), -n1 read one char
  case $key in
    h) move 0 -1 ;;
    l) move 0  1 ;;
    k) move -1 0 ;;
    j) move  1 0 ;;
    q) break ;;
  esac
done