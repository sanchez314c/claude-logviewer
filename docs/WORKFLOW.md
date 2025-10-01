# Development Workflow

## Making Changes

1. Edit source files directly in `src/frontend/` or `src/backend/`
2. No build step needed - Python and JS are interpreted
3. Restart the server to pick up backend changes
4. Refresh the browser to pick up frontend changes

## Adding a New API Endpoint

1. Open `src/backend/server-daemon.py`
2. Add your handler method to `LogViewerHandler`
3. Route it in `do_GET()` or `do_POST()`
4. Restart the server

## Updating Log Extraction

1. Edit `src/backend/extract_logs.py`
2. Test by running: `python3 src/backend/extract_logs.py`
3. Check `data/index.json` for correct output

## Testing

```bash
python3 -m pytest tests/
```

## Release Process

1. Update version in `src/frontend/index.html` footer
2. Update `CHANGELOG.md`
3. Update `VERSION_MAP.md`
4. Tag the release: `git tag v1.x.x`

---

*Last Updated: 2026-03-13*
