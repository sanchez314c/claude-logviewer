# Product Requirements Document
## Claude Code Log Viewer

**Version**: 3.3.0
**Author**: J. Michaels
**Last Updated**: 2026-03-13

---

## Problem

Claude Code stores every conversation as a JSONL file on your local machine. There's no built-in way to browse those sessions, search through past conversations, or export them for documentation. If you want to find something you discussed two weeks ago, your only option is hunting through raw JSON files.

This tool fills that gap.

---

## What It Is

A lightweight, locally-hosted web interface for browsing, searching, and exporting Claude Code conversation logs. You run it once, it serves on localhost:8001, and you get a full UI for your conversation history. No cloud, no accounts, no external dependencies.

---

## Target Users

Anyone using Claude Code who wants to:

- Review past conversations to recall decisions or approaches
- Search for specific topics across many sessions
- Export conversations as documentation or references
- Get quick AI-generated summaries of longer sessions

---

## Core Features

### Priority 1 (must ship)

**Log extraction and parsing**
- Reads Claude Code's native JSONL session files from their default storage locations on each OS
- Parses messages correctly, including tool use blocks and multi-part content
- Handles malformed or empty files without crashing

**Date-organized browsing**
- Sessions grouped and sorted by date
- Clear session titles and timestamps
- Quick jump to any session

**Conversation display**
- Role-colored messages (user, assistant, system)
- Proper rendering of code blocks
- Scrollable, readable layout

**Search and filter**
- Filter sessions by date range
- Full-text search across session content
- Results update as you type

### Priority 2 (ship soon after)

**Export options**
- Export individual sessions as Markdown, JSON, plain text, or PDF
- Exported files are clean and readable without any viewer tooling

**AI summaries**
- Optional integration with the Claude API to generate a plain-English summary of any session
- Requires user to supply their own API key
- Gracefully disabled when no key is configured

**View modes**
- Compact view: just the text, no metadata noise
- Full view: includes timestamps, token counts, tool calls

**Keyboard navigation**
- Navigate sessions and messages without the mouse
- Standard shortcuts (arrow keys, search hotkey)

### Priority 3 (nice to have)

**Cross-platform service management**
- Install as a background service on macOS (launchd), Linux (systemd), or Windows (NSSM)
- Starts automatically on login
- Manageable via provided install/uninstall scripts

**Auto-refresh**
- Detects new sessions without requiring a manual page reload

**Settings persistence**
- User preferences (view mode, filters, etc.) survive page refreshes

---

## Non-Goals

This tool does not:

- Modify, delete, or write to any Claude Code session files
- Sync conversations across machines or to any remote server
- Require internet access (except for the optional AI summary feature)
- Collect any analytics or telemetry of any kind
- Act as a chat interface or let you continue past conversations

---

## Technical Constraints

- Python 3.8 or newer, using the standard library only (no pip installs)
- Frontend in vanilla JavaScript, no npm, no build step
- Must work on macOS, Linux, and Windows
- Served at localhost:8001
- Must handle thousands of sessions without noticeable lag

---

## Success Criteria

- Installs and runs on a fresh macOS, Linux, or Windows machine with just Python 3.8+
- Loads 1000+ sessions and renders them without lag
- Search returns results in under one second on typical hardware
- Export produces clean, usable files in all four formats
- Install/uninstall scripts complete without errors on supported platforms
- No external Python packages required at runtime

---

## Out of Scope for v3

Session tagging, favorites, a statistics dashboard, theme switching, and configurable log source directories are tracked in TODO.md for a future release.
