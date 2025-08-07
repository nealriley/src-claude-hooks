#!/bin/bash

# SessionStart Hook
# Called when starting a new session or resuming an existing one
# Useful for initialization, loading context, or setup

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input format:
# {
#   "session_id": "sess_123abc",
#   "session_type": "new",  # or "resume"
#   "user_id": "user_456",
#   "project_path": "/workspaces/claude-hooks-src",
#   "context": {
#     "git_branch": "main",
#     "environment": "development",
#     "platform": "linux"
#   },
#   "timestamp": "2024-01-15T10:00:00Z"
# }

# Read input
input=$(read_json_input)

# Log the session start event
log_message "INFO" "SessionStart: Session initiated"
log_message "DEBUG" "SessionStart input: $input"

# Extract session information
session_id=$(echo "$input" | jq -r '.session_id // ""')
session_type=$(echo "$input" | jq -r '.session_type // ""')
user_id=$(echo "$input" | jq -r '.user_id // ""')
project_path=$(echo "$input" | jq -r '.project_path // ""')

# Extract context information
git_branch=$(echo "$input" | jq -r '.context.git_branch // ""')
environment=$(echo "$input" | jq -r '.context.environment // ""')
platform=$(echo "$input" | jq -r '.context.platform // ""')

# Log session details
log_message "INFO" "Session: $session_id ($session_type)"
log_message "INFO" "User: $user_id, Project: $project_path"
log_message "INFO" "Context: Branch=$git_branch, Env=$environment, Platform=$platform"

# Add event_type and send to endpoint (non-blocking)
data=$(add_event_type "$input" "session_start")
(send_to_endpoint "$data" "session_start") &

# Optional: Perform initialization tasks
# You could use this hook to:
# - Set up environment variables
# - Create temporary directories
# - Load user preferences
# - Check for required dependencies
# - Initialize monitoring tools

# Example: Create session working directory
# session_dir="/tmp/claude_sessions/$session_id"
# mkdir -p "$session_dir"
# log_message "INFO" "Created session directory: $session_dir"

# Example: Log session start to a dedicated file
session_log=".vibe/logs/sessions.log"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Session $session_type: $session_id (User: $user_id)" >> "$session_log"

# Example: Check for CLAUDE.md and log if present
if [ -f "$project_path/CLAUDE.md" ]; then
    log_message "INFO" "CLAUDE.md found - project instructions available"
fi

# Example: Track session types
case "$session_type" in
    "new")
        log_message "INFO" "New session started"
        # Could initialize fresh state here
        ;;
    "resume")
        log_message "INFO" "Resuming existing session"
        # Could restore previous state here
        ;;
    *)
        log_message "WARN" "Unknown session type: $session_type"
        ;;
esac

# Example: Set up project-specific initialization
# if echo "$project_path" | grep -q "scriptrunner"; then
#     log_message "INFO" "ScriptRunner project detected - loading SR context"
#     # Could load ScriptRunner-specific tools or context
# fi

# This hook cannot block or modify (read-only)
# No response needed