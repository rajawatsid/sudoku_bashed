#!/usr/bin/env bash

declare -a board     # 81 cells in a flat array: cell i is row i/9, column i%9. 0 = empty
declare -a fixed     # 1 = original number, 0 = player can edit
declare -a solution

cur=0
secret_code=""
in_alt=0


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


check_secret() {
  local key="$1"
  local target="goodgameggs"

  case "$key" in
    [a-zA-Z])
      secret_code+="$key"

      if ((${#secret_code} > ${#target})); then
        secret_code="${secret_code: -${#target}}"
      fi
      ;;
    *)
      secret_code=""
      ;;
  esac

  [[ "$secret_code" == "$target" ]]
}


cleanup() {
  tput cnorm 2>/dev/null

  if ((in_alt)); then
    tput rmcup 2>/dev/null
    in_alt=0
  fi
}

trap cleanup EXIT


valid() {
  local pos=$1
  local num=$2
  local r=$((pos / 9))
  local c=$((pos % 9))
  local i j idx
  local box_r=$((r / 3 * 3))
  local box_c=$((c / 3 * 3))

  for ((i=0; i<9; i++)); do
    if ((board[r*9+i] == num)); then
      return 1
    fi

    if ((board[i*9+c] == num)); then
      return 1
    fi
  done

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


has_conflict() {
  local pos=$1
  local num=${board[pos]}

  ((num == 0)) && return 1

  board[pos]=0

  if valid "$pos" "$num"; then
    board[pos]=$num
    return 1
  fi

  board[pos]=$num
  return 0
}


generate_fill() {
  local pos n i j tmp

  for ((pos=0; pos<81; pos++)); do
    if ((board[pos] == 0)); then
      break
    fi
  done

  ((pos == 81)) && return 0

  local -a nums=(1 2 3 4 5 6 7 8 9)

  for ((i=8; i>0; i--)); do
    j=$((RANDOM % (i+1)))

    tmp=${nums[i]}
    nums[i]=${nums[j]}
    nums[j]=$tmp
  done

  for n in "${nums[@]}"; do
    if valid "$pos" "$n"; then
      board[pos]=$n

      if generate_fill; then
        return 0
      fi

      board[pos]=0
    fi
  done

  return 1
}


is_solvable() {
  local pos n

  for ((pos=0; pos<81; pos++)); do
    if ((board[pos] == 0)); then
      break
    fi
  done

  ((pos == 81)) && return 0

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


generate_puzzle() {
  local i pos removed=0

  cur=0
  secret_code=""

  for ((i=0; i<81; i++)); do
    board[i]=0
    fixed[i]=0
  done

  if ! generate_fill; then
    echo "Couldn't generate a sudoku board :("
    return 1
  fi

  solution=("${board[@]}")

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

  if ! is_solvable; then
    echo "Something went wrong while generating the puzzle :("
    return 1
  fi

  for ((i=0; i<81; i++)); do
    if ((fixed[i] == 0)); then
      board[i]=0
    else
      board[i]=${solution[i]}
    fi
  done

  return 0
}


draw_grid() {
  local animate=${1:-0}
  local r c i ch line
  local bad=0

  has_conflict "$cur" && bad=1

  line="┌───────┬───────┬───────┐"
  echo "$line"
  ((animate)) && sleep 0.04

  for ((r=0; r<9; r++)); do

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
        if ((bad)); then
          line+=" $(printf '\e[41;97m%s\e[0m' "$ch")"
        else
          line+=" $(printf '\e[7m%s\e[0m' "$ch")"
        fi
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
  echo "q: Quit"
}


draw() {
  printf '\033[H'
  { logo; echo; draw_grid 0; controls; } | sed 's/$/\x1b[K/'
  printf '\033[J'
}


move() {
  local r=$((cur/9 + $1))
  local c=$((cur%9 + $2))

  ((r < 0 || r > 8 || c < 0 || c > 8)) && return

  cur=$((r*9 + c))
}


is_won() {
  local i

  for ((i=0; i<81; i++)); do
    ((board[i] == 0)) && return 1
    has_conflict "$i" && return 1
  done

  return 0
}


lose_screen() {
  tput cnorm
  tput rmcup
  in_alt=0

  printf '\033[2J\033[H\e[1;31m'
  
  while IFS= read -r line; do
    printf '%s\n' "$line"
    sleep 0.08
  done << "EOF"
++========================================================================++
||    __     __ ___    _      _           _        ___    ____   ______   ||
||    \ \   / //   \  | |    | |         | |      /   \  / ___| |  ____|  ||
||     \ \ / //  ^  \ | |    | |         | |     /  ^  \ \ \___ | |       ||
||      \ V /|  | |  || |    | |         | |    |  | |  | \___ \| |__     ||
||       | | |  | |  || |    | |         | |    |  | |  |    | ||  __|    ||
||       | |  \  v  / |  \__/  |         | |____ \  v  /  ___/ /| |____   ||
||       |_|   \___/   \______/          |______| \___/  |____/ |______|  ||
++========================================================================++
EOF

  echo
  printf '\e[0m'
}


win_screen() {
  tput cnorm
  tput rmcup
  in_alt=0

  printf '\033[2J\033[H\e[1;32m'

  # Line-by-line YOU WON animation
  while IFS= read -r line; do
    printf '%s\n' "$line"
    sleep 0.08
  done << "EOF"
++===============================================================================++
||    __     __ ___   ___    ___       __                __ ___   ___     ___    ||
||    \ \   / //   \  | |    | |       \ \              / //   \  |  \    | |    ||
||     \ \ / //  ^  \ | |    | |        \ \            / //  ^  \ | |\\   | |    ||
||      \ V /|  | |  || |    | |         \ \    __    / /|  | |  || | \\  | |    ||
||       | | |  | |  || |    | |          \ \  /  \  / / |  | |  || |  \\ | |    ||
||       | |  \  v  /  \ \__/ /            \ \/ /\ \/ /   \  v  / | |   \\| |    ||
||       |_|   \___/    \____/              \__/  \__/     \___/  |_|    \__|    ||
++===============================================================================++
EOF

  printf '\e[0m'
  echo
  echo "Press any key to exit, except r"
  echo "Press r to restart"

  local choice
  read -rsn1 choice

  if [[ $choice == "r" || $choice == "R" ]]; then
    tput smcup
    in_alt=1
    tput civis
    printf '\033[2J\033[H'
    return 0
  fi

  return 1
}


# Start the alternate terminal screen
tput smcup
in_alt=1
tput civis
printf '\033[2J\033[H'


# Splash screen
while IFS= read -r line; do
  echo "$line"
  sleep 0.1
done < <(logo)

echo
echo "Generating your Sudoku puzzle..."
sleep 0.5


if ! generate_puzzle; then
  exit 1
fi


printf '\033[8;1H\033[J'
draw_grid 1
controls


while true; do

  read -rsn1 key || break

  if [[ $key == $'\x1b' ]]; then
    read -rsn2 -t 0.1 rest || rest=""
    key="$key$rest"
  fi

  # Check the secret code
  if check_secret "$key"; then

    if win_screen; then
      if ! generate_puzzle; then
        break
      fi

      draw
      continue
    else
      break
    fi

  fi

  case $key in

    h|$'\x1b[D') move  0 -1 ;;
    l|$'\x1b[C') move  0  1 ;;
    k|$'\x1b[A') move -1  0 ;;
    j|$'\x1b[B') move  1  0 ;;

    [1-9])
      if ((fixed[cur] == 0)); then
        board[cur]=$key
      fi
      ;;

    0|$'\x7f'|$'\x08')
      if ((fixed[cur] == 0)); then
        board[cur]=0
      fi
      ;;

    q|Q)
      lose_screen
      break
      ;;

  esac

  if is_won; then

    if win_screen; then
      if ! generate_puzzle; then
        break
      fi

      draw
      continue
    else
      break
    fi

  fi

  draw

done

echo
echo "Thanks for playing :)"