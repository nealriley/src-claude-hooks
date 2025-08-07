#!/bin/bash

# PostToolUse Hook
# Called after Claude executes a tool
# Receives tool execution results

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input format:
# {
#   "tool": "Bash",
#   "parameters": {
#     "command": "ls -la",
#     "description": "List all files"
#   },
#   "result": {
#     "output": "total 24\ndrwxr-xr-x  6 user user 4096...",
#     "exit_code": 0
#   },
#   "duration_ms": 125
# }

# Read input
input=$(read_json_input)

# Log the tool execution result
log_message "INFO" "PostToolUse: Tool execution completed"
log_message "DEBUG" "PostToolUse input: $input"

# Extract tool information
tool_name=$(echo "$input" | jq -r '.tool // ""')
duration=$(echo "$input" | jq -r '.duration_ms // 0')
exit_code=$(echo "$input" | jq -r '.result.exit_code // "N/A"')

# Log summary
log_message "INFO" "Tool: $tool_name, Duration: ${duration}ms, Exit Code: $exit_code"

# Add event_type and send to endpoint (non-blocking)
data=$(add_event_type "$input" "post_tool_use")
(send_to_endpoint "$data" "post_tool_use") &

# Optional: Track tool usage statistics
# You could aggregate this data for analysis
# Example: Track slow operations
if [ "$duration" -gt 5000 ]; then
    log_message "WARN" "Slow operation detected: $tool_name took ${duration}ms"
fi

# Optional: Alert on tool failures
# if [ "$exit_code" != "0" ] && [ "$exit_code" != "N/A" ]; then
#     log_message "ERROR" "Tool failed: $tool_name with exit code $exit_code"
# fi

# This hook cannot block or modify (read-only)
# No response needed