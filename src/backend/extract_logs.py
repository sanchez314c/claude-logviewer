#!/usr/bin/env python3
"""
Claude Conversation Log Extractor
Extracts conversations from Claude's JSONL files
Handles both incremental updates and full rebuilds
"""

import json
import os
import sys
import logging
import time
from pathlib import Path
from datetime import datetime
import gzip
import re

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('extraction.log'),
        logging.StreamHandler(sys.stdout)
    ]
)
logger = logging.getLogger(__name__)


# ─── security: secret scrubbing ──────────────────────────────────────────────
# Chat logs routinely contain pasted provider API keys. Redact well-known key
# formats and KEY=value assignments before anything is written under data/.

SECRET_RE_LIST = [
    re.compile(r"\bsk-[A-Za-z0-9_\-]{8,}"),                 # sk- style keys (OpenAI/Moonshot/...)
    re.compile(r"\bpplx-[A-Za-z0-9]{16,}"),                  # Perplexity
    re.compile(r"\bAIza[0-9A-Za-z_\-]{30,}"),                # Google
    re.compile(r"\bxox[baprs]-[0-9A-Za-z\-]{10,}"),          # Slack
    re.compile(r"\bgh[pousr]_[A-Za-z0-9]{30,}"),              # GitHub tokens
    re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}"),            # GitHub fine-grained
    re.compile(r"\bAKIA[0-9A-Z]{16}\b"),                      # AWS access key ids
    re.compile(r"(?i)\b[\w.\-]*(?:api[_\-]?key|token|secret)[\w.\-]*\s*[:=]\s*\"?'?[A-Za-z0-9_\-+/=]{8,}"),  # KEY=value / apiKey: value
]
SECRET_REDACTED = "[REDACTED]"


SENSITIVE_KEY_RE = re.compile(r"(?i)(?:api[_\-]?key|token|secret|password|credential)")


def scrub_secrets(obj):
    """Recursively redact secret-looking strings inside a parsed JSON object.

    Covers both secrets embedded inline in chat text (KEY=value, sk-... tokens)
    and structured values stored under sensitive-looking dict keys.
    """
    if isinstance(obj, str):
        out = obj
        for rx in SECRET_RE_LIST:
            out = rx.sub(SECRET_REDACTED, out)
        return out
    if isinstance(obj, list):
        return [scrub_secrets(x) for x in obj]
    if isinstance(obj, dict):
        result = {}
        for k, v in obj.items():
            if SENSITIVE_KEY_RE.search(str(k)) and isinstance(v, str) and v:
                result[k] = SECRET_REDACTED
            else:
                result[k] = scrub_secrets(v)
        return result
    return obj


# State file to track processed files
STATE_FILE = Path("data/extraction_state.json")

def load_state():
    """Load the extraction state"""
    if STATE_FILE.exists():
        try:
            with open(STATE_FILE, 'r') as f:
                return json.load(f)
        except Exception as e:
            logger.error(f"Error loading state: {e}")
            return {}
    return {}

def save_state(state):
    """Save the extraction state"""
    try:
        os.makedirs(STATE_FILE.parent, exist_ok=True)
        with open(STATE_FILE, 'w') as f:
            json.dump(state, f, indent=2)
    except Exception as e:
        logger.error(f"Error saving state: {e}")

def get_file_mtime(file_path):
    """Get the modification time of a file"""
    try:
        return file_path.stat().st_mtime
    except Exception:
        return 0

def process_jsonl_file(file_path):
    """Process a single JSONL file and extract conversations"""
    conversations = []

    try:
        # Handle gzipped files
        if file_path.suffix == '.gz':
            opener = gzip.open
            mode = 'rt'
        else:
            opener = open
            mode = 'r'

        with opener(file_path, mode, encoding='utf-8') as f:
            for line_num, line in enumerate(f, 1):
                try:
                    # Skip empty lines
                    line = line.strip()
                    if not line:
                        continue

                    # Parse JSON
                    data = json.loads(line)

                    # Skip summary lines
                    if data.get("type") == "summary":
                        continue

                    # Extract session info
                    session_id = data.get("sessionId")

                    # Extract message
                    message_data = data.get("message", {})
                    if not message_data:
                        continue

                    # Create message object
                    msg = {
                        "id": message_data.get("id", f"msg_{line_num}"),
                        "timestamp": data.get("timestamp", message_data.get("timestamp", "")),
                        "role": message_data.get("role", "unknown"),
                        "content": "",
                        "tool_calls": []
                    }

                    # Process content
                    content = message_data.get("content", [])
                    if not isinstance(content, list):
                        content = [content] if content else []

                    text_content = ""
                    tool_calls = []

                    for item in content:
                        if isinstance(item, str):
                            text_content += item
                        elif isinstance(item, dict):
                            item_type = item.get("type", "")

                            if item_type == "text":
                                text = item.get("text", "")
                                text_content += text
                            elif item_type == "thinking":
                                # Skip thinking blocks for now
                                continue
                            elif item_type == "tool_use":
                                tool_calls.append({
                                    "id": item.get("id", ""),
                                    "name": item.get("name", "Unknown Tool"),
                                    "input": item.get("input", {})
                                })
                            elif item_type == "tool_result":
                                # Skip tool results
                                continue

                    msg["content"] = text_content
                    msg["tool_calls"] = tool_calls

                    # Add message if it has content or tool calls
                    if text_content.strip() or tool_calls:
                        conversations.append(msg)

                except json.JSONDecodeError as e:
                    logger.debug(f"JSON decode error in {file_path}:{line_num}: {e}")
                    continue
                except Exception as e:
                    logger.debug(f"Error processing line {line_num} in {file_path}: {e}")
                    continue

    except Exception as e:
        logger.error(f"Error processing file {file_path}: {e}")

    return conversations

def extract_conversations():
    """Extract conversations from JSONL files (incremental by default)"""
    base_dir = Path.home() / ".claude"
    projects_dir = base_dir / "projects"
    output_dir = Path("data")

    if not projects_dir.exists():
        logger.error(f"Projects directory not found: {projects_dir}")
        return

    # Create output directory
    output_dir.mkdir(exist_ok=True)

    # Load existing state
    state = load_state()
    processed_files = state.get("processed_files", {})
    new_or_updated_files = 0
    total_conversations = 0

    # Find all JSONL files
    jsonl_files = list(projects_dir.rglob("*.jsonl"))
    gz_files = list(projects_dir.rglob("*.jsonl.gz"))
    all_files = jsonl_files + gz_files

    logger.info(f"Found {len(all_files)} JSONL files")

    # Check each file for updates
    for file_path in all_files:
        relative_path = str(file_path.relative_to(projects_dir))
        current_mtime = get_file_mtime(file_path)
        last_processed = processed_files.get(relative_path, 0)

        # Skip if file hasn't been modified since last processing
        if current_mtime <= last_processed:
            continue

        logger.info(f"Processing updated file: {relative_path}")
        new_or_updated_files += 1

        try:
            # Skip files that are too large (>100MB)
            if file_path.stat().st_size > 100 * 1024 * 1024:
                logger.warning(f"Skipping large file: {file_path}")
                continue

            conversations = process_jsonl_file(file_path)

            if conversations:
                # Organize by date from first message
                first_msg = conversations[0]
                if first_msg.get("timestamp"):
                    try:
                        date_obj = datetime.fromisoformat(first_msg["timestamp"].replace("Z", "+00:00"))
                        date_str = date_obj.strftime("%Y-%m-%d")
                    except Exception:
                        date_str = datetime.now().strftime("%Y-%m-%d")
                else:
                    date_str = datetime.now().strftime("%Y-%m-%d")

                date_dir = output_dir / date_str
                date_dir.mkdir(exist_ok=True)

                # Create output file
                output_file = date_dir / f"{file_path.stem}.json"

                # Write conversations
                # security: redact API keys before anything lands in data/
                conversations = scrub_secrets(conversations)
                with open(output_file, 'w', encoding='utf-8') as f:
                    json.dump(conversations, f, indent=2, ensure_ascii=False)

                logger.info(f"Extracted {len(conversations)} messages from {file_path.name}")
                total_conversations += len(conversations)

            # Update processed files state
            processed_files[relative_path] = current_mtime

        except Exception as e:
            logger.error(f"Error processing {file_path}: {e}")
            continue

    # Save updated state
    save_state({"processed_files": processed_files, "last_run": time.time()})

    # Create index
    create_index(output_dir)
    logger.info(f"Extraction complete.")
    logger.info(f"Processed {new_or_updated_files} new/updated files")
    logger.info(f"Total conversations: {total_conversations}")

def create_index(output_dir):
    """Create an index file for the extracted conversations"""
    index = {"conversations": [], "updated": datetime.now().isoformat()}

    for date_dir in output_dir.iterdir():
        if date_dir.is_dir() and date_dir.name.startswith("20"):
            for json_file in date_dir.glob("*.json"):
                try:
                    # Read first message to get preview
                    preview = ""
                    msg_count = 0
                    with open(json_file, 'r', encoding='utf-8') as f:
                        data = json.load(f)
                        msg_count = len(data)
                        if data:
                            first_msg = data[0]
                            content = first_msg.get("content", "")
                            preview = content[:100] + "..." if len(content) > 100 else content

                    stat = json_file.stat()
                    index["conversations"].append({
                        "file": str(json_file.relative_to(output_dir)),
                        "date": date_dir.name,
                        "size": stat.st_size,
                        "message_count": msg_count,
                        "preview": preview,
                        "modified": datetime.fromtimestamp(stat.st_mtime).isoformat()
                    })
                except Exception as e:
                    logger.error(f"Error indexing {json_file}: {e}")

    # Sort by date descending
    index["conversations"].sort(key=lambda x: x["date"], reverse=True)

    # Write index
    with open(output_dir / "index.json", 'w', encoding='utf-8') as f:
        json.dump(index, f, indent=2, ensure_ascii=False)

    logger.info(f"Created index with {len(index['conversations'])} conversations")

def extract_conversations_full():
    """Extract all conversations (full rebuild)"""
    logger.info("Performing full extraction...")

    # Clear existing state
    if STATE_FILE.exists():
        STATE_FILE.unlink()

    # Clear state and perform full extraction
    logger.info("Clearing state and performing full extraction...")
    extract_conversations()

if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="Extract Claude conversation logs")
    parser.add_argument("--full", action="store_true", help="Perform full extraction (rebuilds all data)")
    args = parser.parse_args()

    if args.full:
        extract_conversations_full()
    else:
        extract_conversations()