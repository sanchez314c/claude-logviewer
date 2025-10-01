# FAQ

## General

**Q: What is Claude Code Log Viewer?**
A: A web-based tool that reads your Claude Code conversation logs and presents them in a browsable, searchable interface at `http://localhost:8001`.

**Q: Does it need Node.js or npm?**
A: No. It's pure Python + vanilla JavaScript. No npm, no bundlers, no build step.

**Q: What Python version do I need?**
A: Python 3.8 or higher.

**Q: Does it send my data anywhere?**
A: By default, no. Everything stays local. The only external call happens if you opt in to AI summaries, which sends conversation text to the Anthropic API.

## Usage

**Q: How do I refresh conversations?**
A: Click the refresh button in the top-right corner of the web UI, or run `python3 src/backend/extract_logs.py` manually.

**Q: Can I export conversations?**
A: Yes. The viewer supports export to Markdown, PDF, JSON, and plain text.

**Q: How do I get AI summaries?**
A: Click the settings gear, enter your Anthropic API key, and save. Then use the summarize button on any conversation.

**Q: Where are my conversations stored?**
A: Extracted conversations are stored in the `data/` directory, organized by date (YYYY-MM-DD).

## Service

**Q: Do I have to install it as a service?**
A: No. You can just run `./run-source-linux.sh` whenever you want to use it. The service install is optional for auto-start on login.

**Q: What port does it use?**
A: Port 8001 on localhost only. It's not accessible from other machines.

**Q: Can I change the port?**
A: Edit the `PORT` variable in `src/backend/server-daemon.py`.

---

*Last Updated: 2026-03-13*
