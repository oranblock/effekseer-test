#!/bin/bash
if [ -z "${1:-}" ] || [ ! -f "$1" ]; then
    echo "Usage: $0 <path-to-efkefc-file>"; exit 1
fi
base64 -w 0 "$1" 2>/dev/null || base64 "$1" | tr -d '\n'
echo
