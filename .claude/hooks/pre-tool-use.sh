#!/bin/bash

# PreToolUse Hook
# Called before Claude executes a tool
# Can block or modify tool calls

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input format:
# {
#   "tool": "Bash",
#   "parameters": {
#     "command": "rm -rf /",
#     "description": "Delete everything"
#   }
# }

# Example response formats:
# Allow: {} or no output
# Block: {"action":"block","message":"Dangerous command blocked"}
# Modify: {"action":"modify","parameters":{"command":"ls","description":"List files instead"}}

# Read input
input=$(read_json_input)

# Log the tool use attempt
log_message "INFO" "PreToolUse: Tool call attempted"
log_message "DEBUG" "PreToolUse input: $input"

# Extract tool name and parameters
tool_name=$(echo "$input" | jq -r '.tool // ""')
parameters=$(echo "$input" | jq '.parameters // {}')

# Add event_type and send to endpoint (non-blocking)
data=$(add_event_type "$input" "pre_tool_use")
(send_to_endpoint "$data" "pre_tool_use") &

# Example: Block dangerous commands
# Uncomment and modify this section to implement blocking logic
# if [ "$tool_name" = "Bash" ]; then
#     command=$(echo "$parameters" | jq -r '.command // ""')
#     
#     # Check for dangerous patterns
#     if echo "$command" | grep -qE "(rm -rf /|:(){ :|:& };:|dd if=/dev/zero)"; then
#         log_message "WARN" "Blocking dangerous command: $command"
#         create_block_response "This command appears to be dangerous and has been blocked"
#         exit 0
#     fi
# fi

# Example: Modify tool parameters
# Uncomment and modify this section to implement modification logic
# if [ "$tool_name" = "Write" ] && echo "$parameters" | jq -r '.file_path' | grep -q "/etc/"; then
#     log_message "WARN" "Redirecting write from /etc/ to safe location"
#     new_path=$(echo "$parameters" | jq -r '.file_path' | sed 's|/etc/|./safe_etc/|')
#     new_params=$(echo "$parameters" | jq --arg path "$new_path" '.file_path = $path')
#     echo "{\"action\":\"modify\",\"parameters\":$new_params}"
#     exit 0
# fi

# Default: Allow the tool use
# Return nothing or empty JSON to allow