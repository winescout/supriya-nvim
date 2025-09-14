# supriya-nvim

Neovim plugin for enhanced [supriya](https://github.com/josiah-wolf-oberholtzer/supriya) development experience.

## Features

- **LSP Type Support**: Easy setup guide for supriya's built-in MyPy plugin
- **REPL Integration**: Send code to IPython/Jupyter with supriya preloaded
- **Server Management**: Start/stop SuperCollider server from within nvim
- **Code Templates**: Quick insertion of common supriya patterns

## Installation

### 1. Install the nvim plugin

**Using lazy.nvim:**
```lua
{
  "your-username/supriya-nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  config = function()
    require("supriya").setup()
  end
}
```

**Custom Configuration:**
```lua
{
  "your-username/supriya-nvim",
  config = function()
    require("supriya").setup({
      -- REPL settings
      repl = {
        auto_start = false,           -- Auto-start REPL when plugin loads
        ipython_cmd = "ipython",      -- Command to use for IPython
      },

      -- Server settings
      server = {
        auto_boot = false,            -- Auto-boot SuperCollider server
        port = 57110,                 -- Server port
      },

      -- Customize keymaps (set to false to disable)
      keymaps = {
        send_line = "<leader>sl",     -- Send current line
        send_selection = "<leader>ss", -- Send visual selection
        send_block = "<leader>sb",    -- Send current block
        send_buffer = "<leader>sB",   -- Send entire buffer
        boot_server = "<leader>cb",   -- Boot server
        quit_server = "<leader>cq",   -- Quit server
        insert_synthdef = "<leader>st", -- Insert synthdef template
      }
    })
  end
}
```

**Disable default keymaps:**
```lua
require("supriya").setup({
  keymaps = false  -- Disable all default keymaps
})
```

### 2. Install supriya

**Using a virtual environment (recommended):**
```bash
# Create and activate venv
python -m venv supriya-env
source supriya-env/bin/activate  # On Windows: supriya-env\Scripts\activate

# Install supriya
pip install supriya
```

**Or install globally:**
```bash
pip install supriya
```

### 3. Configure LSP Type Support

Supriya includes a built-in MyPy plugin! Just add to your `mypy.ini`:

```ini
[mypy]
plugins = supriya.ext.mypy
ignore_missing_imports = true
```

**That's it!** Your LSP will now recognize `SinOsc.ar()` and other UGen methods.

## Quick Start Guide

1. **Open a Python file** and start the REPL:
   ```vim
   :SupriyaStartREPL
   ```

2. **Insert a synthdef template**:
   ```vim
   :SupriyaTemplate synthdef
   ```

3. **Send the synthdef to REPL** (cursor anywhere in the function):
   ```vim
   :SupriyaSendBlock    " or press <leader>sb
   ```

4. **Check your code with MyPy**:
   ```vim
   :SupriyaCheckMyPy    " Shows results in quickfix window
   ```

## Usage Examples

```python
from supriya.ugens import SinOsc

# LSP now provides proper autocomplete and type checking!
sine = SinOsc.ar(frequency=440)  # ✅ No more "Cannot access attribute 'ar'" errors

# Example synthdef that you can send with :SupriyaSendBlock
@synthdef()
def my_synth(frequency=440, amplitude=0.1):
    sine = SinOsc.ar(frequency=frequency) * amplitude
    Out.ar(bus=0, source=[sine] * 2)
```

## Commands

### REPL & Development
- `:SupriyaStartREPL` - Start Python REPL with supriya loaded
- `:SupriyaSendLine` - Send current line to REPL
- `:SupriyaSendSelection` - Send visual selection to REPL
- `:SupriyaSendBlock` - Send current Python block (function, class, etc.) to REPL
- `:SupriyaSendBuffer` - Send entire buffer to REPL
- `:SupriyaTemplate <name>` - Insert code template (`synthdef`, `server`, `filter`, `drum`, `import`)

### MyPy Integration
- `:SupriyaInstallMyPy` - Install MyPy in current Python environment
- `:SupriyaSetupMyPy` - Create/update mypy.ini with supriya plugin
- `:SupriyaCheckMyPy [file]` - Run MyPy on current file or specified file

### Server & Status
- `:SupriyaStatus` - Show Python environment, supriya, and MyPy status
- `:SupriyaBoot` - Start SuperCollider server
- `:SupriyaQuit` - Stop SuperCollider server

## Virtual Environment Support

The plugin automatically detects your Python environment:

- **Virtual environments** (venv, virtualenv)
- **Conda environments**
- **Poetry environments**
- **Pipenv environments**
- **System Python** (fallback)

Use `:SupriyaStatus` to check which Python environment is detected and whether supriya is available.

## Default Keymaps

- `<leader>sl` - Send current line to REPL
- `<leader>ss` - Send visual selection to REPL
- `<leader>sb` - Send current block (function/class) to REPL
- `<leader>sB` - Send entire buffer to REPL
- `<leader>cb` - Boot SuperCollider server
- `<leader>cq` - Quit SuperCollider server
- `<leader>st` - Insert synthdef template

Keymaps can be disabled or customized in the setup configuration.

**Custom Keymaps Example:**
```lua
-- Disable default keymaps and set your own
require("supriya").setup({ keymaps = false })

-- Set custom keymaps
vim.keymap.set("n", "<F5>", ":SupriyaStartREPL<CR>", { desc = "Start Supriya REPL" })
vim.keymap.set("n", "<F6>", ":SupriyaSendBlock<CR>", { desc = "Send block to REPL" })
vim.keymap.set("v", "<F6>", ":SupriyaSendSelection<CR>", { desc = "Send selection to REPL" })
vim.keymap.set("n", "<F7>", ":SupriyaCheckMyPy<CR>", { desc = "Check with MyPy" })

-- Or use which-key for organized mappings
local wk = require("which-key")
wk.register({
  s = {
    name = "Supriya",
    r = { ":SupriyaStartREPL<CR>", "Start REPL" },
    l = { ":SupriyaSendLine<CR>", "Send Line" },
    b = { ":SupriyaSendBlock<CR>", "Send Block" },
    s = { ":SupriyaStatus<CR>", "Show Status" },
    t = { ":SupriyaTemplate synthdef<CR>", "Insert Synthdef" },
  }
}, { prefix = "<leader>" })
```

## Requirements

- Neovim >= 0.8
- Python >= 3.8 with supriya installed
- mypy (optional, for LSP type support)
- ipython (optional, for enhanced REPL experience)