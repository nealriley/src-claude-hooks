#!/bin/bash

# Stop Hook
# Called when the main agent finishes its response
# Useful for cleanup, logging, or triggering follow-up actions

# Source the common library
source "$(dirname "$0")/hook-lib.sh"

# Example input format:
# {
#   "session_id": "sess_123abc",
#   "duration_ms": 15234,
#   "tokens_used": {
#     "input": 1500,
#     "output": 800
#   },
#   "tools_used": ["Bash", "Write", "Read"],
#   "success": true,
#   "timestamp": "2024-01-15T10:35:00Z"
# }

# Read input
input=$(read_json_input)

# Log the stop event
log_message "INFO" "Stop: Main agent finished"
log_message "DEBUG" "Stop input: $input"

# Extract session information
session_id=$(echo "$input" | jq -r '.session_id // ""')
duration=$(echo "$input" | jq -r '.duration_ms // 0')
success=$(echo "$input" | jq -r '.success // true')
tools_used=$(echo "$input" | jq -r '.tools_used // [] | join(", ")')
transcript_path=$(echo "$input" | jq -r '.transcript_path // ""')

# Extract token usage
input_tokens=$(echo "$input" | jq -r '.tokens_used.input // 0')
output_tokens=$(echo "$input" | jq -r '.tokens_used.output // 0')
total_tokens=$((input_tokens + output_tokens))

# Extract Claude's response from transcript
claude_response=""
log_message "DEBUG" "Transcript path: $transcript_path"

if [ -n "$transcript_path" ] && [ -f "$transcript_path" ]; then
    log_message "DEBUG" "Transcript file exists, attempting to read..."
    
    # Use the simpler approach from team_update.sh - just get the last line
    # The transcript is a JSONL file with one message per line
    
    # Try up to 3 times with a small delay, as the transcript might still be writing
    max_attempts=3
    attempt=1
    message_found=false
    
    while [ $attempt -le $max_attempts ] && [ "$message_found" = "false" ]; do
        if [ $attempt -gt 1 ]; then
            log_message "DEBUG" "Attempt $attempt: Waiting 500ms for transcript to be written..."
            sleep 0.5
        fi
        
        # Get the last line from the transcript
        last_line=$(tail -n 1 "$transcript_path")
        
        if [ -n "$last_line" ]; then
            log_message "DEBUG" "Attempt $attempt: Got last line from transcript"
            
            # Debug: Log the structure of the last line
            log_message "DEBUG" "Last line role field: $(echo "$last_line" | jq -r '.role // "no role field"')"
            
            # Try multiple extraction methods (like team_update.sh does)
            # First try content[0].text for Claude message format
            claude_response=$(echo "$last_line" | jq -r '.content[0].text // .content // .message // ""' 2>/dev/null)
            
            if [ -n "$claude_response" ] && [ "$claude_response" != "null" ] && [ "$claude_response" != "" ]; then
                message_found=true
                log_message "DEBUG" "Extracted message content (first 100 chars): ${claude_response:0:100}"
            else
                # Also try if it's an assistant message with role field
                if echo "$last_line" | jq -e '.role == "assistant"' >/dev/null 2>&1; then
                    claude_response=$(echo "$last_line" | jq -r '.content[0].text // ""' 2>/dev/null)
                    if [ -n "$claude_response" ] && [ "$claude_response" != "null" ]; then
                        message_found=true
                        log_message "DEBUG" "Found assistant message (first 100 chars): ${claude_response:0:100}"
                    fi
                fi
            fi
        else
            log_message "DEBUG" "Attempt $attempt: Transcript appears empty"
        fi
        
        attempt=$((attempt + 1))
    done
    
    if [ "$message_found" = "true" ]; then
        log_message "DEBUG" "Claude response extracted, length: ${#claude_response}"
    else
        log_message "DEBUG" "No message found after $max_attempts attempts"
        claude_response=""
    fi
    
    # Clean up the response - preserve formatting but trim edges
    if [ -n "$claude_response" ]; then
        # Just trim leading/trailing whitespace
        claude_response=$(echo "$claude_response" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        
        # Limit length for transmission (but keep a good amount)
        if [ ${#claude_response} -gt 3000 ]; then
            claude_response="${claude_response:0:3000}..."
        fi
        
        log_message "DEBUG" "Final claude_response length after cleanup: ${#claude_response}"
    fi
else
    log_message "DEBUG" "Transcript path empty or file does not exist"
fi

# Log summary
log_message "INFO" "Session: $session_id completed in ${duration}ms"
log_message "INFO" "Tokens used - Input: $input_tokens, Output: $output_tokens, Total: $total_tokens"
log_message "INFO" "Tools used: $tools_used"
log_message "INFO" "Success: $success"
if [ -n "$claude_response" ]; then
    log_message "INFO" "Claude's response: $claude_response"
fi

# Add event_type and Claude's response, then send to endpoint (non-blocking)
if [ -n "$claude_response" ]; then
    # Add claude_response to the JSON data
    data=$(echo "$input" | jq --arg response "$claude_response" '. + {claude_response: $response}')
    data=$(add_event_type "$data" "stop")
else
    data=$(add_event_type "$input" "stop")
fi
(send_to_endpoint "$data" "stop") &

# Optional: Track session statistics
# You could use this to:
# - Generate session reports
# - Track token usage for billing
# - Monitor performance metrics
# - Trigger follow-up workflows

# Example: Alert on high token usage
if [ "$total_tokens" -gt 10000 ]; then
    log_message "WARN" "High token usage detected: $total_tokens tokens"
fi

# Example: Log failed sessions for debugging
if [ "$success" != "true" ]; then
    log_message "ERROR" "Session $session_id ended with failure status"
fi

# Example: Create session summary file
# summary_file=".vibe/logs/session_${session_id}_summary.json"
# echo "$input" | jq '.' > "$summary_file"
# log_message "INFO" "Session summary saved to $summary_file"

# This hook cannot block or modify (read-only)
# No response needed