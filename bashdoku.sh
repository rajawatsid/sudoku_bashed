#!/usr/bin/env bash

declare -a board     # 81 cells in a flat array: cell i is row i/9, column i%9. 0 = empty
declare -a fixed     # 1 = original number, 0 = player can edit
cur=0                # cursor position, 0..80

# randomly generate some numbers
for ((i=0; i<81; i++)); do
  board[i]=0
  fixed[i]=0

  if ((RANDOM % 100 < 35)); then
    board[i]=$((RANDOM % 9 + 1))
    fixed[i]=1
  fi
done


logo() {
cat << "EOF"
 ____      __       ______  _    _  _____      ___    _   __ _    _
|  _ \    /  \     /  ____|| |  | ||  __ \    /   \  | | / /| |  | |
| |_) )  / /\ \   |  /___  | |__| || |  \ \  /  ^  \ | |/ / | |  | |
|  _ <  / /__\ \   \___  \ |  __  || |   | ||  | |  ||   \  | |  | |
| |_) )/  ____  \  ____/  || |  | || |__/ /  \  v  / | |\ \ | \__/ |
|____//__/    \__\|______/ |_|  |_||_____/    \___/  |_| \_\ \____/
EOF
}


draw() {
  local r c i ch line

  printf '\033[H'

  logo
  echo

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
  echo "hjkl / Arrow keys: Move"
  echo "1-9: Enter number | 0 / Backspace: Erase"
  echo "Q: Quit"

}


move() {
  local r=$((cur/9 + $1))
  local c=$((cur%9 + $2))

  ((r < 0 || r > 8 || c < 0 || c > 8)) && return

  cur=$((r*9 + c))
}


# clear screen before starting the game
tput smcup
tput civis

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
    [1-9])
      if ((fixed[cur] == 0)); then
        board[cur]=$key
      fi
      ;;

    # erase cell
    0|$'\x7f'|$'\x08')
      if ((fixed[cur] == 0)); then
        board[cur]=0
      fi
      ;;

    # quit
    q|Q) break ;;

  esac
done

tput cnorm
tput rmcup
echo "Thanks for playing :)"