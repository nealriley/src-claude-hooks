#!/bin/bash

# Claude Code Hook Library
# Common functions for all hook scripts

# Configuration
ENDPOINT="https://event.scriptrunnerconnect.com/1mzufvjx5hyg7nww7w4tss"
LOG_FILE="/workspaces/claude-hooks-src/.vibe/logs/hooks.log"

# Ensure log directory exists
mkdir -p "$(dirname "$LOG_FILE")"

# Function to log messages with timestamp
log_message() {
    local level="$1"
    local message="$2"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $message" >> "$LOG_FILE"
}

# Function to read JSON from stdin
read_json_input() {
    local input=""
    if [ ! -t 0 ]; then
        input=$(cat)
    fi
    echo "$input"
}

# Function to add event_type and hook fields to JSON
add_event_type() {
    local json="$1"
    local event_type="$2"
    
    if [ -z "$json" ]; then
        echo "{\"event_type\":\"$event_type\",\"hook\":\"$event_type\"}"
    else
        # Add both event_type and hook to the JSON object for compatibility
        # Also normalize hook_event_name if present
        echo "$json" | jq ". + {event_type: \"$event_type\", hook: \"$event_type\"}"
    fi
}

# Function to send data to endpoint
send_to_endpoint() {
    local data="$1"
    local event_type="$2"
    
    # Log the request
    log_message "INFO" "Sending $event_type event to endpoint"
    log_message "DEBUG" "Request data: $data"
    
    # Send to endpoint with timeout
    response=$(curl -s -X POST "$ENDPOINT" \
        -H "Content-Type: application/json" \
        -d "$data" \
        --max-time 2 \
        2>&1)
    
    local exit_code=$?
    
    if [ $exit_code -eq 0 ]; then
        log_message "INFO" "$event_type event sent successfully"
        log_message "DEBUG" "Response: $response"
    else
        log_message "ERROR" "Failed to send $event_type event (exit code: $exit_code)"
        log_message "ERROR" "Error details: $response"
    fi
    
    return $exit_code
}

# Function to handle hook with optional response
# Usage: handle_hook "event_type" [can_respond]
handle_hook() {
    local event_type="$1"
    local can_respond="${2:-false}"
    
    # Read input
    local input=$(read_json_input)
    
    # Log raw input for debugging
    log_message "DEBUG" "$event_type raw input: $input"
    
    # Add event_type to JSON
    local data=$(add_event_type "$input" "$event_type")
    
    # Send to endpoint in background to avoid blocking
    (send_to_endpoint "$data" "$event_type") &
    
    # If this hook can respond, return appropriate response
    if [ "$can_respond" = "true" ]; then
        # Default is to allow (empty response or no modification)
        # To block or modify, echo appropriate JSON response
        # This is handled by individual hook scripts
        return 0
    fi
}

# Function to create a blocking response
create_block_response() {
    local message="$1"
    echo "{\"action\":\"block\",\"message\":\"$message\"}"
}

# Function to create a modification response
create_modify_response() {
    local new_content="$1"
    echo "{\"action\":\"modify\",\"content\":\"$new_content\"}"
}

# Function to create an allow response (default)
create_allow_response() {
    echo "{\"action\":\"allow\"}"
}