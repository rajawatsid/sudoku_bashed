#!/usr/bin/env bash

declare -a board     # 81 cells in a flat array: cell i is row i/9, column i%9. 0 = empty
cur=0                # cursor position, 0..80

for ((i=0; i<81; i++)); do board[i]=0; done


clear

while IFS= read -r line; do
    echo "$line"
    sleep 0.08
done << "EOF"
 ____      __        ______  _    _  _____      ___    _   __ _    _
|  _ \    /  \      /  ____\| |  | ||  __ \    /   \  | | / /| |  | |
| |_) )  / /\ \    |  /     | |__| || |  \ \  /  _  \ | |/ / | |  | |
|  _ <  / /__\ \   |__\___  |  __  || |   | ||  |_|  ||   \  | |  | |
| |_) )/  ____  \  ____/  / | |  | || |__/ /  \     / | |\ \ | \__/ |
|____//__/    \__\/______/  |_|  |_||_____/    \___/  |_| \_\ \____/
EOF
echo

sleep 1.5


draw() {
  local r c i ch line

  printf '\033[H'   # move terminal cursor to top-left

  echo "┌───────┬───────┬───────┐"

  for ((r=0; r<9; r++)); do
    # separator line for 3x3
    ((r > 0 && r % 3 == 0)) && echo "├───────┼───────┼───────┤"

    line="│"

    for ((c=0; c<9; c++)); do
      i=$((r*9 + c))
      ch=${board[i]}

      ((ch == 0)) && ch="."

      if ((i == cur)); then
        line+=" $(printf '\e[7m%s\e[0m' "$ch")"
      else
        line+=" $ch"
      fi

      ((c % 3 == 2)) && line+=" │"
    done

    echo "$line"
  done

  echo "└───────┴───────┴───────┘"

  echo
  echo "HJKL / Arrow keys: Move"
  echo "1-9: Enter number | 0 / Backspace: Erase | Q: Quit"

  printf '\033[J'   # clear everything below the board
}


move() {
  local r=$((cur/9 + $1))
  local c=$((cur%9 + $2))

  ((r < 0 || r > 8 || c < 0 || c > 8)) && return

  cur=$((r*9 + c))
}


printf '\033[2J\033[H'

while true; do
  draw

  read -rsn1 key || break

  # detect arrow keys
  if [[ $key == $'\x1b' ]]; then
    read -rsn2 -t 0.1 key || key=""
  fi

  case $key in

    # movement
    h|$'\x1b[D') move  0 -1 ;;
    l|$'\x1b[C') move  0  1 ;;
    k|$'\x1b[A') move -1  0 ;;
    j|$'\x1b[B') move  1  0 ;;

    # number input
    [1-9]) board[cur]=$key ;;

    # erase cell
    0|$'\x7f'|$'\x08') board[cur]=0 ;;

    # quit
    q|Q) break ;;

  esac
done

clear
echo "Thanks for playing :)"
echo "Thanks for HackClub!"
