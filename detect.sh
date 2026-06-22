#!/bin/bash

# Checking if exactly three input files are provided
if [ $# -ne 3 ]; then
    echo "Usage: bash detect.sh <clean_log_file> <whitelist_file> <output_file>"
    exit 1
fi

LOG_FILE="$1"
WHITELIST_FILE="$2"
OUTPUT_FILE="$3"

# Verifying that both input files exist
if [ ! -f "$LOG_FILE" ]; then
    echo "Error: Log file '$LOG_FILE' not found."
    exit 1
fi
if [ ! -f "$WHITELIST_FILE" ]; then
    echo "Error: Whitelist file '$WHITELIST_FILE' not found."
    exit 1
fi

# Initialize (or clear) the output file
touch "$OUTPUT_FILE" && truncate -s 0 "$OUTPUT_FILE"

# 1. Identify Attackers : Use awk to parse the log and count number of failed attempts per IP address
SUSPECT_LIST=$(awk '
    BEGIN { FS="," }
    /Failed password/ {
        for (i = 1; i <= NF; i++) {
            gsub(/^[ \t]+|[ \t]+$/, "", $i)
            if ($i ~ /^ip=/) {
                split($i, a, "=")
                ip_count[a[2]]++
            }
        }
    }
    END {
        for (ip in ip_count) {
            if (ip_count[ip] > 10)           # 2. Threshold Check
                print ip_count[ip], ip
        }
    }
' "$LOG_FILE")


if [ -z "$SUSPECT_LIST" ]; then
    echo "No IPs exceeded the threshold of 10 failed attempts."
    exit 0
fi

# 3. Whitelist Cross Reference : checking whether the suspect IP is trusted or not
# Outer Loop : Iterate through each suspect IP as identified by awk
while read -r COUNT SUSPECT_IP; do

    IS_WHITELISTED=0

    # Inner Loop : Comparing with every trusted IP given in the whitelist
    while IFS= read -r TRUSTED_IP; do
        TRUSTED_IP="${TRUSTED_IP%$'\r'}"
        [ -z "$TRUSTED_IP" ] && continue     # Skip empty lines

        # Checking whether it matches with a trusted IP
        if [ "$SUSPECT_IP" = "$TRUSTED_IP" ]; then
            IS_WHITELISTED=1   # Safe
            break              # Exit the inner loop as this IP is found in whitelist
        fi
    done < "$WHITELIST_FILE"

    # 4. Action : If the IP is not in the whitelist, generate the blocking command
    if [ "$IS_WHITELISTED" -eq 0 ]; then
        echo "iptables -A INPUT -s $SUSPECT_IP -j DROP # Blocked after $COUNT failed attempts" >> "$OUTPUT_FILE"
    fi

done < <(echo "$SUSPECT_LIST")

echo "Firewall rules written to: $OUTPUT_FILE"