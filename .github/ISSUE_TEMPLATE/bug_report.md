---
name: Bug report
about: Create a report to help us improve
title: '[BUG] '
labels: bug
assignees: ''

---

## Bug Description
Clear and concise description of what the bug is.

## To Reproduce
Steps to reproduce the behavior:
1. Go to '...'
2. Click on '....'
3. Scroll down to '....'
4. See error

## Expected Behavior
A clear and concise description of what you expected to happen.

## Actual Behavior
What actually happened instead.

## Screenshots
If applicable, add screenshots to help explain your problem.

## Environment

### System Information
- **OS**: [e.g., macOS 13.0, macOS 14.0]
- **Python Version**: [e.g., Python 3.8, Python 3.9]
- **Browser**: [e.g., Chrome 118, Safari 16, Firefox 117]

### Application Information
- **Claude Code Log Viewer Version**: [e.g., 3.0.0]
- **Installation Method**: [e.g., ./install.sh, manual]
- **Service Status**: [e.g., Running, Stopped, Error]

## Additional Context
Add any other context about the problem here.

## Service Status
Please provide the output of:
```bash
bash src/shared/service_manager.sh status
```

## Logs
Please provide relevant log output:
```bash
tail -50 logs/stderr.log
```

## Browser Console Errors
If the issue is with the web interface, please provide any browser console errors:
1. Open Developer Tools (F12 or Cmd+Option+I)
2. Go to Console tab
3. Reproduce the issue
4. Copy any error messages here

## Troubleshooting Steps Taken
What have you already tried to fix this issue?

- [ ] Restarted the service
- [ ] Checked service logs
- [ ] Tried different browser
- [ ] Cleared browser cache
- [ ] Checked file permissions

## Additional Information
Add any other information about the problem that might be helpful.