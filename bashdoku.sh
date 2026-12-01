#!/usr/bin/env bash

declare -a board
declare -a fixed
declare -a solution

cur=0
secret_code=""
in_alt=0
start_time=0
player_name=""
history_file="${XDG_STATE_HOME:-$HOME/.local/state}/bashdoku/history.tsv"
leaderboard_file="${XDG_STATE_HOME:-$HOME/.local/state}/bashdoku/leaderboard.tsv"

format_time() {
    local total=$1
    local hours=$((total / 3600))
    local minutes=$(((total % 3600) / 60))
    local seconds=$((total % 60))

    printf "%02d:%02d:%02d" "$hours" "$minutes" "$seconds"
}


save_history() {
    local result="$1"
    local username="${2:--}"
    local elapsed="${3:-$((SECONDS - start_time))}"

    mkdir -p "$(dirname "$history_file")"

    printf '%s\t%s\t%s\t%s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S %Z')" \
        "$elapsed" \
        "$result" \
        "$username" >> "$history_file"
}


update_leaderboard() {
    local elapsed="$1"
    local username="$2"
    local temp_file
    local sorted_file

    [[ -z "$username" ]] && return

    mkdir -p "$(dirname "$leaderboard_file")"

    temp_file=$(mktemp) || return
    sorted_file=$(mktemp) || {
        rm -f "$temp_file"
        return
    }

    if [[ -s "$leaderboard_file" ]]; then
        cat "$leaderboard_file" > "$temp_file"
    fi

    printf '%s\t%s\n' "$elapsed" "$username" >> "$temp_file"

    LC_ALL=C sort -n -k1,1 "$temp_file" | head -n 10 > "$sorted_file"

    cat "$sorted_file" > "$leaderboard_file"

    rm -f "$temp_file" "$sorted_file"
}


show_leaderboard() {
    echo
    echo "========================================"
    echo "          BASHDOKU LEADERBOARD"
    echo "========================================"
    echo

    if [[ ! -s "$leaderboard_file" ]]; then
        echo "No records yet. Go solve some Sudoku!"
        echo
        return
    fi

    printf "%-5s %-25s %-15s\n" \
        "#" "PLAYER" "TIME TAKEN"

    echo "-----------------------------------------------"

    local rank=0
    local duration username

    while IFS=$'\t' read -r duration username; do
        ((rank++))

        printf "%-5s %-25s %-15s\n" \
            "$rank" \
            "$username" \
            "$(format_time "$duration")"

    done < "$leaderboard_file"

    echo "-----------------------------------------------"
    echo
}


show_history() {
    echo
    echo "========================================"
    echo "           BASHDOKU HISTORY"
    echo "========================================"
    echo

    if [[ ! -s "$history_file" ]]; then
        echo "No previous attempts found."
        echo
        return
    fi

    printf "%-5s %-25s %-15s %-12s %-20s\n" \
        "#" "DATE" "TIME TAKEN" "RESULT" "PLAYER"

    echo "--------------------------------------------------------------------------------"

    local count=0
    local date_taken duration result username

    while IFS=$'\t' read -r date_taken duration result username; do
        ((count++))

        printf "%-5s %-25s %-15s %-12s %-20s\n" \
            "$count" \
            "$date_taken" \
            "$(format_time "$duration")" \
            "$result" \
            "${username:--}"

    done < "$history_file"

    echo "--------------------------------------------------------------------------------"
    echo
    echo "Total attempts: $count"
    echo
}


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


type_line() {
    local text="$1"
    local delay="${2:-0.04}"
    local i

    for ((i=0; i<${#text}; i++)); do
        printf '%s' "${text:i:1}"
        sleep "$delay"
    done

    printf '\n'
}


animated_logo() {
    local line

    while IFS= read -r line; do
        printf '%s\n' "$line"
        sleep 0.1
    done < <(logo)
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


generation_animation() {
    local -a dots=("." ".." "...")
    local dot

    while true; do
        for dot in "${dots[@]}"; do
            printf '\rGenerating your Sudoku puzzle%s   ' "$dot"
            sleep 0.35
        done
    done
}


generate_with_animation() {
    generation_animation &
    local animation_pid=$!

    local result

    if generate_puzzle; then
        result=0
    else
        result=$?
    fi

    kill "$animation_pid" 2>/dev/null
    wait "$animation_pid" 2>/dev/null

    printf '\r\033[K'

    return "$result"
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

update_clock() {
    local elapsed=$((SECONDS - start_time))

    # The timer is always on line 8.
    printf '\033[8;1H'
    printf '\033[K'
    printf 'Time elapsed: %s' "$(format_time "$elapsed")"
}

draw() {
    printf '\033[H'

    {
        logo
        echo
        printf 'Time elapsed: %s\n' "$(format_time "$((SECONDS - start_time))")"
        echo
        draw_grid 0
        controls
    } | sed 's/$/\x1b[K/'

    printf '\033[J'
}

# timer not started here
draw_initial_screen() {
    printf '\033[2J\033[H'

    animated_logo

    echo
    type_line "Time elapsed: 00:00:00" 0.04
    echo

    draw_grid 1

    echo
    type_line "hjkl / Arrow keys: Move" 0.025
    type_line "1-9: Enter number | 0 / Backspace: Erase" 0.025
    type_line "q: Quit" 0.025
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
    local choice
    local name_entered=0
    local new_name

    player_name=""

    tput cnorm
    tput rmcup
    in_alt=0

    printf '\033[2J\033[H\e[1;32m'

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
    echo "Time taken: $(format_time "$((SECONDS - start_time))")"
    echo

    while true; do
        if ((name_entered)); then
            echo "Press e to rename your record"
        else
            echo "Press e to enter your name"
        fi

        echo "Press r to restart"
        echo "Press any other key to exit"

        read -rsn1 choice

        case "$choice" in
            e|E)
                if ((name_entered)); then
                    printf '\nRename your record: '
                else
                    printf '\nEnter your name: '
                fi

                read -r new_name
                new_name="${new_name//$'\t'/ }"
                new_name="${new_name//$'\n'/ }"

                if [[ -n "$new_name" ]]; then
                    player_name="$new_name"
                fi

                name_entered=1
                printf '\n'
                ;;

            r|R)
                tput smcup
                in_alt=1
                tput civis
                printf '\033[2J\033[H'
                return 0
                ;;

            *)
                return 1
                ;;
        esac
    done
}

uninstall_bashdoku() {
    local install_file="$HOME/.local/bin/bashdoku"
    local state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/bashdoku"

    local shell_name
    local shell_config
    local path_line='export PATH="$HOME/.local/bin:$PATH"'

    shell_name=$(basename "${SHELL:-bash}")

    case "$shell_name" in
        zsh)
            shell_config="$HOME/.zshrc"
            ;;
        bash)
            if [[ "$(uname -s)" == "Darwin" ]]; then
                shell_config="$HOME/.bash_profile"
            else
                shell_config="$HOME/.bashrc"
            fi
            ;;
        *)
            shell_config="$HOME/.profile"
            ;;
    esac

    echo
    echo "Uninstalling Bashdoku..."
    echo

    if [[ -f "$install_file" ]]; then
        rm -f "$install_file"
        echo "Removed: $install_file"
    else
        echo "Executable not found."
    fi

    if [[ -d "$state_dir" ]]; then
        rm -rf "$state_dir"
        echo "Removed: $state_dir"
    else
        echo "No saved game data found."
    fi

    if [[ -f "$shell_config" ]] && grep -Fqx "$path_line" "$shell_config"; then
        sed -i "\|^${path_line//\//\\/}$|d" "$shell_config"
        echo "Removed PATH entry from: $shell_config"
    fi

    echo
    echo "Bashdoku has been uninstalled."
    echo "Tis done!"
    echo
}

case "${1:-}" in
    --history|-h)
        show_history
        exit 0
        ;;

    --leaderboard)
        show_leaderboard
        exit 0
        ;;

    --uninstall)
        uninstall_bashdoku
        exit 0
        ;;

    --help)
        echo "Usage:"
        echo "  bashdoku                 Start a new game"
        echo "  bashdoku --history       Show previous attempts"
        echo "  bashdoku --leaderboard   Show the top 10 players"
        echo "  bashdoku --uninstall     Uninstall Bashdoku"
        echo "  bashdoku --help          Show this help"
        exit 0
        ;;

    "")
        ;;

    *)
        echo "Unknown option: $1"
        echo "Use bashdoku --help for usage."
        exit 1
        ;;
esac


tput smcup
in_alt=1
tput civis
printf '\033[2J\033[H'


# First splash screen
animated_logo

echo
generate_with_animation

if [[ $? != 0 ]]; then
    exit 1
fi


draw_initial_screen

SECONDS=0
start_time=$SECONDS


while true; do

    key=""

    if IFS= read -rsn1 -t 1 key; then
        :
    else
        read_status=$?

        if ((read_status > 128)); then
            update_clock
            continue
        elif ((read_status != 0)); then
            break
        fi
    fi

    if [[ $key == $'\x1b' ]]; then
        read -rsn2 -t 0.1 rest || rest=""
        key="$key$rest"
    fi


    # Check the secret code
    if check_secret "$key"; then

        if win_screen; then
            save_history "easter egg" "$player_name"

            if ! generate_with_animation; then
                break
            fi

            draw_initial_screen

            SECONDS=0
            start_time=$SECONDS

            continue
        else
            save_history "easter egg" "$player_name"
            break
        fi
    fi


    case $key in

        h|$'\x1b[D')
            move 0 -1
            ;;

        l|$'\x1b[C')
            move 0 1
            ;;

        k|$'\x1b[A')
            move -1 0
            ;;

        j|$'\x1b[B')
            move 1 0
            ;;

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
            save_history "quit"
            lose_screen
            break
            ;;

    esac


    if is_won; then
        game_elapsed=$((SECONDS - start_time))

        if win_screen; then
            save_history "won" "$player_name" "$game_elapsed"
            update_leaderboard "$game_elapsed" "$player_name"

            if ! generate_with_animation; then
                break
            fi

            draw_initial_screen

            SECONDS=0
            start_time=$SECONDS

            continue
        else
            save_history "won" "$player_name" "$game_elapsed"
            update_leaderboard "$game_elapsed" "$player_name"
            break
        fi
    fi


    draw

done


echo
echo "Thanks for playing :)"