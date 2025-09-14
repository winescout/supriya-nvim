# Claude Assistant Guidelines

Codebase and user instructions are shown below. Be sure to adhere to these instructions. IMPORTANT: These instructions OVERRIDE any default behavior and you MUST follow them exactly as written.

# important-instruction-reminders
Do what has been asked; nothing more, nothing less.
Follow existing architectural patterns and maintain structured organization.
Create new files when they follow established patterns (like plugin modules).

# 🎯 PROJECT GOALS

**supriya-nvim**: Neovim plugin for enhanced [supriya](https://github.com/josiah-wolf-oberholtzer/supriya) development experience.

## Primary Objectives:
1. **LSP Type Support**: Setup guide for supriya's built-in MyPy plugin
2. **REPL Integration**: Send code to IPython/Python with supriya preloaded
3. **Server Management**: Start/stop SuperCollider server from within nvim
4. **Code Templates**: Quick insertion of common supriya patterns

## 🏗️ ARCHITECTURE: Pure Lua Plugin

**CRITICAL DECISION**: We use a **pure Lua architecture** for simplicity:

### Lua Components (`lua/supriya/`):
- **Plugin Setup**: Main nvim plugin initialization (`init.lua`)
- **Python Detection**: Auto-detect venv, conda, poetry, etc. (`python.lua`)
- **REPL Integration**: Start terminals and send code to Python/IPython
- **Templates**: Built-in code templates for common patterns
- **Commands**: All Vim commands and keymaps

**Key Principles:**
- **Pure Lua**: No separate Python package needed - call Python directly
- **Environment Aware**: Automatically detects and uses active Python environment
- **Minimal Dependencies**: Only requires nvim + supriya in Python environment
- **Progressive Enhancement**: IPython preferred but regular Python works too
- **User-Friendly Setup**: Single plugin installation, automatic Python detection

## 📋 TESTING STRATEGY

**Lua Components:**
```lua
-- Test plugin setup and commands
describe("supriya setup", function()
  it("should register commands", function()
    -- Test that all commands exist
    assert(vim.api.nvim_get_commands()["SupriyaStatus"])
  end)

  it("should detect python environment", function()
    local python = require("supriya.python")
    assert(python.get_python_executable())
  end)
end)
```

**Integration Testing:**
```bash
# Test the full workflow
nvim --headless -c "lua require('supriya').setup()" -c "SupriyaStatus" -c "q"
```

## 🛠️ DEVELOPMENT WORKFLOW

**When implementing new functionality:**

1. **Test Python detection** - Ensure venv/conda detection works
2. **Test REPL startup** - Verify Python + supriya loading
3. **Test code sending** - Send snippets to REPL
4. **Test templates** - Verify template insertion works
5. **Test end-to-end** - Full workflow from nvim to working code

**File Organization:**
```
supriya-nvim/
├── lua/supriya/           # Pure Lua plugin
│   ├── init.lua           # Main setup and commands
│   └── python.lua         # Python environment detection
├── plugin/supriya.vim     # Plugin initialization
└── README.md              # User documentation
```