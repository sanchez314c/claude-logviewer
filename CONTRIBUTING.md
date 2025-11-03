# Contributing Guidelines

## How to Contribute

### Reporting Issues
- Check existing issues first to avoid duplicates
- Use clear, descriptive titles
- Provide detailed reproduction steps
- Include system information (macOS version, Python version)
- Add screenshots if applicable

### Submitting Changes
1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature-name`
3. Make your changes with clear commit messages
4. Test your changes thoroughly
5. Submit a pull request with detailed description

## Code Style

### Python Code
- Follow PEP 8 style guidelines
- Use snake_case for variables and functions
- Use descriptive variable names
- Add docstrings for functions and classes
- Include type hints where appropriate

### JavaScript Code
- Use camelCase for variables and functions
- Use meaningful variable and function names
- Add JSDoc comments for functions
- Use modern ES6+ features when appropriate
- Handle errors gracefully

### HTML/CSS
- Use semantic HTML5 elements
- Follow BEM methodology for CSS classes
- Keep CSS organized and commented
- Ensure responsive design principles
- Use accessibility best practices

## Documentation
- Update documentation for any new features
- Keep README.md current with installation instructions
- Add inline comments for complex code
- Update CHANGELOG.md for user-facing changes

## Testing

### Before Submitting
- Test the web interface thoroughly
- Verify service management functionality
- Test on different macOS versions if possible
- Check for any regressions

### Manual Testing Checklist
- [ ] Service starts and stops correctly
- [ ] Web interface loads properly
- [ ] Conversation data displays correctly
- [ ] Search functionality works
- [ ] Export feature functions
- [ ] Responsive design on different screen sizes

## Project Structure

```
cc-logviewer/
├── src/                    # Source code
│   ├── server-daemon.py   # Main server daemon
│   ├── app.js             # Frontend JavaScript
│   ├── index.html         # Main web interface
│   └── styles.css         # Styling
├── scripts/               # Utility scripts
├── docs/                  # Documentation
├── tests/                 # Test files
└── config/                # Configuration files
```

## Development Workflow

### Setting Up Development Environment
1. Clone the repository
2. Copy to development directory: `cp -r cc-logviewer ~/.claude/`
3. Run the server manually: `python3 src/backend/server-daemon.py`
4. Open browser to: `http://localhost:8001`

### Making Changes
1. Make changes to source code
2. Test manually by restarting the service
3. Verify functionality works as expected
4. Update documentation if needed

### Service Management During Development
```bash
# Stop the service to test changes
bash src/shared/service_manager.sh stop

# Run manually for testing
python3 src/backend/server-daemon.py

# Restart service after testing
bash src/shared/service_manager.sh start
```

## Branching Strategy
- `main`: Stable, production-ready code
- `develop`: Integration branch for new features
- `feature/*`: Individual feature branches
- `bugfix/*`: Bug fix branches

## Commit Message Format
```
type(scope): brief description

Detailed explanation of changes, if needed.

Fixes: #issue-number
```

### Types
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (no functional changes)
- `refactor`: Code refactoring
- `test`: Test additions or changes
- `chore`: Maintenance tasks

### Examples
- `feat(ui): add conversation bookmarking`
- `fix(server): handle malformed JSON gracefully`
- `docs(readme): update installation instructions`

## Pull Request Process

### Before Submitting PR
- Ensure your code follows project style guidelines
- Test all functionality manually
- Update relevant documentation
- Add yourself to contributors list if you'd like

### PR Template
```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update

## Testing
- [ ] Tested manually
- [ ] Service management verified
- [ ] Web interface functional

## Checklist
- [ ] Code follows style guidelines
- [ ] Self-review completed
- [ ] Documentation updated
- [ ] No breaking changes
```

## Code Review Guidelines
- Review for functionality, style, and documentation
- Provide constructive feedback
- Test changes if possible
- Ensure no regressions introduced

## Community Guidelines
- Be respectful and constructive
- Help others learn and improve
- Focus on what is best for the community
- Show empathy towards other community members

## Getting Help
- Check existing documentation first
- Search issues for similar problems
- Ask questions in GitHub Discussions
- Contact maintainers if needed

---

Thank you for contributing to the Claude Code Log Viewer! Your contributions help make this project better for everyone.