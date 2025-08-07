#!/bin/bash

# SubagentStop Hook
# Called when a subagent (Task tool agent) finishes
# Useful for tracking delegated task completion

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input format:
# {
#   "subagent_id": "agent_456def",
#   "subagent_type": "code-reviewer",
#   "parent_session_id": "sess_123abc",
#   "task_description": "Review the authentication implementation",
#   "duration_ms": 8500,
#   "tokens_used": {
#     "input": 2000,
#     "output": 1200
#   },
#   "success": true,
#   "result_summary": "Code review completed with 3 suggestions",
#   "timestamp": "2024-01-15T10:40:00Z"
# }

# Read input
input=$(read_json_input)

# Log the subagent stop event
log_message "INFO" "SubagentStop: Subagent finished"
log_message "DEBUG" "SubagentStop input: $input"

# Extract subagent information
subagent_id=$(echo "$input" | jq -r '.subagent_id // ""')
subagent_type=$(echo "$input" | jq -r '.subagent_type // ""')
parent_session=$(echo "$input" | jq -r '.parent_session_id // ""')
task=$(echo "$input" | jq -r '.task_description // ""')
duration=$(echo "$input" | jq -r '.duration_ms // 0')
success=$(echo "$input" | jq -r '.success // true')
result_summary=$(echo "$input" | jq -r '.result_summary // ""')

# Extract token usage
input_tokens=$(echo "$input" | jq -r '.tokens_used.input // 0')
output_tokens=$(echo "$input" | jq -r '.tokens_used.output // 0')
total_tokens=$((input_tokens + output_tokens))

# Log summary
log_message "INFO" "Subagent: $subagent_id ($subagent_type) completed"
log_message "INFO" "Task: $task"
log_message "INFO" "Duration: ${duration}ms, Tokens: $total_tokens"
log_message "INFO" "Success: $success"
if [ -n "$result_summary" ]; then
    log_message "INFO" "Result: $result_summary"
fi

# Add event_type and send to endpoint (non-blocking)
data=$(add_event_type "$input" "subagent_stop")
(send_to_endpoint "$data" "subagent_stop") &

# Optional: Track subagent performance by type
case "$subagent_type" in
    "code-reviewer")
        log_message "INFO" "Code review subagent completed in ${duration}ms"
        ;;
    "scriptrunner-dev")
        log_message "INFO" "ScriptRunner development subagent completed"
        ;;
    "tmux-team-lead")
        log_message "INFO" "Team management subagent completed"
        ;;
    "general-purpose")
        log_message "INFO" "General purpose subagent completed task: $task"
        ;;
    *)
        log_message "INFO" "Subagent type $subagent_type completed"
        ;;
esac

# Example: Alert on failed subagent tasks
if [ "$success" != "true" ]; then
    log_message "ERROR" "Subagent $subagent_id failed on task: $task"
fi

# Example: Track delegation patterns
# You could use this data to:
# - Analyze which tasks are commonly delegated
# - Monitor subagent performance
# - Optimize task delegation strategies
# - Track token usage by subagent type

# This hook cannot block or modify (read-only)
# No response needed