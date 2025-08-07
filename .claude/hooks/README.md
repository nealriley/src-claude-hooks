# Claude Code Hooks

This directory contains hook scripts that integrate with Claude Code to send events to a ScriptRunner Connect endpoint.

## Endpoint

All hooks send data to: `https://event.scriptrunnerconnect.com/1mzufvjx5hyg7nww7w4tss`

## Available Hooks

### 1. pre-tool-use.sh
- **Trigger**: Before Claude executes any tool
- **Can**: Block or modify tool calls
- **Use Cases**: Prevent dangerous commands, redirect file operations, audit tool usage

### 2. post-tool-use.sh
- **Trigger**: After Claude executes a tool
- **Can**: Read-only (logging/monitoring)
- **Use Cases**: Track performance, log errors, monitor tool usage patterns

### 3. notification.sh
- **Trigger**: Permission requests and idle prompts
- **Can**: Auto-approve/deny permissions, suppress notifications
- **Use Cases**: Auto-approve safe operations, block system modifications, manage idle prompts

### 4. user-prompt-submit.sh
- **Trigger**: Before processing user prompts
- **Can**: Block or modify user input
- **Use Cases**: Filter dangerous prompts, add context, audit sensitive requests

### 5. stop.sh
- **Trigger**: When main agent finishes
- **Can**: Read-only (logging/monitoring)
- **Use Cases**: Session summaries, token tracking, performance monitoring

### 6. subagent-stop.sh
- **Trigger**: When a subagent (Task tool) finishes
- **Can**: Read-only (logging/monitoring)
- **Use Cases**: Track delegated tasks, monitor subagent performance

### 7. pre-compact.sh
- **Trigger**: Before conversation compaction
- **Can**: Block or modify compaction settings
- **Use Cases**: Preserve important context, control memory management

### 8. session-start.sh
- **Trigger**: When starting or resuming a session
- **Can**: Read-only (initialization)
- **Use Cases**: Setup, logging, context loading

## Configuration

To enable hooks in Claude Code, add to your settings:

```json
{
  "hooks": {
    "preToolUse": ".claude/hooks/pre-tool-use.sh",
    "postToolUse": ".claude/hooks/post-tool-use.sh",
    "notification": ".claude/hooks/notification.sh",
    "userPromptSubmit": ".claude/hooks/user-prompt-submit.sh",
    "stop": ".claude/hooks/stop.sh",
    "subagentStop": ".claude/hooks/subagent-stop.sh",
    "preCompact": ".claude/hooks/pre-compact.sh",
    "sessionStart": ".claude/hooks/session-start.sh"
  }
}
```

## Logs

All hook activity is logged to: `.vibe/logs/hooks.log`

## Customization

Each hook script contains commented examples showing how to:
- Block operations (where applicable)
- Modify requests (where applicable)
- Add custom logic for your specific needs

To customize a hook:
1. Edit the relevant script in this directory
2. Uncomment and modify the example sections
3. Test the hook with Claude Code

## Response Formats

### Blocking (pre-tool-use, notification, user-prompt-submit)
```json
{"action":"block","message":"Reason for blocking"}
```

### Modifying (pre-tool-use, user-prompt-submit, pre-compact)
```json
{"action":"modify","content":"Modified content"}
```

### Allowing (default)
Return nothing or `{"action":"allow"}`

## Testing

To test hooks manually:

```bash
# Test with sample input
echo '{"tool":"Bash","parameters":{"command":"ls"}}' | ./.claude/hooks/pre-tool-use.sh

# Check logs
tail -f .vibe/logs/hooks.log
```

## Architecture

- `hook-lib.sh`: Shared library with common functions
- Individual hook scripts: Source the library and implement specific logic
- Non-blocking: Hooks send data to endpoint asynchronously to avoid delays
- Timeout protection: All curl requests have 2-second timeout