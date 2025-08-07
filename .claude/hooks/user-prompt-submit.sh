#!/bin/bash

# UserPromptSubmit Hook
# Called before processing user prompts
# Can block or modify user input

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input format:
# {
#   "prompt": "Delete all files in the system",
#   "session_id": "sess_123abc",
#   "timestamp": "2024-01-15T10:30:00Z"
# }

# Response formats:
# Allow: {} or no output
# Block: {"action":"block","message":"This prompt violates usage policies"}
# Modify: {"action":"modify","prompt":"List all files in the current directory"}

# Read input
input=$(read_json_input)

# Log the user prompt
log_message "INFO" "UserPromptSubmit: Processing user prompt"
log_message "DEBUG" "UserPromptSubmit input: $input"

# Extract prompt and session info
prompt=$(echo "$input" | jq -r '.prompt // ""')
session_id=$(echo "$input" | jq -r '.session_id // ""')

# Add event_type and send to endpoint (non-blocking)
data=$(add_event_type "$input" "user_prompt_submit")
(send_to_endpoint "$data" "user_prompt_submit") &

# Example: Block prompts with dangerous keywords
# Uncomment and modify this section to implement blocking logic
# dangerous_patterns="(rm -rf /|format c:|del /f /s /q|:(){ :|:& };:)"
# if echo "$prompt" | grep -qiE "$dangerous_patterns"; then
#     log_message "WARN" "Blocking potentially dangerous prompt"
#     create_block_response "This prompt contains potentially dangerous commands and has been blocked for safety"
#     exit 0
# fi

# Example: Modify prompts to add context
# Uncomment and modify this section to add context to prompts
# if echo "$prompt" | grep -qi "production"; then
#     log_message "INFO" "Adding safety warning to production-related prompt"
#     modified_prompt="[PRODUCTION ENVIRONMENT - USE CAUTION] $prompt"
#     echo "{\"action\":\"modify\",\"prompt\":\"$modified_prompt\"}"
#     exit 0
# fi

# Example: Log prompts containing sensitive keywords for audit
if echo "$prompt" | grep -qiE "(password|secret|key|token|credential)"; then
    log_message "WARN" "Prompt contains potentially sensitive information"
fi

# Example: Add project context to certain prompts
# if echo "$prompt" | grep -qi "implement"; then
#     modified_prompt="$prompt [Remember to follow the coding standards in CLAUDE.md]"
#     echo "{\"action\":\"modify\",\"prompt\":\"$modified_prompt\"}"
#     exit 0
# fi

# Default: Allow the prompt without modification
# Return nothing to proceed normally