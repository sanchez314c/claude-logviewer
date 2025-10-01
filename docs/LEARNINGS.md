# Learnings

Real observations from building and maintaining Claude Code Log Viewer. Things that surprised us, things that saved us time, and things we'd do differently (or the same) again.

---

## Python stdlib is enough for a local HTTP server

We didn't need Flask, FastAPI, or any third-party web framework. Python's built-in `http.server` handles routing, static file serving, and JSON responses fine for a tool that gets maybe a dozen requests per session from a single user on localhost.

The zero-dependency approach means no `pip install`, no virtual environment, no dependency version conflicts. Users just need Python 3.8+. For a local tool that runs in the background, that's the right trade-off.

The main limitation: it's synchronous and single-threaded. That's actually fine here because there's only ever one user and requests are infrequent. If this were a shared or multi-user tool, we'd need something async.

---

## Vanilla JS can handle a full SPA

`app.js` is 1080 lines of vanilla JavaScript with no build step, no npm, no bundler. It handles routing, state management, search, filtering, markdown rendering, and all the UI interactions.

The key insight: a lot of the complexity React/Vue manage for you (component trees, re-renders, state sync) only exists because apps are big and shared across many developers. For a single-purpose local tool with one developer, that machinery adds more overhead than it removes.

We did hit the point where the file is getting long enough that splitting it into modules would help readability. ES modules work in modern browsers without a build step, so that's the direction if we revisit the architecture.

---

## Claude Code's session storage format isn't documented

Claude Code stores conversation sessions as JSONL files in `~/.claude/projects/`. We figured this out by poking around the filesystem. Anthropic hasn't published a spec for the format (as of the time this was written), so `extract_logs.py` was built by observation.

Some things we found:
- Each line in the JSONL is a separate event, not a complete message
- The `role` field can be `user`, `assistant`, `system`, or `result`
- The `content` field is sometimes a plain string, sometimes an array of content block objects (e.g., `[{"type": "text", "text": "..."}, {"type": "tool_use", ...}]`)
- Tool calls are embedded in the assistant message content blocks, not in a separate top-level field
- Session files are named with a UUID and stored in subdirectories named after the project path (URL-encoded)

This means the extraction code has to handle several different shapes of message content. If Anthropic changes the format internally, the extractor breaks. We don't have a great answer for that other than writing defensive parsing and checking new Claude Code versions when they ship.

---

## launchd and systemd are more different than they look

Both start services and restart them on failure. The similarity ends there.

launchd (macOS) uses XML plist files. The lifecycle model is: load the plist, launchd decides when to start the process. `launchctl load` doesn't necessarily start it immediately. `KeepAlive` controls restart behavior. Debugging requires checking `launchctl list` and reading crash logs in Console.app.

systemd (Linux) uses INI-style unit files. User services (`systemctl --user`) run per-login-session and need `lingering` enabled if you want them to survive after you log out. Debugging is much nicer: `journalctl --user -u cc-logviewer` gives you a full log stream.

We spent more time on the macOS side getting the plist right than on the Linux side. The systemd unit file was straightforward.

---

## CORS enforcement applies even on localhost

We assumed that since everything is on the same machine, CORS headers might not matter. Wrong. Browsers enforce the same-origin policy based on port, not just host. If something on `localhost:3000` tried to fetch from `localhost:8001`, the browser blocks it without the right CORS headers.

We locked the allowed origin to `localhost:8001` (same origin as the server). That prevents any other local web app from making requests to the log viewer's API, which is the right call even for a local tool.

---

## sessionStorage beats localStorage for API keys

The summary feature lets users enter their Anthropic API key so the server can proxy requests to the Claude API. We store that key in `sessionStorage` rather than `localStorage`.

`localStorage` persists until explicitly cleared. `sessionStorage` is wiped when the browser tab closes. For a credential you're entering temporarily, `sessionStorage` is the safer default. The user gets prompted again next session, which is a minor inconvenience but the right trade-off against accidentally leaving a key sitting in browser storage indefinitely.

---

## CSS custom properties make theming much easier

The dark theme (matching Claude.ai's UI) uses CSS custom properties throughout. Colors, spacing, and border-radius values are defined as variables on `:root` and referenced everywhere else.

When we needed to tweak a color (which happened several times while matching the Claude.ai palette), we changed one line instead of hunting through 600 lines of CSS. That alone justified the approach.

The alternative, hardcoding hex values everywhere, makes style iteration painful fast.

---

## Date-organized flat JSON files work well for read-heavy data

The `data/` directory is organized as `data/YYYY-MM-DD/session-uuid.json` with a top-level `data/index.json` that lists everything.

This pattern works well because:
- Read frequency is high (every time you open a session), write frequency is low (only on refresh)
- Files are small enough to send over a local HTTP connection with no meaningful latency
- The date organization makes it easy to reason about what's in there and prune old data if needed
- No database dependency, no query language, no schema migration

The main downside: if you have thousands of sessions, the index file gets large and the initial load slows down. We haven't hit that problem yet, but it's the obvious scaling concern.

---

## Extracting JSONL is faster than it looks

Early on there was some concern that re-parsing hundreds of JSONL files on every refresh would be too slow. In practice, `extract_logs.py` runs in well under a second for a typical install with a few months of sessions. JSONL parsing is simple line-by-line work and Python handles it fine.

The refresh is synchronous and the user waits for it, so if it ever gets slow we'd need to add a progress indicator or make it async. For now it's fast enough that it hasn't been worth the complexity.
