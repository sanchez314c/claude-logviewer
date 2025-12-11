// Updated export functionality with multiple formats - v3.2.0
console.log("App starting...");

// Sanitize HTML to prevent XSS
function escapeHTML(str) {
    if (!str) return '';
    const div = document.createElement('div');
    div.appendChild(document.createTextNode(str));
    return div.innerHTML;
}

// Global variables
let allConversations = [];
let currentFilter = 'all';
let currentSearch = '';
let apiKey = '';
let currentSummary = null;
let exportCloseHandler = null; // H5: track export dropdown close handler to prevent listener leak

// DOM elements
const conversationList = document.getElementById('conversation-list');
const conversationView = document.getElementById('conversation-view');
const searchInput = document.getElementById('search-input');
const dateFilter = document.getElementById('date-filter');
const logoLink = document.getElementById('logo-link');

// Settings modal elements
const settingsModal = document.getElementById('settings-modal');
const settingsBtn = document.getElementById('settings-btn');
const closeSettingsBtn = document.getElementById('close-settings');
const saveSettingsBtn = document.getElementById('save-settings');
const apiKeyInput = document.getElementById('api-key');
const apiKeyStorageSelect = document.getElementById('api-key-storage');

console.log("DOM elements loaded:", {
    conversationList: !!conversationList,
    conversationView: !!conversationView,
    searchInput: !!searchInput,
    dateFilter: !!dateFilter
});

// Initialize the application
document.addEventListener('DOMContentLoaded', function() {
    console.log("DOMContentLoaded fired");
    init();
});

function init() {
    console.log("Initializing app...");

    // Load settings
    loadSettings();

    // Set up event listeners
    if (searchInput) {
        // M11: Debounce search to avoid thrashing on every keystroke
        let searchDebounceTimer = null;
        searchInput.addEventListener('input', () => {
            clearTimeout(searchDebounceTimer);
            searchDebounceTimer = setTimeout(handleSearch, 200);
        });
        console.log("Search input listener added");
    }

    if (dateFilter) {
        dateFilter.addEventListener('change', handleDateFilter);
        console.log("Date filter listener added");
    }

    // Set up refresh button
    const refreshBtn = document.getElementById('refresh-btn');
    if (refreshBtn) {
        refreshBtn.addEventListener('click', handleRefresh);
        console.log("Refresh button listener added");
    }

    // Set up logo link
    if (logoLink) {
        logoLink.addEventListener('click', function(e) {
            e.preventDefault();
            showLandingPage();
        });
        console.log("Logo link listener added");
    }

    // Set up settings modal
    if (settingsBtn) {
        settingsBtn.addEventListener('click', openSettings);
        console.log("Settings button listener added");
    }

    if (closeSettingsBtn) {
        closeSettingsBtn.addEventListener('click', closeSettings);
        console.log("Close settings listener added");
    }

    if (saveSettingsBtn) {
        saveSettingsBtn.addEventListener('click', saveSettings);
        console.log("Save settings listener added");
    }

    // Close modal when clicking outside
    if (settingsModal) {
        settingsModal.addEventListener('click', (e) => {
            if (e.target === settingsModal) {
                closeSettings();
            }
        });
    }

    // Load the conversation data
    loadConversationData();
}

async function loadConversationData() {
    try {
        console.log("Loading conversation data...");
        const response = await fetch('data/index.json');
        if (!response.ok) throw new Error('Failed to load conversation data');

        const indexData = await response.json();
        console.log("Loaded index data:", indexData);

        // Extract conversations array from the response
        allConversations = indexData.conversations || [];
        console.log(`Loaded ${allConversations.length} conversations`);

        // Extract unique dates for the filter
        populateDateFilter(allConversations);

        // Display the conversations
        renderConversationList();

    } catch (error) {
        console.error('Error loading conversation data:', error);
        if (conversationList) {
            conversationList.innerHTML = '<div class="error">Failed to load conversation data</div>';
        }
    }
}

function populateDateFilter(conversations) {
    const dates = [...new Set(conversations.map(convo => convo.date))];
    dates.sort((a, b) => new Date(b) - new Date(a));

    if (dateFilter) {
        dateFilter.innerHTML = '<option value="all">All Dates</option>';
        dates.forEach(date => {
            const option = document.createElement('option');
            option.value = date;
            option.textContent = date;
            dateFilter.appendChild(option);
        });
    }
}

function handleSearch() {
    console.log("Search triggered");
    if (!searchInput) return;

    currentSearch = searchInput.value.trim().toLowerCase();
    console.log("Search term:", currentSearch);
    renderConversationList();
}

function handleDateFilter() {
    console.log("Date filter triggered");
    if (!dateFilter) return;

    currentFilter = dateFilter.value;
    renderConversationList();
}

async function handleRefresh() {
    console.log("Refreshing conversation data...");
    const refreshBtn = document.getElementById('refresh-btn');

    if (refreshBtn) {
        refreshBtn.textContent = '↻ Refreshing...';
        refreshBtn.disabled = true;
    }

    try {
        const response = await fetch('/refresh-data', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            }
        });

        // M16: Validate HTTP status before attempting JSON parse
        if (!response.ok) {
            throw new Error(`Server error: ${response.status} ${response.statusText}`);
        }

        const result = await response.json();
        console.log("Refresh result:", result);

        if (result.success) {
            // Reload the conversation data
            await loadConversationData();
            console.log("Data refreshed successfully");
        } else {
            console.error("Refresh failed:", result.error);
            if (conversationList) {
                conversationList.innerHTML = '<div class="error">Refresh failed: ' + escapeHTML(result.error) + '</div>';
            }
        }
    } catch (error) {
        console.error('Error refreshing data:', error);
        if (conversationList) {
            conversationList.innerHTML = '<div class="error">Refresh failed: ' + escapeHTML(error.message) + '</div>';
        }
    } finally {
        if (refreshBtn) {
            refreshBtn.textContent = '↻ Refresh';
            refreshBtn.disabled = false;
        }
    }
}

function renderConversationList() {
    console.log("Rendering conversation list");
    if (!conversationList) return;

    conversationList.innerHTML = '';

    const filteredConversations = filterConversations();
    console.log(`Showing ${filteredConversations.length} of ${allConversations.length} conversations`);

    if (filteredConversations.length === 0) {
        conversationList.innerHTML = '<div class="no-results">No conversations found</div>';
        return;
    }

    filteredConversations.forEach(convo => {
        const item = document.createElement('div');
        item.className = 'conversation-item';
        item.dataset.id = convo.file;
        item.dataset.path = convo.file;

        const title = document.createElement('div');
        title.className = 'conversation-title';
        // Use preview as title or generate a title from filename
        title.textContent = convo.preview ? convo.preview.substring(0, 100) + (convo.preview.length > 100 ? '...' : '') : 'Conversation ' + convo.file;

        const date = document.createElement('div');
        date.className = 'conversation-date';
        date.textContent = convo.date + ' (' + convo.message_count + ' messages)';

        item.appendChild(title);
        item.appendChild(date);

        item.addEventListener('click', () => loadConversation(convo.file));

        conversationList.appendChild(item);
    });
}

function filterConversations() {
    return allConversations.filter(convo => {
        const dateMatch = currentFilter === 'all' || convo.date === currentFilter;
        const searchMatch = currentSearch === '' ||
            (convo.preview && convo.preview.toLowerCase().includes(currentSearch)) ||
            convo.file.toLowerCase().includes(currentSearch);

        return dateMatch && searchMatch;
    });
}

async function loadConversation(filePath) {
    console.log("Loading conversation:", filePath);
    if (!conversationView) return;

    try {
        conversationView.innerHTML = '<div class="loading">Loading conversation...</div>';

        // H4: Reject paths with traversal sequences or disallowed characters
        if (!/^[\w\-./]+$/.test(filePath) || filePath.includes('..')) {
            console.error('Invalid file path rejected:', filePath);
            conversationView.innerHTML = '<div class="error">Invalid conversation path.</div>';
            return;
        }

        const response = await fetch('data/' + filePath);
        if (!response.ok) throw new Error('Failed to load conversation');

        const messages = await response.json();
        console.log("Loaded conversation messages:", messages.length);

        // Generate a better title from the conversation
        const title = generateConversationTitle(messages);
        displayConversation(messages, filePath, title);

    } catch (error) {
        console.error('Error loading conversation:', error);
        if (conversationView) {
            conversationView.innerHTML = '<div class="error">Failed to load conversation: ' + escapeHTML(error.message) + '</div>';
        }
    }
}

function generateConversationTitle(messages) {
    if (!messages || messages.length === 0) {
        return 'Empty Conversation';
    }

    // Find the first user message
    const firstUserMessage = messages.find(msg => msg.role === 'user');

    if (firstUserMessage && firstUserMessage.content) {
        // Get the first line or up to 100 characters
        let content = firstUserMessage.content;

        // Extract first sentence or line
        let title = content.split('.')[0].split('\n')[0].trim();

        // If it's too long, truncate it
        if (title.length > 100) {
            title = title.substring(0, 100) + '...';
        }

        // Remove common prefixes
        title = title.replace(/^(Hey|Hi|Hello| Claude),?\s*/i, '');

        // If still empty after cleanup, use a default
        if (!title || title.length < 3) {
            title = 'Conversation - ' + new Date(messages[0].timestamp || Date.now()).toLocaleDateString();
        }

        return title;
    }

    // No user message found, use timestamp
    const timestamp = messages[0].timestamp;
    if (timestamp) {
        return 'Conversation - ' + new Date(timestamp).toLocaleDateString();
    }

    return 'Untitled Conversation';
}

function displayConversation(messages, filePath, title = null) {
    console.log("Displaying conversation from:", filePath);
    if (!conversationView) {
        console.error("Conversation view element not found!");
        return;
    }

    conversationView.innerHTML = '';

    // Create header
    const header = document.createElement('div');
    header.className = 'conversation-header';

    const titleElement = document.createElement('h2');
    titleElement.className = 'conversation-title-main';
    titleElement.textContent = title || 'Conversation - ' + filePath;

    // Create timestamp with blue dot
    const timestamp = document.createElement('div');
    timestamp.className = 'conversation-date-main';
    // Get date from conversation's first message timestamp, fall back to file path, then current date
    const firstTimestamp = messages.length > 0 && messages[0].timestamp ? new Date(messages[0].timestamp) : null;
    const fileDate = filePath.match(/(\d{4}-\d{2}-\d{2})/);
    const displayDate = firstTimestamp ? firstTimestamp.toLocaleDateString() : (fileDate ? fileDate[1] : new Date().toLocaleDateString());
    const displayTime = firstTimestamp ? firstTimestamp.toLocaleTimeString('en-US', {
        hour: 'numeric',
        minute: '2-digit',
        second: '2-digit',
        hour12: true
    }) : '';
    timestamp.textContent = displayTime ? `● ${displayDate}, ${displayTime}` : `● ${displayDate}`;

    // Create info box
    const infoBox = document.createElement('div');
    infoBox.className = 'conversation-info';

    // Extract session ID from file path
    const sessionIdMatch = filePath.match(/ses_([a-f0-9]+)/i);
    const sessionId = sessionIdMatch ? sessionIdMatch[1] : 'Unknown';

    infoBox.innerHTML = `
        <strong>Directory:</strong> ${escapeHTML(filePath)}<br>
        <strong>Session ID:</strong> ${escapeHTML(sessionId)}<br>
        <strong>Messages:</strong> ${messages.length}
    `;

    header.appendChild(titleElement);
    header.appendChild(timestamp);
    header.appendChild(infoBox);

    // Create controls
    const controlsContainer = document.createElement('div');
    controlsContainer.className = 'conversation-controls';

    // Add a button to toggle between compact and expanded view
    const viewToggle = document.createElement('button');
    viewToggle.className = 'view-toggle';
    viewToggle.textContent = 'Toggle Compact View';
    viewToggle.addEventListener('click', () => {
        messagesContainer.classList.toggle('compact-view');
        viewToggle.textContent = messagesContainer.classList.contains('compact-view')
            ? 'Show Full View'
            : 'Toggle Compact View';
    });

    // Add a button to generate summary
    const summaryToggle = document.createElement('button');
    summaryToggle.className = 'summary-toggle';
    summaryToggle.textContent = 'Generate Summary';
    summaryToggle.addEventListener('click', () => {
        generateSummary(titleElement.textContent, messages, filePath);
    });


    // Export dropdown container
    const exportContainer = document.createElement('div');
    exportContainer.className = 'export-container';

    // Export button
    const exportButton = document.createElement('button');
    exportButton.className = 'export-button';
    exportButton.textContent = 'Export';
    exportButton.addEventListener('click', () => {
        console.log("Export button clicked - showing dropdown");
        exportDropdown.style.display = exportDropdown.style.display === 'block' ? 'none' : 'block';
    });

    // Export dropdown menu
    const exportDropdown = document.createElement('div');
    exportDropdown.className = 'export-dropdown';
    exportDropdown.style.display = 'none';

    // Export options
    const exportOptions = [
        { text: '📝 Markdown', action: 'markdown' },
        { text: '📄 PDF', action: 'pdf' },
        { text: '📋 JSON', action: 'json' },
        { text: '📃 Plain Text', action: 'text' }
    ];

    exportOptions.forEach(option => {
        const exportOption = document.createElement('div');
        exportOption.className = 'export-option';
        exportOption.textContent = option.text;
        exportOption.addEventListener('click', () => {
            handleExport(option.action, titleElement.textContent, messages, filePath);
            exportDropdown.style.display = 'none';
            exportButton.textContent = '✅ Exported!';
            setTimeout(() => {
                exportButton.textContent = 'Export';
            }, 2000);
        });
        exportDropdown.appendChild(exportOption);
    });

    exportContainer.appendChild(exportButton);
    exportContainer.appendChild(exportDropdown);

    controlsContainer.appendChild(viewToggle);
    controlsContainer.appendChild(summaryToggle);
    controlsContainer.appendChild(exportContainer);

    // H5: Remove any existing export close handler before adding a new one
    if (exportCloseHandler) {
        document.removeEventListener('click', exportCloseHandler);
    }
    exportCloseHandler = (e) => {
        if (!exportContainer.contains(e.target)) {
            exportDropdown.style.display = 'none';
        }
    };
    document.addEventListener('click', exportCloseHandler);

    // Create message container
    const messagesContainer = document.createElement('div');
    messagesContainer.className = 'messages-container';

    // Add messages
    messages.forEach((msg, index) => {
        const messageDiv = document.createElement('div');
        messageDiv.className = `message message-${msg.role || 'unknown'}`;

        // Create message header with numbering, role, timestamp, and collapse button
        const messageHeader = document.createElement('div');
        messageHeader.className = 'message-header';

        // Add message number and role
        const roleDiv = document.createElement('div');
        roleDiv.className = 'message-role';
        roleDiv.textContent = `#${index + 1}: ${msg.role ? msg.role.toUpperCase() : 'UNKNOWN'}`;

        // Add timestamp
        const timestamp = new Date(msg.timestamp || Date.now());
        const timestampDiv = document.createElement('div');
        timestampDiv.className = 'message-timestamp';
        timestampDiv.textContent = timestamp.toLocaleString('en-US', {
            month: 'numeric',
            day: 'numeric',
            hour: 'numeric',
            minute: '2-digit',
            second: '2-digit',
            hour12: true
        });

        // Add collapse button
        const collapseButton = document.createElement('button');
        collapseButton.className = 'toggle-button';
        collapseButton.textContent = 'Collapse';
        collapseButton.addEventListener('click', () => {
            const contentDiv = messageDiv.querySelector('.message-content');
            contentDiv.classList.toggle('collapsed');
            collapseButton.textContent = contentDiv.classList.contains('collapsed') ? 'Expand' : 'Collapse';
        });

        messageHeader.appendChild(roleDiv);
        messageHeader.appendChild(timestampDiv);
        messageHeader.appendChild(collapseButton);

        const contentDiv = document.createElement('div');
        contentDiv.className = 'message-content';

        // Handle text content
        if (msg.content && typeof msg.content === 'string') {
            const textDiv = document.createElement('div');
            textDiv.className = 'text-content';
            textDiv.textContent = msg.content;
            contentDiv.appendChild(textDiv);
        }

        // Handle tool calls (now at message level) - ONLY show if tool calls exist
        if (msg.tool_calls && Array.isArray(msg.tool_calls) && msg.tool_calls.length > 0) {
            const toolCallsDiv = document.createElement('div');
            toolCallsDiv.className = 'tool-calls';

            const headerDiv = document.createElement('div');
            headerDiv.className = 'tool-calls-header';
            headerDiv.textContent = `Tool Calls (${msg.tool_calls.length})`;
            toolCallsDiv.appendChild(headerDiv);

            msg.tool_calls.forEach(toolCall => {
                const toolDiv = document.createElement('div');
                toolDiv.className = 'tool-call';

                const nameDiv = document.createElement('div');
                nameDiv.className = 'tool-name';
                nameDiv.textContent = toolCall.name || 'Unknown Tool';
                toolDiv.appendChild(nameDiv);

                if (toolCall.input) {
                    const inputDiv = document.createElement('pre');
                    inputDiv.className = 'tool-input';
                    inputDiv.textContent = JSON.stringify(toolCall.input, null, 2);
                    toolDiv.appendChild(inputDiv);
                }

                toolCallsDiv.appendChild(toolDiv);
            });

            contentDiv.appendChild(toolCallsDiv);
        }

        // If nothing was added to contentDiv, show raw JSON as fallback
        if (contentDiv.children.length === 0) {
            const fallbackDiv = document.createElement('pre');
            fallbackDiv.textContent = JSON.stringify(msg, null, 2);
            contentDiv.appendChild(fallbackDiv);
        }

        messageDiv.appendChild(messageHeader);
        messageDiv.appendChild(contentDiv);
        messagesContainer.appendChild(messageDiv);
    });

    conversationView.appendChild(header);
    conversationView.appendChild(controlsContainer);
    conversationView.appendChild(messagesContainer);

    console.log("Conversation displayed with export button");
}

// Export handler function
function handleExport(format, title, messages, filePath) {
    const conversationData = {
        title: title || 'Conversation Export',
        messages: messages,
        file_path: filePath,
        export_date: new Date().toISOString(),
        message_count: messages.length
    };

    switch (format) {
        case 'markdown':
            exportToMarkdown(conversationData);
            break;
        case 'pdf':
            exportToPDF(conversationData);
            break;
        case 'json':
            exportToJSON(conversationData);
            break;
        case 'text':
            exportToPlainText(conversationData);
            break;
        default:
            console.error('Unknown export format:', format);
    }
}

// Export functions
function exportToMarkdown(conversation) {
    let markdown = `# ${conversation.title || 'Conversation Export'}\n\n`;
    markdown += `**File:** ${conversation.file_path}\n`;
    markdown += `**Messages:** ${conversation.message_count}\n`;
    markdown += `**Exported:** ${new Date(conversation.export_date).toLocaleString()}\n\n`;
    markdown += '---\n\n';

    const messages = conversation.messages || [];
    messages.forEach(msg => {
        const role = msg.role || 'unknown';
        const content = msg.content || '';

        markdown += `## ${role.charAt(0).toUpperCase() + role.slice(1)}\n\n`;

        if (typeof content === 'string') {
            markdown += `${content}\n\n`;
        } else {
            markdown += `${JSON.stringify(content, null, 2)}\n\n`;
        }

        // Add tool calls if present
        if (msg.tool_calls && Array.isArray(msg.tool_calls)) {
            markdown += `### Tool Calls (${msg.tool_calls.length})\n\n`;
            msg.tool_calls.forEach(toolCall => {
                markdown += `**${toolCall.name || 'Unknown Tool'}**\n\n`;
                if (toolCall.input) {
                    markdown += '```\n' + JSON.stringify(toolCall.input, null, 2) + '\n```\n\n';
                }
            });
        }

        markdown += '---\n\n';
    });

    const filename = conversation.file_path.replace(/[\/\\]/g, '_') + '.md';
    downloadFile(markdown, filename, 'text/markdown');
}

async function exportToPDF(conversation) {
    try {
        console.log("Requesting PDF HTML from server...");

        const response = await fetch('/export-pdf', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({
                title: conversation.title,
                messages: conversation.messages,
                file_path: conversation.file_path
            })
        });

        if (!response.ok) {
            throw new Error(`HTTP error! status: ${response.status}`);
        }

        console.log("PDF HTML generated successfully, opening in new window...");

        // Get the HTML content
        const htmlContent = await response.text();

        // Open in new window via blob URL to avoid document.write()
        const blob = new Blob([htmlContent], { type: 'text/html' });
        const blobUrl = URL.createObjectURL(blob);
        const printWindow = window.open(blobUrl, '_blank');
        if (printWindow) {
            printWindow.onload = () => {
                setTimeout(() => URL.revokeObjectURL(blobUrl), 60000);
            };
        } else {
            URL.revokeObjectURL(blobUrl);
            alert('Pop-up blocked. Please allow pop-ups for this site.');
            return;
        }

        console.log("PDF window opened successfully");

    } catch (error) {
        console.error('Error generating PDF:', error);
        alert('Failed to generate PDF: ' + error.message);
    }
}

function exportToJSON(conversation) {
    const jsonData = {
        metadata: {
            title: conversation.title,
            file_path: conversation.file_path,
            export_date: conversation.export_date,
            message_count: conversation.message_count,
            version: '3.1.0'
        },
        messages: conversation.messages || []
    };

    const filename = conversation.file_path.replace(/[\/\\]/g, '_') + '.json';
    downloadFile(JSON.stringify(jsonData, null, 2), filename, 'application/json');
}

function exportToPlainText(conversation) {
    // M10: Guard against null/undefined title before calling .length
    const titleText = conversation.title || 'Conversation Export';
    let text = `${titleText}\n`;
    text += `${'='.repeat(titleText.length)}\n\n`;
    text += `File: ${conversation.file_path}\n`;
    text += `Messages: ${conversation.message_count}\n`;
    text += `Exported: ${new Date(conversation.export_date).toLocaleString()}\n`;
    text += `${'='.repeat(50)}\n\n`;

    const messages = conversation.messages || [];
    messages.forEach((msg, index) => {
        const role = msg.role || 'unknown';
        const content = msg.content || '';

        text += `[${role.toUpperCase()}] - Message ${index + 1}\n`;
        text += `${'-'.repeat(30)}\n`;

        if (typeof content === 'string') {
            text += `${content}\n\n`;
        } else {
            text += `${JSON.stringify(content, null, 2)}\n\n`;
        }

        // Add tool calls if present
        if (msg.tool_calls && Array.isArray(msg.tool_calls)) {
            text += `Tool Calls (${msg.tool_calls.length}):\n`;
            msg.tool_calls.forEach(toolCall => {
                text += `  - ${toolCall.name || 'Unknown Tool'}\n`;
                if (toolCall.input) {
                    text += `    Input: ${JSON.stringify(toolCall.input, null, 2)}\n`;
                }
            });
            text += `\n`;
        }

        text += `${'='.repeat(50)}\n\n`;
    });

    const filename = conversation.file_path.replace(/[\/\\]/g, '_') + '.txt';
    downloadFile(text, filename, 'text/plain');
}

function downloadFile(content, filename, mimeType) {
    const blob = new Blob([content], { type: mimeType });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
    console.log("Downloaded:", filename);
}

// Settings functions
function loadSettings() {
    // Try to load API key from session storage first
    apiKey = sessionStorage.getItem('claude_api_key') || localStorage.getItem('claude_api_key') || '';

    if (apiKey) {
        const storageType = sessionStorage.getItem('claude_api_key') ? 'session' : 'local';
        if (apiKeyStorageSelect) {
            apiKeyStorageSelect.value = storageType;
        }
    }

    if (apiKeyInput) {
        apiKeyInput.value = apiKey;
    }

    console.log("Settings loaded, API key present:", !!apiKey);
}

function openSettings() {
    if (settingsModal) {
        settingsModal.style.display = 'block';
        if (apiKeyInput) {
            apiKeyInput.value = apiKey;
        }
    }
}

function closeSettings() {
    if (settingsModal) {
        settingsModal.style.display = 'none';
    }
}

function saveSettings() {
    if (apiKeyInput) {
        apiKey = apiKeyInput.value.trim();
        const storageType = apiKeyStorageSelect ? apiKeyStorageSelect.value : 'session';

        // Clear existing storage
        sessionStorage.removeItem('claude_api_key');
        localStorage.removeItem('claude_api_key');

        // Save to selected storage
        if (apiKey) {
            if (storageType === 'session') {
                sessionStorage.setItem('claude_api_key', apiKey);
            } else {
                localStorage.setItem('claude_api_key', apiKey);
            }
        }

        console.log("Settings saved, storage type:", storageType);
    }

    closeSettings();
}

// Summary generation function
async function generateSummary(title, messages, filePath) {
    // Check if API key is set, if not open settings
    if (!apiKey) {
        // Create a more user-friendly prompt
        const summaryContainer = document.createElement('div');
        summaryContainer.className = 'summary-container';
        summaryContainer.id = 'conversation-summary';

        summaryContainer.innerHTML = `
            <div class="summary-header">
                <h3 class="summary-title">📝 Generate Conversation Summary</h3>
                <button class="close-summary" onclick="removeExistingSummary()">×</button>
            </div>
            <div class="summary-content" style="text-align: center; padding: 20px;">
                <p><strong>API Key Required</strong></p>
                <p>To generate AI-powered summaries, you need to set your Anthropic API key.</p>
                <button class="save-btn" onclick="openSettings()" style="margin-top: 10px;">
                    Open Settings to Add API Key
                </button>
            </div>
        `;

        // Insert at the beginning of conversation view
        if (conversationView && conversationView.firstChild) {
            conversationView.insertBefore(summaryContainer, conversationView.firstChild);
        }
        return;
    }

    // Remove any existing summary
    removeExistingSummary();

    // Create summary container
    const summaryContainer = document.createElement('div');
    summaryContainer.className = 'summary-container';
    summaryContainer.id = 'conversation-summary';

    summaryContainer.innerHTML = `
        <div class="summary-header">
            <h3 class="summary-title">📝 Conversation Summary</h3>
            <div class="summary-controls">
                <button class="copy-summary" onclick="copySummaryToClipboard()" title="Copy summary to clipboard">📋</button>
                <button class="close-summary" onclick="removeExistingSummary()">×</button>
            </div>
        </div>
        <div class="summary-input-container">
            <div class="summary-input-header">
                <label for="custom-instructions">Custom Instructions (Optional)</label>
                <small>Add specific focus areas or questions for this summary</small>
            </div>
            <textarea
                id="custom-instructions"
                class="custom-instructions"
                placeholder="e.g., Focus on code changes and technical decisions, or Highlight any security concerns mentioned..."
                rows="3"
            ></textarea>
            <div class="summary-input-actions">
                <button class="generate-btn" onclick="startSummaryGeneration()">Generate Summary</button>
            </div>
        </div>
        <div class="summary-loading" style="display: none;">Generating summary...</div>
    `;

    // Insert at the beginning of conversation view
    if (conversationView && conversationView.firstChild) {
        conversationView.insertBefore(summaryContainer, conversationView.firstChild);
    }

    // Store data for when user clicks generate
    window.currentSummaryData = {
        title: title,
        messages: messages,
        filePath: filePath
    };
}

async function startSummaryGeneration() {
    if (!apiKey) {
        showSummaryError('API key required. Please set your Anthropic API key in settings.');
        return;
    }

    const summaryContainer = document.getElementById('conversation-summary');
    const customInstructions = document.getElementById('custom-instructions').value.trim();
    const loadingDiv = summaryContainer.querySelector('.summary-loading');
    const inputContainer = summaryContainer.querySelector('.summary-input-container');
    const generateBtn = summaryContainer.querySelector('.generate-btn');

    // Show loading state
    inputContainer.style.display = 'none';
    loadingDiv.style.display = 'block';
    generateBtn.disabled = true;
    generateBtn.textContent = 'Generating...';

    try {
        console.log("Generating summary with Claude API...");

        // Prepare conversation text for summarization
        const conversationText = window.currentSummaryData.messages.map(msg => {
            const role = msg.role || 'unknown';
            const content = msg.content || '';
            return `${role.toUpperCase()}: ${content}`;
        }).join('\n\n');

        const response = await fetch('/generate-summary', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({
                title: window.currentSummaryData.title,
                conversation: conversationText,
                file_path: window.currentSummaryData.filePath,
                api_key: apiKey,
                custom_instructions: customInstructions
            })
        });

        if (!response.ok) {
            const errorData = await response.json();
            throw new Error(errorData.error || 'Failed to generate summary');
        }

        const result = await response.json();

        if (result.summary) {
            currentSummary = result.summary;
            showSummary(result.summary);
        } else {
            throw new Error('No summary received');
        }

    } catch (error) {
        console.error('Error generating summary:', error);
        showSummaryError('Failed to generate summary: ' + error.message);

        // Reset UI to show input again
        inputContainer.style.display = 'block';
        loadingDiv.style.display = 'none';
        generateBtn.disabled = false;
        generateBtn.textContent = 'Generate Summary';
    }
}

function showSummary(summary) {
    const summaryContainer = document.getElementById('conversation-summary');
    if (summaryContainer) {
        summaryContainer.innerHTML = `
            <div class="summary-header">
                <h3 class="summary-title">📝 Conversation Summary</h3>
                <div class="summary-controls">
                    <button class="copy-summary" onclick="copySummaryToClipboard()" title="Copy summary to clipboard">📋</button>
                    <button class="close-summary" onclick="removeExistingSummary()">×</button>
                </div>
            </div>
            <div class="summary-content">${escapeHTML(summary)}</div>
        `;
    }
}

function showSummaryError(error) {
    const summaryContainer = document.getElementById('conversation-summary');
    if (summaryContainer) {
        summaryContainer.innerHTML = `
            <div class="summary-header">
                <h3 class="summary-title">📝 Conversation Summary</h3>
                <div class="summary-controls">
                    <button class="copy-summary" onclick="copySummaryToClipboard()" title="Copy summary to clipboard">📋</button>
                    <button class="close-summary" onclick="removeExistingSummary()">×</button>
                </div>
            </div>
            <div class="summary-error">
                <strong>Error:</strong> ${escapeHTML(error)}
            </div>
        `;
    }
}

function removeExistingSummary() {
    const summaryContainer = document.getElementById('conversation-summary');
    if (summaryContainer) {
        summaryContainer.remove();
    }
    currentSummary = null;
}

function copySummaryToClipboard() {
    const summaryContainer = document.getElementById('conversation-summary');
    if (!summaryContainer) {
        console.error('Summary container not found');
        return;
    }

    // Find the summary content
    const summaryContent = summaryContainer.querySelector('.summary-content, .summary-error, .summary-loading');
    if (!summaryContent) {
        console.error('Summary content not found');
        return;
    }

    // Get the text content
    const textToCopy = summaryContent.textContent || summaryContent.innerText;

    // Use the modern clipboard API
    if (navigator.clipboard && window.isSecureContext) {
        navigator.clipboard.writeText(textToCopy).then(() => {
            // Show feedback
            showCopyFeedback(true);
        }).catch(err => {
            console.error('Failed to copy text: ', err);
            // Fallback method
            fallbackCopyToClipboard(textToCopy);
        });
    } else {
        // Fallback for older browsers
        fallbackCopyToClipboard(textToCopy);
    }
}

function fallbackCopyToClipboard(text) {
    const textArea = document.createElement('textarea');
    textArea.value = text;

    // Make the textarea invisible
    textArea.style.position = 'fixed';
    textArea.style.left = '-999999px';
    textArea.style.top = '-999999px';

    document.body.appendChild(textArea);
    textArea.focus();
    textArea.select();

    try {
        const successful = document.execCommand('copy');
        if (successful) {
            showCopyFeedback(true);
        } else {
            showCopyFeedback(false);
        }
    } catch (err) {
        console.error('Fallback: Oops, unable to copy', err);
        showCopyFeedback(false);
    }

    document.body.removeChild(textArea);
}

function showCopyFeedback(success) {
    const copyButton = document.querySelector('.copy-summary');
    if (!copyButton) return;

    const originalText = copyButton.textContent;
    copyButton.textContent = success ? '✅' : '❌';
    copyButton.style.opacity = '0.8';

    setTimeout(() => {
        copyButton.textContent = originalText;
        copyButton.style.opacity = '1';
    }, 2000);
}

function showLandingPage() {
    if (conversationView) {
        conversationView.innerHTML = `
            <div class="initial-message">
                <h2>Welcome to Claude Code Chat Log Viewer</h2>
                <p><strong>🔍 Smart Search & Navigation:</strong> Use the search box to instantly identify chats with specific keywords. Filter by date for quick access to conversations from any timeframe.</p>
                <p><strong>🤖 AI-Powered Summaries:</strong> Add your Anthropic API key in settings to generate real-time detailed summaries of your conversation threads. Get intelligent analysis of main topics, decisions, and action items.</p>
                <p><strong>🔄 Real-Time Sync:</strong> Press the refresh button to sync with your latest Claude Code chats in real-time. Stay up-to-date with all your conversations automatically.</p>
                <p><strong>📥 Export Options:</strong> Export conversations in multiple formats including Markdown, PDF, JSON, and plain text for documentation and sharing.</p>
                <p><strong>⚙️ Customizable View:</strong> Toggle between full and compact views to focus on dialogue or technical details as needed.</p>
                <p><strong>Select a conversation from the sidebar to get started!</strong></p>
            </div>
        `;
    }

    // Clear any selection in the conversation list
    const selectedItems = document.querySelectorAll('.conversation-item.selected');
    selectedItems.forEach(item => item.classList.remove('selected'));
}

console.log("App script loaded successfully");