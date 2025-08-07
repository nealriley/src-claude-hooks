#!/bin/bash

# PreCompact Hook
# Called before conversation compaction
# Can control what gets compacted and when

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input format:
# {
#   "session_id": "sess_123abc",
#   "current_tokens": 95000,
#   "max_tokens": 100000,
#   "conversation_length": 150,
#   "oldest_message_age_minutes": 45,
#   "compaction_reason": "approaching_token_limit",
#   "proposed_compaction": {
#     "messages_to_remove": 50,
#     "tokens_to_free": 30000,
#     "keep_recent_messages": 100
#   }
# }

# Response formats:
# Allow compaction: {} or no output
# Block compaction: {"action":"block","message":"Compaction blocked - important context"}
# Modify compaction: {"action":"modify","keep_recent_messages":150,"preserve_patterns":["TODO","IMPORTANT"]}

# Read input
input=$(read_json_input)

# Log the pre-compact event
log_message "INFO" "PreCompact: Compaction requested"
log_message "DEBUG" "PreCompact input: $input"

# Extract compaction information
session_id=$(echo "$input" | jq -r '.session_id // ""')
current_tokens=$(echo "$input" | jq -r '.current_tokens // 0')
max_tokens=$(echo "$input" | jq -r '.max_tokens // 0')
conversation_length=$(echo "$input" | jq -r '.conversation_length // 0')
compaction_reason=$(echo "$input" | jq -r '.compaction_reason // ""')

# Extract proposed compaction details
messages_to_remove=$(echo "$input" | jq -r '.proposed_compaction.messages_to_remove // 0')
tokens_to_free=$(echo "$input" | jq -r '.proposed_compaction.tokens_to_free // 0')
keep_recent=$(echo "$input" | jq -r '.proposed_compaction.keep_recent_messages // 0')

# Log compaction details
log_message "INFO" "Session: $session_id, Reason: $compaction_reason"
log_message "INFO" "Current: ${current_tokens}/${max_tokens} tokens, $conversation_length messages"
log_message "INFO" "Proposed: Remove $messages_to_remove messages, free $tokens_to_free tokens"

# Add event_type and send to endpoint (non-blocking)
data=$(add_event_type "$input" "pre_compact")
(send_to_endpoint "$data" "pre_compact") &

# Example: Block compaction during critical operations
# Uncomment and modify this section to prevent compaction at important times
# if [ -f "/tmp/critical_operation_in_progress" ]; then
#     log_message "WARN" "Blocking compaction during critical operation"
#     create_block_response "Compaction blocked - critical operation in progress"
#     exit 0
# fi

# Example: Modify compaction to preserve more context
# Uncomment and modify to keep more recent messages or preserve patterns
# if [ "$conversation_length" -gt 200 ]; then
#     log_message "INFO" "Long conversation - preserving more context"
#     echo '{"action":"modify","keep_recent_messages":150}'
#     exit 0
# fi

# Example: Preserve messages with important keywords
# echo '{
#   "action": "modify",
#   "keep_recent_messages": 100,
#   "preserve_patterns": ["TODO", "IMPORTANT", "BUG", "FIXME", "ERROR"]
# }'
# exit 0

# Example: Alert on frequent compactions
if [ "$compaction_reason" = "approaching_token_limit" ]; then
    log_message "WARN" "Approaching token limit - compaction triggered"
fi

# Default: Allow compaction with default settings
# Return nothing to proceed normally