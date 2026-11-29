#!/usr/bin/env bash

declare -a board     # 81 cells in a flat array: cell i is row i/9, column i%9. 0 = empty
cur=0                # cursor position, 0..80

for ((i=0; i<81; i++)); do board[i]=0; done


echo "┌───────┬───────┬───────┐"
echo "│ . . . │ . . . │ . . . │"
echo "│ . . . │ . . . │ . . . │"
echo "│ . . . │ . . . │ . . . │"
echo "├───────┼───────┼───────┤"
echo "│ . . . │ . . . │ . . . │"
echo "│ . . . │ . . . │ . . . │"
echo "│ . . . │ . . . │ . . . │"
echo "├───────┼───────┼───────┤"
echo "│ . . . │ . . . │ . . . │"
echo "│ . . . │ . . . │ . . . │"
echo "│ . . . │ . . . │ . . . │"
echo "└───────┴───────┴───────┘"
