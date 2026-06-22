#!/bin/bash

# Checking if exactly one input log file is provided
if [ $# -ne 1 ]; then
    echo "Usage: bash timeline.sh <clean_log_file>"
    exit 1
fi

LOG_FILE="$1"

# Verifying that the input file exists
if [ ! -f "$LOG_FILE" ]; then
    echo "Error: File '$LOG_FILE' not found."
    exit 1
fi

# Pipeline Logic: 
grep "Failed password" "$LOG_FILE" | \
    # 1. Use sed to extract only the Hour (HH) from the timestamp
    # Pattern looks for: Start of line, YYYY-MM-DD, a space, then captures 2 digits \(..\)
    # The rest of the line is matched and discarded, replaced by the captured hour (\1)
    sed 's/^[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\} \([0-9]\{2\}\).*/\1/' | \
    # 2. Use awk to count attempts per hour
    awk '{ 
        # Increment the value in the hours array using the hour ($1) as the key
        hours[$1]++ 
    } 
    END { 
        # After processing the log, loop through each hour found
        for (h in hours) 
            # Print the count and the hour for sorting
            print hours[h], h 
    }' | \
    # 3. Sort by the hour so the timeline is chronological
    sort -k2 | \
    # 4. Final formatting
    awk '{ printf "Hour %s: %d failed attempts\n", $2, $1 }'