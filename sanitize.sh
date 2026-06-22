#!/bin/bash

# Checking if exactly one input log file is provided
if [ $# -ne 1 ]; then
    echo "Usage: bash sanitize.sh <log_file>"
    exit 1
fi

INPUT_FILE="$1"

# Verifying that the input file exists
if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: File '$INPUT_FILE' not found."
    exit 1
fi

OUTPUT_FILE="clean_log.csv"

# Performing the required operations using sed
# 1. Removing Corruption
# 2. Anonymize user=root
# 3. Anonymize user=admin
# 4. Standardize Delimeters
sed \
    -e '/\[CORRUPT-DATA\]/d' \
    -e 's/user=root/user=SYS_ADMIN/g' \
    -e 's/user=admin/user=SYS_ADMIN/g' \
    -e 's/|/,/g' \
    "$INPUT_FILE" > "$OUTPUT_FILE"

echo "Sanitization complete. Output saved to: $OUTPUT_FILE"