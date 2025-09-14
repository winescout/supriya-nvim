-- supriya-nvim: Neovim plugin for enhanced supriya development
-- Main plugin setup and configuration

local M = {}

-- Default configuration
local default_config = {
  -- REPL settings
  repl = {
    auto_start = false,
    ipython_cmd = "ipython",
  },

  -- Server settings
  server = {
    auto_boot = false,
    port = 57110,
  },

  -- Keymaps (set to false to disable)
  keymaps = {
    send_line = "<leader>sl",
    send_selection = "<leader>ss",
    send_block = "<leader>sb",
    send_buffer = "<leader>sB",
    boot_server = "<leader>cb",
    quit_server = "<leader>cq",
    insert_synthdef = "<leader>st",
  }
}

-- Plugin state
local state = {
  repl_job_id = nil,
  server_running = false,
  config = {},
}

-- Setup function
function M.setup(user_config)
  -- Merge user config with defaults
  state.config = vim.tbl_deep_extend("force", default_config, user_config or {})

  -- Set up commands
  M.setup_commands()

  -- Set up keymaps if enabled
  if state.config.keymaps and state.config.keymaps ~= false then
    M.setup_keymaps()
  end

  -- Auto-start REPL if configured
  if state.config.repl.auto_start then
    M.start_repl()
  end
end

-- Set up Vim commands
function M.setup_commands()
  vim.api.nvim_create_user_command("SupriyaStartREPL", M.start_repl, {})
  vim.api.nvim_create_user_command("SupriyaSendLine", M.send_current_line, {})
  vim.api.nvim_create_user_command("SupriyaSendSelection", M.send_selection, { range = true })
  vim.api.nvim_create_user_command("SupriyaSendBlock", M.send_current_block, {})
  vim.api.nvim_create_user_command("SupriyaSendBuffer", M.send_buffer, {})
  vim.api.nvim_create_user_command("SupriyaBoot", M.boot_server, {})
  vim.api.nvim_create_user_command("SupriyaQuit", M.quit_server, {})
  vim.api.nvim_create_user_command("SupriyaStatus", M.show_status, {})
  vim.api.nvim_create_user_command("SupriyaTemplate", M.insert_template, {
    nargs = 1,
    complete = function()
      return { "synthdef", "server", "filter", "drum", "import" }
    end
  })

  -- MyPy integration commands
  vim.api.nvim_create_user_command("SupriyaInstallMyPy", M.install_mypy, {})
  vim.api.nvim_create_user_command("SupriyaSetupMyPy", M.setup_mypy_config, {})
  vim.api.nvim_create_user_command("SupriyaCheckMyPy", function(opts)
    M.run_mypy(opts.args ~= "" and opts.args or nil)
  end, { nargs = "?" })
  vim.api.nvim_create_user_command("SupriyaGenerateStubs", M.generate_stubs, {})
end

-- Set up keymaps
function M.setup_keymaps()
  local keymaps = state.config.keymaps

  if keymaps.send_line then
    vim.keymap.set("n", keymaps.send_line, M.send_current_line, { desc = "Send current line to REPL" })
  end

  if keymaps.send_selection then
    vim.keymap.set("v", keymaps.send_selection, M.send_selection, { desc = "Send selection to REPL" })
  end

  if keymaps.send_block then
    vim.keymap.set("n", keymaps.send_block, M.send_current_block, { desc = "Send current block to REPL" })
  end

  if keymaps.send_buffer then
    vim.keymap.set("n", keymaps.send_buffer, M.send_buffer, { desc = "Send buffer to REPL" })
  end

  if keymaps.boot_server then
    vim.keymap.set("n", keymaps.boot_server, M.boot_server, { desc = "Boot SuperCollider server" })
  end

  if keymaps.quit_server then
    vim.keymap.set("n", keymaps.quit_server, M.quit_server, { desc = "Quit SuperCollider server" })
  end

  if keymaps.insert_synthdef then
    vim.keymap.set("n", keymaps.insert_synthdef, function() M.insert_template("synthdef") end, { desc = "Insert synthdef template" })
  end
end

-- Start REPL using detected Python environment
function M.start_repl()
  local python = require("supriya.python")
  python.start_repl()
end

-- Send current line to REPL
function M.send_current_line()
  local line = vim.api.nvim_get_current_line()
  M.send_to_repl(line)
end

-- Send visual selection to REPL
function M.send_selection()
  -- Get visual selection
  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")
  local lines = vim.api.nvim_buf_get_lines(0, start_pos[2]-1, end_pos[2], false)

  local code = table.concat(lines, "\n")
  M.send_to_repl(code)
end

-- Send current Python block to REPL (function, class, etc.)
function M.send_current_block()
  local current_line = vim.api.nvim_win_get_cursor(0)[1] - 1
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)

  -- Find the start of the current block
  local block_start = current_line
  local current_indent = nil

  -- First, find the current indentation level or block definition
  for i = current_line, 0, -1 do
    local line = lines[i + 1] or ""

    -- Skip empty lines
    if line:match("^%s*$") then
      goto continue
    end

    -- Check for function/class/decorator definitions
    if line:match("^%s*@") or line:match("^%s*def%s") or line:match("^%s*class%s") then
      block_start = i
      current_indent = line:match("^(%s*)")
      break
    end

    -- If we haven't found a definition, use indentation to find block start
    if current_indent == nil then
      current_indent = line:match("^(%s*)")
      if current_indent == "" then
        -- Top-level line, this might be our block start
        block_start = i
        break
      end
    else
      local line_indent = line:match("^(%s*)")
      if #line_indent < #current_indent then
        -- Found a line with less indentation, previous line was block start
        break
      elseif #line_indent == #current_indent then
        -- Same indentation level, this might be our block start
        block_start = i
      end
    end

    ::continue::
  end

  -- Find the end of the current block
  local block_end = current_line
  if current_indent == nil then
    current_indent = (lines[block_start + 1] or ""):match("^(%s*)")
  end

  for i = block_start + 1, #lines - 1 do
    local line = lines[i + 1] or ""

    -- Skip empty lines
    if line:match("^%s*$") then
      block_end = i
      goto continue_end
    end

    local line_indent = line:match("^(%s*)")

    -- If we find a line with equal or less indentation, we've reached the end
    if #line_indent <= #current_indent and current_indent ~= "" then
      break
    end

    block_end = i
    ::continue_end::
  end

  -- Extract the block
  local block_lines = {}
  for i = block_start, block_end do
    table.insert(block_lines, lines[i + 1] or "")
  end

  -- Remove trailing empty lines
  while #block_lines > 0 and block_lines[#block_lines]:match("^%s*$") do
    table.remove(block_lines, #block_lines)
  end

  if #block_lines == 0 then
    vim.notify("No block found to send", vim.log.levels.WARN)
    return
  end

  local code = table.concat(block_lines, "\n")
  M.send_to_repl(code)

  -- Highlight the sent block briefly
  local ns_id = vim.api.nvim_create_namespace("supriya_block_highlight")
  vim.api.nvim_buf_clear_namespace(0, ns_id, 0, -1)
  for i = block_start, block_end do
    vim.api.nvim_buf_add_highlight(0, ns_id, "Visual", i, 0, -1)
  end

  -- Clear highlight after a short delay
  vim.defer_fn(function()
    vim.api.nvim_buf_clear_namespace(0, ns_id, 0, -1)
  end, 500)
end

-- Send entire buffer to REPL
function M.send_buffer()
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local code = table.concat(lines, "\n")
  M.send_to_repl(code)
end

-- Send code to REPL
function M.send_to_repl(code)
  local python = require("supriya.python")
  if python.send_to_terminal(code) then
    vim.notify("Sent to REPL: " .. (string.len(code) > 50 and string.sub(code, 1, 47) .. "..." or code))
  end
end

-- Boot SuperCollider server (placeholder)
function M.boot_server()
  -- TODO: Implement server booting
  print("🔊 Booting SuperCollider server...")
  state.server_running = true
end

-- Quit SuperCollider server (placeholder)
function M.quit_server()
  -- TODO: Implement server quitting
  print("🔇 Quitting SuperCollider server...")
  state.server_running = false
end

-- Show status information
function M.show_status()
  local python = require("supriya.python")

  print("🎵 Supriya-nvim Status")
  print("=====================")
  print(python.get_python_info())

  local supriya_ok, msg = python.check_supriya_available()
  if supriya_ok then
    print("✅ Supriya: Available at " .. msg)
  else
    print("❌ Supriya: " .. msg)
    print("   Install with: pip install supriya")
  end

  local mypy_ok, mypy_msg = python.check_mypy_available()
  if mypy_ok then
    print("✅ MyPy: " .. mypy_msg)
  else
    print("❌ MyPy: " .. mypy_msg)
    print("   Install with: :SupriyaInstallMyPy")
  end

  -- Check for mypy.ini
  if vim.fn.filereadable("mypy.ini") == 1 then
    local content = vim.fn.readfile("mypy.ini")
    local has_supriya = false
    for _, line in ipairs(content) do
      if string.match(line, "supriya%.ext%.mypy") then
        has_supriya = true
        break
      end
    end
    if has_supriya then
      print("✅ MyPy config: Configured with supriya plugin")
    else
      print("⚠️  MyPy config: Missing supriya plugin")
      print("   Setup with: :SupriyaSetupMyPy")
    end
  else
    print("❌ MyPy config: No mypy.ini found")
    print("   Setup with: :SupriyaSetupMyPy")
  end

  print("Server: " .. (state.server_running and "Running" or "Stopped"))
  print("REPL: " .. (state.repl_job_id and "Active" or "Inactive"))
end

-- MyPy integration functions
function M.install_mypy()
  local python = require("supriya.python")
  python.install_mypy()
end

function M.setup_mypy_config()
  local python = require("supriya.python")
  python.setup_mypy_config()
end

function M.run_mypy(target)
  local python = require("supriya.python")
  python.run_mypy(target)
end

function M.generate_stubs()
  local python = require("supriya.python")
  python.generate_stubs()
end

-- Insert code template
function M.insert_template(template_type)
  local templates = {
    synthdef = {
      "@synthdef()",
      "def my_synth(frequency=440, amplitude=0.1, gate=1):",
      '    """A simple synthesizer."""',
      "    sine = SinOsc.ar(frequency=frequency) * amplitude",
      "    envelope = EnvGen.kr(envelope=Envelope.adsr(), gate=gate, done_action=2)",
      "    Out.ar(bus=0, source=[sine * envelope] * 2)",
    },
    server = {
      "# SuperCollider server setup",
      "import supriya",
      "",
      "# Boot server",
      "server = supriya.Server().boot()",
      "",
      "# Create and play a synth",
      "sine = SinOsc.ar(frequency=440) * 0.1",
      "Out.ar(bus=0, source=[sine] * 2)",
    },
    filter = {
      "@synthdef()",
      "def filtered_synth(frequency=440, cutoff=1000, resonance=0.1):",
      '    """A filtered synthesizer."""',
      "    saw = Saw.ar(frequency=frequency)",
      "    filtered = LPF.ar(source=saw, frequency=cutoff, resonance=resonance)",
      "    envelope = EnvGen.kr(envelope=Envelope.perc(), done_action=2)",
      "    Out.ar(bus=0, source=[filtered * envelope] * 2)",
    },
    drum = {
      "@synthdef()",
      "def kick_drum(frequency=60, decay=0.5):",
      '    """A simple kick drum."""',
      "    env = EnvGen.kr(envelope=Envelope.perc(0.01, decay), done_action=2)",
      "    sine = SinOsc.ar(frequency=frequency * env * 4 + frequency)",
      "    Out.ar(bus=0, source=[sine * env] * 2)",
    },
    import = {
      "import supriya",
      "from supriya import synthdef, Envelope",
      "from supriya.ugens import *",
      "",
      "# Server setup",
      "server = supriya.Server().boot()",
    }
  }

  local template = templates[template_type]
  if template then
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    vim.api.nvim_buf_set_lines(0, row-1, row-1, false, template)
    vim.api.nvim_win_set_cursor(0, {row + #template - 1, col})
    vim.notify("Inserted " .. template_type .. " template")
  else
    local available = {}
    for k, _ in pairs(templates) do
      table.insert(available, k)
    end
    vim.notify("Unknown template: " .. template_type .. ". Available: " .. table.concat(available, ", "))
  end
end

return M