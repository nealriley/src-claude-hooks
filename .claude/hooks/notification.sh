#!/bin/bash

# Notification Hook
# Called for permission requests and idle prompts
# Can approve/deny permissions or suppress notifications

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input formats:

# Permission request:
# {
#   "type": "permission_request",
#   "permission": "write",
#   "details": {
#     "file_path": "/etc/passwd",
#     "operation": "write"
#   }
# }

# Idle prompt:
# {
#   "type": "idle_prompt",
#   "message": "Claude has been idle for 5 minutes",
#   "idle_duration_seconds": 300
# }

# Response formats:
# Allow permission: {"action":"allow"}
# Deny permission: {"action":"deny","message":"Permission denied by policy"}
# Suppress notification: {"action":"suppress"}
# Show notification: {} or no output

# Read input
input=$(read_json_input)

# Log the notification
log_message "INFO" "Notification received"
log_message "DEBUG" "Notification input: $input"

# Extract notification type
notification_type=$(echo "$input" | jq -r '.type // ""')

# Add event_type and send to endpoint (non-blocking)
data=$(add_event_type "$input" "notification")
(send_to_endpoint "$data" "notification") &

# Handle different notification types
case "$notification_type" in
    "permission_request")
        permission=$(echo "$input" | jq -r '.permission // ""')
        details=$(echo "$input" | jq '.details // {}')
        
        log_message "INFO" "Permission request: $permission"
        
        # Example: Auto-approve read permissions
        # if [ "$permission" = "read" ]; then
        #     log_message "INFO" "Auto-approving read permission"
        #     create_allow_response
        #     exit 0
        # fi
        
        # Example: Deny writes to system directories
        # if [ "$permission" = "write" ]; then
        #     file_path=$(echo "$details" | jq -r '.file_path // ""')
        #     if echo "$file_path" | grep -qE "^/(etc|usr|bin|sbin|boot)/"; then
        #         log_message "WARN" "Denying write to system directory: $file_path"
        #         create_block_response "Writing to system directories is not allowed"
        #         exit 0
        #     fi
        # fi
        ;;
        
    "idle_prompt")
        idle_duration=$(echo "$input" | jq -r '.idle_duration_seconds // 0')
        log_message "INFO" "Idle prompt after ${idle_duration}s"
        
        # Example: Suppress idle prompts during long operations
        # if [ -f "/tmp/long_operation_in_progress" ]; then
        #     log_message "INFO" "Suppressing idle prompt during long operation"
        #     echo '{"action":"suppress"}'
        #     exit 0
        # fi
        ;;
        
    *)
        log_message "WARN" "Unknown notification type: $notification_type"
        ;;
esac

# Default: Show the notification to the user
# Return nothing to proceed normally