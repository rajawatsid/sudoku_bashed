#!/usr/bin/env bash

declare -a board     # 81 cells in a flat array: cell i is row i/9, column i%9. 0 = empty
declare -a fixed     # 1 = original number, 0 = player can edit
cur=0                # cursor position, 0..80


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


cleanup() {
  tput cnorm 2>/dev/null
  tput rmcup 2>/dev/null
}

trap cleanup EXIT


# check for rules
valid() {
  local pos=$1
  local num=$2
  local r=$((pos / 9))
  local c=$((pos % 9))
  local i j idx
  local box_r=$((r / 3 * 3))
  local box_c=$((c / 3 * 3))

  # check row and column
  for ((i=0; i<9; i++)); do
    if ((board[r*9+i] == num)); then
      return 1
    fi

    if ((board[i*9+c] == num)); then
      return 1
    fi
  done

  # check 3x3 box
  for ((i=0; i<3; i++)); do
    for ((j=0; j<3; j++)); do
      idx=$(((box_r+i)*9 + box_c+j))

      if ((board[idx] == num)); then
        return 1
      fi
    done
  done

  return 0
}


# generate a completely filled sudoku board
generate_fill() {
  local pos n i j tmp

  for ((pos=0; pos<81; pos++)); do
    if ((board[pos] == 0)); then
      break
    fi
  done

  ((pos == 81)) && return 0

  # randomize numbers 1-9
  local -a nums=(1 2 3 4 5 6 7 8 9)

  for ((i=8; i>0; i--)); do
    j=$((RANDOM % (i+1)))

    tmp=${nums[i]}
    nums[i]=${nums[j]}
    nums[j]=$tmp
  done

  # try each randomized number
  for n in "${nums[@]}"; do

    if valid "$pos" "$n"; then
      board[pos]=$n

      if generate_fill; then
        return 0
      fi

      # go back if the number doesn't work
      board[pos]=0
    fi

  done

  return 1
}


# check if the generated puzzle can be solved
is_solvable() {
  local pos n

  for ((pos=0; pos<81; pos++)); do
    if ((board[pos] == 0)); then
      break
    fi
  done

  ((pos == 81)) && return 0

  # try numbers 1-9
  for ((n=1; n<=9; n++)); do

    if valid "$pos" "$n"; then
      board[pos]=$n

      if is_solvable; then
        board[pos]=0
        return 0
      fi

      board[pos]=0
    fi

  done

  return 1
}


# draw the sudoku grid
# argument 1 = animate, 0 = instant
draw_grid() {
  local animate=${1:-0}
  local r c i ch line

  line="┌───────┬───────┬───────┐"
  echo "$line"
  ((animate)) && sleep 0.04

  for ((r=0; r<9; r++)); do

    # separator line for 3x3
    if ((r > 0 && r % 3 == 0)); then
      echo "├───────┼───────┼───────┤"
      ((animate)) && sleep 0.04
    fi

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
    ((animate)) && sleep 0.04
  done

  echo "└───────┴───────┴───────┘"
  ((animate)) && sleep 0.04
}


controls() {
  echo
  echo "hjkl / Arrow keys: Move"
  echo "1-9: Enter number | 0 / Backspace: Erase"
  echo "Q: Quit"
}


draw() {
  printf '\033[H\033[2J'

  logo
  echo

  draw_grid 0
  controls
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
printf '\033[2J\033[H'


# show the logo line by line
while IFS= read -r line; do
  echo "$line"
  sleep 0.1
done < <(logo)

echo
echo "Generating your Sudoku puzzle..."
sleep 0.5


for ((i=0; i<81; i++)); do
  board[i]=0
  fixed[i]=0
done


# generate a valid sudoku board
if ! generate_fill; then
  echo "Couldn't generate a sudoku board :("
  exit 1
fi


# save the completed board
solution=("${board[@]}")


# remove 45 random numbers
removed=0

for ((i=0; i<81; i++)); do
  fixed[i]=1
done

while ((removed < 45)); do
  pos=$((RANDOM % 81))

  if ((fixed[pos] == 1)); then
    fixed[pos]=0
    board[pos]=0
    ((removed++))
  fi
done


# check if the generated puzzle is solvable
if ! is_solvable; then
  echo "Something went wrong while generating the puzzle :("
  exit 1
fi


# restore the original puzzle after checking
for ((i=0; i<81; i++)); do
  if ((fixed[i] == 0)); then
    board[i]=0
  else
    board[i]=${solution[i]}
  fi
done


# show the puzzle line by line
echo
draw_grid 1
controls


# start the game
while true; do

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

  draw

done

echo
echo "Thanks for playing :)"