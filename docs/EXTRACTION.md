# Claude Code Chat Storage & Extraction Guide

## Overview

Claude Code uses a **JSONL (JSON Lines) format** to store conversations, with each project containing its own conversation history in structured log files. Each line in a JSONL file is a self-contained JSON object representing a message or system event.

## Storage Architecture

### Directory Structure

```
~/.claude/projects/
├── -Users-[username]-Desktop/
│   ├── [uuid1].jsonl
│   ├── [uuid2].jsonl
│   └── [uuid3].jsonl
├── -Users-[username]-Documents/
│   ├── [uuid4].jsonl
│   └── [uuid5].jsonl
└── -Users-[username]-Projects/
    ├── [uuid6].jsonl
    └── [uuid7].jsonl
```

## JSONL File Format

Each line in a project's .jsonl file contains a JSON object with the following structure:

```json
{
  "type": "message",
  "sessionId": "ses_654f11738ffe9PBfz67e92zuqb",
  "timestamp": "2025-01-10T15:30:45.123Z",
  "message": {
    "id": "msg_9ab0ee8c8001qMxLy6yKbXJ35s",
    "role": "user",
    "content": [
      "What is the weather like today?",
      {
        "type": "text",
        "text": "What is the weather like today?"
      }
    ]
  }
}
```

### Message Types

1. **Regular Messages** (`type: "message"`)
   - Contains user or assistant messages
   - Has sessionId, timestamp, and message content

2. **Summary Messages** (`type: "summary"`)
   - System-generated summaries
   - Contains session metadata and statistics

3. **Tool Use Messages**
   - Assistant messages may include tool calls:
   ```json
   {
     "type": "tool_use",
     "id": "tool_123",
     "name": "weather_check",
     "input": {"location": "San Francisco"}
   }
   ```

4. **Thinking Blocks** (New in Claude Code)
   ```json
   {
     "type": "thinking",
     "content": "I need to check the weather..."
   }
   ```

## Content Structure

### Simple Text Content
```json
{
  "role": "user",
  "content": "Hello, how are you?"
}
```

### Complex Content Array
```json
{
  "role": "assistant",
  "content": [
    "I'm doing well, thank you!",
    {
      "type": "text",
      "text": "I'm doing well, thank you!"
    },
    {
      "type": "tool_use",
      "id": "tool_456",
      "name": "search",
      "input": {"query": "weather"}
    }
  ]
}
```

## Finding Your Chats

### 1. List All Projects

```bash
ls -la ~/.claude/projects/
```

### 2. Find Recent Conversations

```python
import json
from pathlib import Path
from datetime import datetime

projects_dir = Path.home() / ".claude" / "projects"

for project_dir in projects_dir.iterdir():
    if project_dir.is_dir():
        print(f"\nProject: {project_dir.name}")
        for jsonl_file in project_dir.glob("*.jsonl*"):
            print(f"  File: {jsonl_file.name}")

            # Read last few lines to find most recent message
            try:
                with open(jsonl_file, 'r') as f:
                    lines = f.readlines()
                    if lines:
                        for line in reversed(lines[-10:]):  # Check last 10 lines
                            try:
                                data = json.loads(line.strip())
                                if data.get("timestamp"):
                                    print(f"  Last activity: {data['timestamp']}")
                                    break
                            except:
                                continue
            except:
                print(f"  Could not read {jsonl_file.name}")
```

### 3. Search for Specific Content

```bash
# Search across all projects
grep -r "your search text" ~/.claude/projects/ --include="*.jsonl"

# Count matches per project
grep -rc "your search text" ~/.claude/projects/ --include="*.jsonl"
```

## Extracting Conversations

### Python Script for Extraction

```python
import json
import gzip
from pathlib import Path
from datetime import datetime

def extract_conversations(project_name, output_dir):
    """Extract conversations from a Claude Code project"""

    project_path = Path.home() / ".claude" / "projects" / project_name
    output_path = Path(output_dir) / project_name
    output_path.mkdir(parents=True, exist_ok=True)

    conversations = {}
    current_session = None

    # Process JSONL files
    for jsonl_file in project_path.glob("*.jsonl*"):
        # Handle gzipped files
        opener = gzip.open if jsonl_file.suffix == '.gz' else open

        with opener(jsonl_file, 'rt', encoding='utf-8') as f:
            for line_num, line in enumerate(f, 1):
                try:
                    data = json.loads(line.strip())

                    # Skip summary lines
                    if data.get("type") == "summary":
                        continue

                    # Extract session info
                    session_id = data.get("sessionId", f"session_{line_num}")

                    # Initialize session if needed
                    if session_id not in conversations:
                        conversations[session_id] = {
                            'messages': [],
                            'created': data.get('timestamp', ''),
                            'project': project_name
                        }

                    # Extract message
                    message_data = data.get("message", {})
                    if message_data:
                        msg = {
                            "id": message_data.get("id", f"msg_{line_num}"),
                            "timestamp": data.get("timestamp", message_data.get("timestamp", "")),
                            "role": message_data.get("role", "unknown"),
                            "content": "",
                            "tool_calls": []
                        }

                        # Process content
                        content = message_data.get("content", [])
                        if isinstance(content, str):
                            text_content = content
                        elif isinstance(content, list):
                            text_parts = []
                            tool_calls = []

                            for item in content:
                                if isinstance(item, str):
                                    text_parts.append(item)
                                elif isinstance(item, dict):
                                    item_type = item.get("type", "")
                                    if item_type == "text":
                                        text_parts.append(item.get("text", ""))
                                    elif item_type == "tool_use":
                                        tool_calls.append({
                                            "id": item.get("id", ""),
                                            "name": item.get("name", "Unknown Tool"),
                                            "input": item.get("input", {})
                                    })

                            msg["content"] = " ".join(text_parts)
                            msg["tool_calls"] = tool_calls

                        conversations[session_id]['messages'].append(msg)

                except json.JSONDecodeError as e:
                    print(f"Error parsing line {line_num} in {jsonl_file}: {e}")
                    continue

    # Write conversations to separate files
    for session_id, conv in conversations.items():
        if conv['messages']:
            # Create filename from first message or timestamp
            first_msg = conv['messages'][0]
            date_str = datetime.now().strftime("%Y-%m-%d")
            if first_msg.get('timestamp'):
                try:
                    date_obj = datetime.fromisoformat(first_msg['timestamp'].replace('Z', '+00:00'))
                    date_str = date_obj.strftime("%Y-%m-%d")
                except:
                    pass

            filename = f"{date_str}_{session_id[:8]}.json"
            output_file = output_path / filename

            with open(output_file, 'w', encoding='utf-8') as f:
                json.dump(conv['messages'], f, indent=2, ensure_ascii=False)

            print(f"✅ Saved: {output_file} ({len(conv['messages'])} messages)")

# Usage example
project_name="my-project"  # Use actual project directory name
output_dir=Path.home() / "Desktop" / "extracted_conversations"  # Uses user's Desktop folder
extract_conversations(project_name, output_dir)
```

### Command Line Quick Extraction

```bash
# Count total messages across all projects
find ~/.claude/projects -name "*.jsonl" -exec wc -l {} + | tail -1

# Extract today's conversations
python3 -c "
import json
from pathlib import Path
from datetime import datetime

today = datetime.now().strftime('%Y-%m-%d')
projects_dir = Path.home() / '.claude' / 'projects'

for project_dir in projects_dir.iterdir():
    if project_dir.is_dir():
        for jsonl_file in project_dir.glob('*.jsonl'):
            output_dir = Path.home() / 'Desktop' / 'claude_exports' / today
            output_dir.mkdir(parents=True, exist_ok=True)

            conversations = {}
            with open(jsonl_file, 'r') as f:
                for line in f:
                    try:
                        data = json.loads(line)
                        if data.get('type') != 'summary':
                            sid = data.get('sessionId', 'unknown')
                            if sid not in conversations:
                                conversations[sid] = []

                            msg = data.get('message', {})
                            if msg:
                                conversations[sid].append(msg)
                    except:
                        pass

            # Save conversations
            for sid, msgs in conversations.items():
                if msgs:
                    filename = f'{project_dir.name}_{sid[:8]}.json'
                    with open(output_dir / filename, 'w') as outf:
                        json.dump(msgs, outf, indent=2)

            print(f'Exported {len(conversations)} conversations from {project_dir.name}')
"
```

## Key Insights

### File Sizes and Performance

- JSONL files are append-only for performance
- Old files may be gzipped to save space
- Each project maintains its own conversation history
- Files can become large (100MB+) for active projects

### Timestamp Format

All timestamps are in **ISO 8601 format**:
- Format: `2025-01-10T15:30:45.123Z`
- UTC timezone (indicated by 'Z')
- Include milliseconds for precision

### Session IDs

- Session IDs link messages to specific conversations
- Format: `ses_[random string]`
- Generated per conversation/project

### Content Types

1. **Text Messages**: Regular user/assistant dialogue
2. **Tool Use**: Assistant calling external tools
3. **Tool Results**: Results from tool executions
4. **Thinking Blocks**: Assistant's reasoning process
5. **System Messages**: Session management events

## Common Tasks

### Find Largest Projects

```bash
du -sh ~/.claude/projects/* | sort -hr
```

### Count Messages per Project

```bash
for project in ~/.claude/projects/*; do
    if [ -d "$project" ]; then
        count=$(find "$project" -name "*.jsonl" -exec wc -l {} + 2>/dev/null | tail -1 || echo 0)
        echo "$(basename "$project"): $count messages"
    fi
done
```

### Extract Messages from Date Range

```python
from datetime import datetime
import json

start_date = datetime(2025, 1, 1)
end_date = datetime(2025, 1, 31)

def extract_date_range(project_path, output_file):
    extracted = []

    for jsonl_file in project_path.glob("*.jsonl*"):
        with open(jsonl_file, 'r') as f:
            for line in f:
                data = json.loads(line)
                timestamp = data.get('timestamp')
                if timestamp:
                    try:
                        msg_date = datetime.fromisoformat(timestamp.replace('Z', '+00:00'))
                        if start_date <= msg_date <= end_date:
                            extracted.append(data)
                    except:
                        pass

    with open(output_file, 'w') as f:
        json.dump(extracted, f, indent=2)
```

## Troubleshooting

### Corrupted JSONL Files

```python
import json
from pathlib import Path

def repair_jsonl(file_path):
    """Attempt to repair a corrupted JSONL file"""
    repaired_lines = []
    errors = 0

    with open(file_path, 'r') as f:
        for line_num, line in enumerate(f, 1):
            try:
                json.loads(line.strip())
                repaired_lines.append(line)
            except json.JSONDecodeError:
                errors += 1
                print(f"Skipping invalid line {line_num}")

    if errors > 0:
        # Create backup
        backup_path = file_path.with_suffix('.jsonl.backup')
        file_path.rename(backup_path)

        # Write repaired file
        with open(file_path, 'w') as f:
            f.writelines(repaired_lines)

        print(f"Repaired {file_path} (removed {errors} invalid lines)")
```

### Handling Large Files

For very large JSONL files (>100MB), process in chunks:

```python
def process_large_file(file_path, batch_size=1000):
    """Process large JSONL files in batches"""

    with open(file_path, 'r') as f:
        batch = []
        for line_num, line in enumerate(f, 1):
            try:
                data = json.loads(line.strip())
                batch.append(data)

                if len(batch) >= batch_size:
                    yield batch
                    batch = []
            except:
                continue

        if batch:  # Yield remaining items
            yield batch
```

## Notes

- Claude Code's JSONL format is human-readable and can be processed with standard text tools
- Each project maintains isolation from others
- The append-only nature ensures data integrity
- Compression is used automatically for older/large files
- Tool calls and results are embedded within message content arrays

---

**Created:** 2025-01-10
**Updated:** 2025-01-10
**For:** Claude Code chat extraction and analysis