#!/usr/bin/env bash
# sudoku.sh - terminal sudoku in bash

# ---------- state ----------
declare -a board     # 81 cells in a flat array: cell i is row i/9, column i%9. 0 = empty
cur=0                # cursor position, 0..80

# start with an empty board
for ((i=0; i<81; i++)); do board[i]=0; done