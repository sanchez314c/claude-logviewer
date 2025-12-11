#!/usr/bin/env python3
"""
Claude Code Log Viewer Server - Daemon Version
Designed to run as a system service/daemon
"""

import http.server
import socketserver
from socketserver import ThreadingMixIn
import subprocess
import json
import os
import sys
import signal
import logging
import html
import errno
from pathlib import Path
from datetime import datetime
import time
import urllib.parse
from urllib.parse import urlparse
import requests

# Configure logging to output to stdout/stderr for LaunchAgent to capture
# LaunchAgent will handle routing stdout to stdout.log and stderr to stderr.log
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.StreamHandler(sys.stdout)  # Send all logs to stdout for LaunchAgent
    ]
)
logger = logging.getLogger("ClaudeCodeLogViewer")

# Configuration (hardcoded - no user configuration needed)
PORT = 8001  # Claude Code Log Viewer port
HOST = 'localhost'
MAX_CONTENT_LENGTH = 10 * 1024 * 1024  # 10MB
ALLOWED_ORIGIN = 'http://localhost:8001'
SCRIPT_DIR = Path(__file__).parent.parent.parent
DATA_DIR = SCRIPT_DIR / "data"
EXTRACT_SCRIPT = SCRIPT_DIR / "src" / "backend" / "extract_logs.py"

class LogViewerHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(SCRIPT_DIR / "src" / "frontend"), **kwargs)
    
    def do_GET(self):
        if self.path == '/refresh':
            self.handle_refresh()
        elif self.path.startswith('/data/'):
            self.handle_data_request()
        else:
            super().do_GET()

    def do_POST(self):
        if self.path == '/export-pdf':
            self.handle_pdf_export()
        elif self.path == '/generate-summary':
            self.handle_summary_generation()
        elif self.path == '/refresh-data':
            self.handle_refresh_data()
        else:
            self.send_error(404, "Endpoint not found")
    
    def handle_refresh(self):
        """Handle the refresh endpoint to extract new logs"""
        logger.info("Refresh requested - extracting logs...")
        
        extract_script = EXTRACT_SCRIPT  # L4: use module constant

        if not extract_script.exists():
            self.send_error(404, "Extract script not found")
            return
        
        try:
            # Run the extraction script
            result = subprocess.run(
                [sys.executable, str(extract_script)],
                cwd=str(SCRIPT_DIR),
                capture_output=True,
                text=True,
                timeout=30
            )
            
            if result.returncode == 0:
                logger.info("Log extraction completed successfully")
                self.send_response(200)
                self.send_header('Content-Type', 'application/json')
                self.end_headers()
                self.wfile.write(json.dumps({
                    'status': 'success',
                    'message': 'Logs extracted successfully'
                }).encode())
            else:
                logger.error(f"Log extraction failed: {result.stderr}")
                self.send_response(500)
                self.send_header('Content-Type', 'application/json')
                self.end_headers()
                self.wfile.write(json.dumps({
                    'status': 'error',
                    'message': 'Extraction failed'
                }).encode())

        except subprocess.TimeoutExpired:
            logger.error("Log extraction timed out")
            self.send_error(504, "Extraction timed out")
        except Exception as e:
            logger.error(f"Error during extraction: {str(e)}")
            self.send_error(500, "Internal server error")

    def handle_refresh_data(self):
        """Handle the refresh-data endpoint to extract new logs (POST version)"""
        logger.info("Refresh-data requested - extracting logs...")

        # Validate Content-Length (H2, L3 — body is unused so skip reading it)
        try:
            content_length = int(self.headers.get('Content-Length', 0))
            if content_length < 0 or content_length > 10485760:  # 10MB max
                self.send_error(400, "Invalid Content-Length")
                return
        except (ValueError, TypeError):
            self.send_error(400, "Invalid Content-Length")
            return

        extract_script = EXTRACT_SCRIPT  # L4: use module constant

        if not extract_script.exists():
            self.send_response(404)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({
                'success': False,
                'error': 'Extract script not found'
            }).encode())
            return

        try:
            # Run the extraction script
            result = subprocess.run(
                [sys.executable, str(extract_script)],
                cwd=str(SCRIPT_DIR),
                capture_output=True,
                text=True,
                timeout=30
            )

            if result.returncode == 0:
                logger.info("Log extraction completed successfully")
                self.send_response(200)
                self.send_header('Content-Type', 'application/json')
                self.end_headers()
                self.wfile.write(json.dumps({
                    'success': True,
                    'message': 'Data refreshed successfully'
                }).encode())
            else:
                logger.error(f"Log extraction failed: {result.stderr}")
                self.send_response(500)
                self.send_header('Content-Type', 'application/json')
                self.end_headers()
                self.wfile.write(json.dumps({
                    'success': False,
                    'error': 'Extraction failed'
                }).encode())

        except subprocess.TimeoutExpired:
            logger.error("Log extraction timed out")
            self.send_response(504)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({
                'success': False,
                'error': 'Extraction timed out'
            }).encode())
        except Exception as e:
            logger.error(f"Error during extraction: {str(e)}")
            self.send_response(500)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({
                'success': False,
                'error': 'Internal server error'
            }).encode())

    def handle_data_request(self):
        """Handle requests for conversation data files"""
        # Strip query string before processing path (M2)
        parsed_path = urlparse(self.path)
        data_path = parsed_path.path[6:]  # Strip /data/ from path only

        # Resolve to absolute path and verify it's within data directory (C1)
        data_dir = (SCRIPT_DIR / "data").resolve()
        full_path = (SCRIPT_DIR / "data" / data_path).resolve()
        try:
            full_path.relative_to(data_dir)
        except ValueError:
            self.send_error(403, "Access denied")
            return

        logger.info(f"Data request: {self.path} -> {full_path}")

        if not full_path.exists():
            logger.warning(f"Data file not found: {full_path}")
            self.send_error(404, "Data file not found")
            return

        try:
            with open(full_path, 'r', encoding='utf-8') as f:
                content = f.read()

            # Determine content type
            if data_path.endswith('.json'):
                content_type = 'application/json'
            else:
                content_type = 'text/plain'

            self.send_response(200)
            self.send_header('Content-Type', content_type)
            self.send_header('Access-Control-Allow-Origin', ALLOWED_ORIGIN)
            self.end_headers()
            self.wfile.write(content.encode('utf-8'))
            logger.info(f"Served data file: {data_path} ({len(content)} bytes)")

        except Exception as e:
            logger.error(f"Error serving data file {full_path}: {e}")
            self.send_error(500, "Internal server error")

    def handle_pdf_export(self):
        """Handle PDF export requests"""
        logger.info("PDF export requested")

        try:
            # Read the request body with bounded size and validated Content-Length (H2)
            try:
                content_length = int(self.headers.get('Content-Length', 0))
                if content_length < 0 or content_length > 10485760:  # 10MB max
                    self.send_error(400, "Invalid Content-Length")
                    return
            except (ValueError, TypeError):
                self.send_error(400, "Invalid Content-Length")
                return
            post_data = self.rfile.read(content_length)
            data = json.loads(post_data.decode('utf-8'))

            title = data.get('title', 'Conversation Export')
            messages = data.get('messages', [])
            file_path = data.get('file_path', 'conversation')

            logger.info(f"Generating PDF for: {title} ({len(messages)} messages)")

            # Generate PDF content (HTML for browser print)
            pdf_content = self.generate_pdf_html(title, messages, file_path)

            # Generate filename
            safe_filename = file_path.replace('/', '_').replace('\\', '_').replace('.json', '') + '.pdf'

            # Send response as HTML (browser will handle print/save as PDF)
            self.send_response(200)
            self.send_header('Content-Type', 'text/html')
            self.send_header('Content-Disposition', f'inline; filename="{safe_filename}"')
            self.send_header('Access-Control-Allow-Origin', ALLOWED_ORIGIN)
            self.end_headers()

            self.wfile.write(pdf_content.encode('utf-8'))
            logger.info(f"PDF HTML generated and sent: {safe_filename}")

        except json.JSONDecodeError as e:
            logger.error(f"Invalid JSON in PDF export request: {e}")
            self.send_error(400, "Invalid JSON data")
        except Exception as e:
            logger.error(f"Error generating PDF: {e}")
            self.send_error(500, "Internal server error")

    def handle_summary_generation(self):
        """Handle conversation summary generation requests"""
        logger.info("Summary generation requested")

        try:
            # Read the request body with bounded size and validated Content-Length (H2)
            try:
                content_length = int(self.headers.get('Content-Length', 0))
                if content_length < 0 or content_length > 10485760:  # 10MB max
                    self.send_error(400, "Invalid Content-Length")
                    return
            except (ValueError, TypeError):
                self.send_error(400, "Invalid Content-Length")
                return
            post_data = self.rfile.read(content_length)
            data = json.loads(post_data.decode('utf-8'))

            title = data.get('title', 'Conversation')
            conversation = data.get('conversation', '')
            file_path = data.get('file_path', 'conversation')
            api_key = data.get('api_key', '')
            custom_instructions = data.get('custom_instructions', '')

            logger.info(f"Generating summary for: {title}")
            logger.info(f"Conversation length: {len(conversation)} characters")
            logger.info(f"Custom instructions: {custom_instructions[:100] if custom_instructions else 'None'}...")
            logger.info(f"First 200 chars of conversation: {conversation[:200]}...")

            # Generate summary using Claude API
            summary = self.generate_claude_summary(title, conversation, file_path, api_key, custom_instructions)

            # Send response
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Access-Control-Allow-Origin', ALLOWED_ORIGIN)
            self.end_headers()

            self.wfile.write(json.dumps({
                'summary': summary,
                'title': title,
                'file_path': file_path
            }).encode('utf-8'))
            logger.info(f"Summary generated successfully")

        except json.JSONDecodeError as e:
            logger.error(f"Invalid JSON in summary request: {e}")
            self.send_response(400)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({'error': 'Invalid JSON data'}).encode('utf-8'))
        except Exception as e:
            logger.error(f"Error generating summary: {e}")
            self.send_response(500)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            self.wfile.write(json.dumps({'error': 'Internal server error'}).encode('utf-8'))

    def generate_claude_summary(self, title, conversation, file_path, api_key, custom_instructions=''):
        """Generate summary using Claude API"""

        # Use API key from request
        if not api_key:
            logger.warning("No API key provided in request")
            return "⚠️ **Error**: API key required. Please set your Anthropic API key in the settings to enable summarization."

        try:
            # Prepare the prompt for Claude
            prompt = f"""You are analyzing a Claude Code conversation log. Please provide a detailed summary of the following conversation. Focus specifically on:

1. **Main Topics**: What are the key subjects discussed in this conversation?
2. **Key Decisions**: What important decisions or conclusions were reached?
3. **Action Items**: What tasks or next steps were identified?
4. **Technical Details**: Any important technical concepts, code changes, or file operations mentioned?
5. **Problem Solving**: What problems were addressed and how were they resolved?
6. **Overall Purpose**: What was the main goal or outcome of this conversation?

**IMPORTANT**: Analyze ONLY the conversation content provided below. Do not analyze any external files or documentation.

**Conversation Title**: {title}
**File**: {file_path}

**Conversation Content**:
{conversation}"""

            # Add custom instructions if provided
            if custom_instructions and custom_instructions.strip():
                prompt += f"""

**Custom Instructions**:
{custom_instructions.strip()}

Please incorporate these custom focus areas into your analysis while maintaining the structured summary format above."""

            prompt += """

Please provide a clear, well-structured summary focusing on what actually happened in this conversation."""

            # Make request to Claude API
            headers = {
                'x-api-key': api_key,
                'content-type': 'application/json',
                'anthropic-version': '2023-06-01'
            }

            data = {
                'model': 'claude-sonnet-4-5-20250929',
                'max_tokens': 1000,
                'temperature': 0.3,
                'messages': [
                    {
                        'role': 'user',
                        'content': prompt
                    }
                ]
            }

            response = requests.post(
                'https://api.anthropic.com/v1/messages',
                headers=headers,
                json=data,
                timeout=300
            )

            if response.status_code == 200:
                result = response.json()
                return result['content'][0]['text']
            else:
                logger.error(f"Claude API error: {response.status_code} - {response.text}")
                return f"⚠️ **Error**: Failed to generate summary (HTTP {response.status_code}). Please check your API key and try again."

        except requests.exceptions.Timeout:
            logger.error("Claude API request timed out")
            return "⚠️ **Error**: Request to Claude API timed out. Please try again."
        except requests.exceptions.RequestException as e:
            logger.error(f"Request error to Claude API: {e}")
            return f"⚠️ **Error**: Network error when calling Claude API: {str(e)}"
        except Exception as e:
            logger.error(f"Unexpected error in Claude API call: {e}")
            return f"⚠️ **Error**: Unexpected error: {str(e)}"

    def generate_pdf_html(self, title, messages, file_path):
        """Generate HTML content for PDF printing - no external dependencies"""

        # Escape user-supplied values to prevent XSS
        title = html.escape(title)
        file_path = html.escape(file_path)

        html_content = f"""<!DOCTYPE html>
<html>
<head>
    <title>{title}</title>
    <meta charset="UTF-8">
    <style>
        @page {{
            margin: 2cm;
            size: A4;
        }}
        body {{
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
            font-size: 12pt;
            line-height: 1.4;
            color: #333;
            margin: 0;
            padding: 0;
        }}
        h1 {{
            font-size: 24pt;
            color: #D97757;
            border-bottom: 3px solid #D97757;
            padding-bottom: 10px;
            margin-bottom: 20px;
            page-break-after: avoid;
        }}
        h2 {{
            font-size: 16pt;
            color: #333;
            margin-top: 24pt;
            margin-bottom: 12pt;
            page-break-after: avoid;
        }}
        .meta {{
            background: #f5f5f5;
            padding: 15px;
            border-radius: 5px;
            margin-bottom: 20px;
            font-size: 10pt;
        }}
        .message {{
            margin: 20px 0;
            padding: 15px;
            border-left: 4px solid #ddd;
            page-break-inside: avoid;
        }}
        .user {{
            border-left-color: #5B8DEE;
            background: #f8f9ff;
        }}
        .assistant {{
            border-left-color: #5C9E31;
            background: #f8fff8;
        }}
        .system {{
            border-left-color: #D97757;
            background: #fff8f0;
        }}
        .message-content {{
            white-space: pre-wrap;
            font-family: 'SF Mono', 'Monaco', 'Consolas', monospace;
            font-size: 10pt;
            background: #f8f8f8;
            padding: 10px;
            border-radius: 3px;
            margin: 8px 0;
            overflow-x: auto;
        }}
        .tool-call {{
            background: #e6f3ff;
            padding: 10px;
            border-radius: 5px;
            margin: 8px 0;
            font-size: 9pt;
        }}
        .tool-name {{
            font-weight: bold;
            color: #0066cc;
            margin-bottom: 5px;
        }}
        pre {{
            font-family: 'SF Mono', 'Monaco', 'Consolas', monospace;
            font-size: 9pt;
            background: #f0f0f0;
            padding: 8px;
            border-radius: 3px;
            overflow-x: auto;
            margin: 5px 0;
        }}
        .page-break {{
            page-break-before: always;
        }}
        @media print {{
            .no-print {{
                display: none;
            }}
        }}
    </style>
</head>
<body>
    <div class="no-print" style="text-align: center; margin: 20px 0; padding: 10px; background: #f0f8ff; border: 1px solid #0066cc; border-radius: 5px;">
        <p style="margin: 0; font-size: 14pt;"><strong>Use Ctrl+P (Cmd+P on Mac) to save as PDF</strong></p>
    </div>
    <h1>{title}</h1>
    <div class="meta">
        <strong>File:</strong> {file_path}<br>
        <strong>Messages:</strong> {len(messages)}<br>
        <strong>Exported:</strong> {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}
    </div>
"""

        SAFE_ROLES = {'user', 'assistant', 'system', 'unknown'}

        for i, msg in enumerate(messages):
            raw_role = msg.get('role', 'unknown')
            safe_role = raw_role if raw_role in SAFE_ROLES else 'unknown'  # H1: whitelist for CSS class
            display_role = html.escape(raw_role)  # H1: escaped for display text
            content = html.escape(msg.get('content', ''))

            # Add page break every 10 messages to avoid too long pages
            if i > 0 and i % 10 == 0:
                html_content += '<div class="page-break"></div>'

            html_content += f"""
    <div class="message {safe_role}">
        <h2>{display_role.upper()}</h2>
"""

            if content:
                html_content += f'        <div class="message-content">{content}</div>\n'

            # Add tool calls if present
            if 'tool_calls' in msg and msg['tool_calls']:
                html_content += f'        <h3>Tool Calls ({len(msg["tool_calls"])})</h3>\n'
                for tool_call in msg['tool_calls']:
                    tool_name = html.escape(tool_call.get('name', 'Unknown Tool'))
                    tool_input = html.escape(json.dumps(tool_call.get('input', {}), indent=2))
                    html_content += f"""
        <div class="tool-call">
            <div class="tool-name">{tool_name}</div>
            <pre>{tool_input}</pre>
        </div>
"""

            html_content += '    </div>\n'

        html_content += """
</body>
</html>"""

        return html_content

    def log_message(self, format, *args):
        """Override to use our logger"""
        logger.info("%s - %s" % (self.address_string(), format % args))

class ThreadedHTTPServer(ThreadingMixIn, http.server.HTTPServer):
    """Threaded HTTP Server that allows address reuse"""
    allow_reuse_address = True
    daemon_threads = True

def signal_handler(signum, frame):
    """Handle shutdown signals gracefully"""
    logger.info(f"Received signal {signum}, shutting down...")
    sys.exit(0)

def check_data():
    """Check if conversation data exists"""
    index_file = SCRIPT_DIR / "data" / "index.json"
    if index_file.exists():
        size = index_file.stat().st_size
        logger.info(f"Found conversation data: {size:,} bytes")
        return True
    else:
        logger.warning("No conversation data found - will use sample data")
        return False

def main():
    """Main daemon function"""
    logger.info("=" * 60)
    logger.info("Claude Code Log Viewer Daemon Starting")
    logger.info(f"Port: {PORT}")
    logger.info(f"Host: {HOST}")
    logger.info(f"Directory: {SCRIPT_DIR}")
    logger.info("=" * 60)
    
    # Setup signal handlers for graceful shutdown
    signal.signal(signal.SIGTERM, signal_handler)
    signal.signal(signal.SIGINT, signal_handler)
    
    # Check for existing data
    check_data()
    
    # Change to the correct directory
    os.chdir(str(SCRIPT_DIR))
    
    # Start the server
    try:
        with ThreadedHTTPServer((HOST, PORT), LogViewerHandler) as httpd:
            logger.info(f"✅ Server running at http://{HOST}:{PORT}")
            logger.info(f"Service is ready - access the viewer at http://localhost:{PORT}")
            logger.info(f"Refresh endpoint: http://localhost:{PORT}/refresh")
            
            # Write a PID file for service management
            pid_file = SCRIPT_DIR / "logs" / "server.pid"
            pid_file.parent.mkdir(parents=True, exist_ok=True)  # Ensure logs directory exists
            pid_file.write_text(str(os.getpid()))
            logger.info(f"PID file written: {pid_file}")
            
            # Serve forever (daemon mode)
            httpd.serve_forever()
            
    except OSError as e:
        if e.errno == errno.EADDRINUSE:
            logger.error(f"Port {PORT} is already in use!")
            logger.error("Another instance may be running. Check with: lsof -i :8001")
            sys.exit(1)
        else:
            logger.error(f"Server error: {e}")
            raise
    except Exception as e:
        logger.error(f"Unexpected error: {e}")
        raise
    finally:
        # Clean up PID file
        pid_file = SCRIPT_DIR / "logs" / "server.pid"
        if pid_file.exists():
            pid_file.unlink()
            logger.info("PID file removed")

if __name__ == "__main__":
    main()