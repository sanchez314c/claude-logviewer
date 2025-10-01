# API Reference

Claude Code Log Viewer exposes a small HTTP API on `localhost:8001`. It's a local-only tool, so there's no authentication and no external access. All endpoints are served by the Python stdlib `http.server`-based daemon in `src/backend/server-daemon.py`.

---

## Base URL

```
http://localhost:8001
```

All requests must target this origin. CORS is locked to `localhost:8001` — cross-origin requests from other ports or domains will be rejected by the browser.

---

## Data Endpoints (GET)

### GET /data/index.json

Returns the conversation index. This is the main listing the UI loads on startup.

**Response**

```json
[
  {
    "file": "2024-03-10/abc123def456.json",
    "date": "2024-03-10",
    "message_count": 42,
    "preview": "First few words of the conversation..."
  }
]
```

| Field | Type | Description |
|---|---|---|
| `file` | string | Relative path to the session JSON file under `data/` |
| `date` | string | Date of the session in `YYYY-MM-DD` format |
| `message_count` | number | Total number of messages in the session |
| `preview` | string | Short text excerpt from the start of the conversation |

Returns an empty array `[]` if no data has been extracted yet.

---

### GET /data/YYYY-MM-DD/session-id.json

Returns a single conversation session. The path comes directly from the `file` field in the index.

**Example**

```
GET /data/2024-03-10/abc123def456.json
```

**Response**

```json
{
  "messages": [
    {
      "role": "user",
      "content": "How do I read a file in Python?",
      "timestamp": "2024-03-10T14:23:01Z",
      "tool_calls": []
    },
    {
      "role": "assistant",
      "content": "You can use the built-in open() function...",
      "timestamp": "2024-03-10T14:23:04Z",
      "tool_calls": [
        {
          "name": "Read",
          "input": { "file_path": "/some/file.py" }
        }
      ]
    }
  ]
}
```

**Message object fields**

| Field | Type | Description |
|---|---|---|
| `role` | string | One of `user`, `assistant`, `system`, or `result` |
| `content` | string | Message text. Can be a plain string or a serialized content block array depending on the source JSONL. |
| `timestamp` | string | ISO 8601 timestamp from the original session file |
| `tool_calls` | array | List of tool calls made in this turn. Empty array if none. |

**Tool call object fields**

| Field | Type | Description |
|---|---|---|
| `name` | string | Tool name (e.g., `Read`, `Edit`, `Bash`) |
| `input` | object | Parameters passed to the tool |

Returns `404` if the file doesn't exist in `data/`.

---

## Action Endpoints (POST)

All POST endpoints accept and return `application/json`.

---

### POST /refresh-data

Triggers a re-extraction of Claude Code session logs from `~/.claude/projects/`. This runs `extract_logs.py` and rebuilds the `data/` directory and `index.json`.

**Request body**

None required. You can send an empty body or `{}`.

**Response**

```json
{
  "success": true,
  "error": null
}
```

| Field | Type | Description |
|---|---|---|
| `success` | boolean | Whether the extraction completed without errors |
| `error` | string or null | Error message if `success` is false, otherwise null |

The operation runs synchronously. Expect a short delay (under a second for most installs, longer if you have hundreds of sessions).

---

### POST /export-pdf

Generates a printable HTML page from a conversation. The response is HTML, not JSON. The frontend opens it in a new tab and triggers the browser's print dialog, which the user can use to save as PDF.

**Request body**

```json
{
  "title": "My Conversation Title",
  "messages": [
    {
      "role": "user",
      "content": "...",
      "timestamp": "2024-03-10T14:23:01Z",
      "tool_calls": []
    }
  ],
  "file_path": "2024-03-10/abc123def456.json"
}
```

| Field | Type | Description |
|---|---|---|
| `title` | string | Title shown at the top of the printed page |
| `messages` | array | Full message array from the session |
| `file_path` | string | Session file path, used for display purposes |

**Response**

Returns `text/html`. A fully self-contained HTML page styled for print. The frontend handles opening this in a new window.

---

### POST /generate-summary

Sends a conversation to the Anthropic Claude API and streams back a summary. The server acts as a proxy so the API key is never exposed in client-side code.

**Request body**

```json
{
  "title": "My Conversation Title",
  "conversation": "Full conversation text...",
  "file_path": "2024-03-10/abc123def456.json",
  "api_key": "sk-ant-...",
  "custom_instructions": "Focus on technical decisions made."
}
```

| Field | Type | Required | Description |
|---|---|---|---|
| `title` | string | yes | Conversation title, included in the prompt |
| `conversation` | string | yes | Full text of the conversation to summarize |
| `file_path` | string | yes | Session path, used for context in the prompt |
| `api_key` | string | yes | Anthropic API key. Stored in `sessionStorage` on the client, not persisted to disk. |
| `custom_instructions` | string | no | Optional extra instructions appended to the summary prompt |

**Response**

```json
{
  "summary": "This conversation covered..."
}
```

| Field | Type | Description |
|---|---|---|
| `summary` | string | The generated summary text from the Claude API |

Returns an error response if the API key is invalid or the Anthropic API is unreachable:

```json
{
  "success": false,
  "error": "Invalid API key"
}
```

---

## Error Handling

The server returns standard HTTP status codes:

| Code | Meaning |
|---|---|
| `200` | OK |
| `404` | File not found (data endpoint) |
| `405` | Method not allowed |
| `500` | Server-side error during extraction or API proxy |

Error responses for POST endpoints include a JSON body with a `success: false` field and an `error` string.

---

## Notes

- No rate limiting. This runs locally and is single-user by design.
- No authentication. Don't expose port 8001 to a network interface.
- The server does not use threads or async I/O. It handles one request at a time, which is fine for a local single-user tool.
- API keys passed to `/generate-summary` are never written to disk by the server. The client stores them in `sessionStorage` only.
