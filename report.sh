#!/bin/bash

# Checking if the input clean_log file is provided
if [ $# -ne 1 ]; then
    echo "Usage: bash report.sh <clean_log_file>"
    exit 1
fi

LOG_FILE="$1"

# Verifying the log file exists
if [ ! -f "$LOG_FILE" ]; then
    echo "Error: File '$LOG_FILE' not found."
    exit 1
fi

echo "Target Port Analysis"
echo "--------------------"


# Pipeline Logic: 
grep "Failed password" "$LOG_FILE" | \
    # 1. Use sed to capture only the numeric port value matches everything up to 'port=', captures the digits (\([0-9]*\)), 
    # and replaces the whole line with just those digits (\1)
    sed 's/.*port=\([0-9]*\).*/\1/' | \
    # 2. Use awk to count occurrences using an associative array
    awk '{ 
        # For each port number ($1), increment its count in the ports array
        ports[$1]++ 
    } 
    END { 
        # After reading all lines, loop through the array
        for (p in ports) 
            # Print the total count and the port number
            print ports[p], p 
    }' | \
    # 3. Sort results numerically (-n) in reverse (-r) based on the count
    sort -rn | \
    # 4. Final formatting for the report
    awk '{ printf "Port %-5s : %d attempts\n", $2, $1 }'