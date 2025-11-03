# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| 3.x     | Yes       |
| 2.x     | No        |
| 1.x     | No        |

## Security Model

Claude Code Log Viewer is a **local-only tool**. It binds to `localhost:8001` and is not designed for network exposure. Here's what that means in practice:

**Network Boundaries**
- The HTTP server binds to `127.0.0.1` only. It will not accept connections from other machines.
- CORS headers are restricted to `localhost:8001`.
- No authentication is required because the tool is not network-accessible.

**API Key Handling**
- Claude API keys (used for the optional AI summary feature) are stored in the browser's `sessionStorage` by default, or `localStorage` if the user opts in.
- Keys are sent to the backend per-request so the server can proxy calls to Anthropic's API.
- Keys are never persisted on the server side, never logged, and never written to disk by the backend.

**Data Access**
- The server reads Claude Code session files from `~/.claude/projects/` (read-only).
- Processed conversation data is written to the `data/` directory within the project.
- The server serves static files from `src/frontend/` and `data/`.

**Input Handling**
- All user-generated content is HTML-escaped before DOM insertion to prevent XSS.
- The backend validates request bodies before processing.

## Reporting a Vulnerability

If you find a security issue, please report it responsibly:

1. **Preferred**: Create a [GitHub Security Advisory](https://github.com/sanchez314c/claude-logviewer/security/advisories/new)
2. **Alternative**: Open a private issue or contact the maintainer through their [GitHub profile](https://github.com/sanchez314c)

Please do **not** open a public GitHub issue for security problems.

You should hear back within 48 hours. If the issue is confirmed, a fix will be released as a patch version and credited in the CHANGELOG.

## Known Security Boundaries

These are intentional design decisions, not vulnerabilities:

- **No authentication**: The tool runs locally and is not network-accessible. Adding auth would add complexity with no security benefit.
- **File system access**: The server reads from `~/.claude/` and writes to `data/`. This is the tool's core function, not a vulnerability.
- **API key in request body**: The key is sent from browser to localhost backend over loopback. It never crosses a network boundary.
