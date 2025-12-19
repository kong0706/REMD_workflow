#!/bin/bash

OUTFILE="./output/exchange_rates_statistics.txt"
> "$OUTFILE"

for LOG in ./sim/sim_*/md.log
do
    echo "${LOG}:Repl  average probabilities:" >> "$OUTFILE"
    grep -A 2 "Repl  average probabilities" "$LOG" | tail -n 2 >> "$OUTFILE"

    echo "${LOG}:Repl  number of exchanges:" >> "$OUTFILE"
    grep -A 2 "Repl  number of exchanges" "$LOG" | tail -n 2 >> "$OUTFILE"

    echo "${LOG}:Repl  average number of exchanges:" >> "$OUTFILE"
    grep -A 2 "Repl  average number of exchanges" "$LOG" | tail -n 2 >> "$OUTFILE"

    echo "--" >> "$OUTFILE"
done

echo "Done. exchange_rates_statistics.txt generated."