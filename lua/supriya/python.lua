-- Python environment detection for supriya-nvim
local M = {}

-- Detect the active Python interpreter
function M.get_python_executable()
  -- Check for VIRTUAL_ENV first (most common venv indicator)
  local venv = vim.env.VIRTUAL_ENV
  if venv then
    local python_path = venv .. "/bin/python"
    if vim.fn.executable(python_path) == 1 then
      return python_path
    end
  end

  -- Check for CONDA_DEFAULT_ENV (conda environment)
  local conda_env = vim.env.CONDA_DEFAULT_ENV
  if conda_env then
    local conda_prefix = vim.env.CONDA_PREFIX
    if conda_prefix then
      local python_path = conda_prefix .. "/bin/python"
      if vim.fn.executable(python_path) == 1 then
        return python_path
      end
    end
  end

  -- Check for poetry environment
  local poetry_check = vim.fn.system("poetry env info --path 2>/dev/null")
  if vim.v.shell_error == 0 then
    local poetry_venv = vim.trim(poetry_check)
    local python_path = poetry_venv .. "/bin/python"
    if vim.fn.executable(python_path) == 1 then
      return python_path
    end
  end

  -- Check for pipenv environment
  local pipenv_check = vim.fn.system("pipenv --venv 2>/dev/null")
  if vim.v.shell_error == 0 then
    local pipenv_venv = vim.trim(pipenv_check)
    local python_path = pipenv_venv .. "/bin/python"
    if vim.fn.executable(python_path) == 1 then
      return python_path
    end
  end

  -- Check for pyenv environment
  local pyenv_root = vim.env.PYENV_ROOT or (vim.env.HOME .. "/.pyenv")
  local pyenv_version = vim.fn.system("pyenv version-name 2>/dev/null")
  if vim.v.shell_error == 0 then
    pyenv_version = vim.trim(pyenv_version)
    local pyenv_python = pyenv_root .. "/versions/" .. pyenv_version .. "/bin/python"
    if vim.fn.executable(pyenv_python) == 1 then
      return pyenv_python
    end
  end

  -- Fallback to system Python
  if vim.fn.executable("python3") == 1 then
    return "python3"
  elseif vim.fn.executable("python") == 1 then
    return "python"
  end

  return nil
end

-- Check if supriya is available in the current Python environment
function M.check_supriya_available()
  local python = M.get_python_executable()
  if not python then
    return false, "No Python executable found"
  end

  local check_cmd = python .. " -c 'import supriya; print(supriya.__file__)'"
  local result = vim.fn.system(check_cmd)

  if vim.v.shell_error == 0 then
    return true, vim.trim(result)
  else
    return false, "supriya not found in " .. python
  end
end

-- Run Python code in the detected environment
function M.run_python_code(code)
  local python = M.get_python_executable()
  if not python then
    vim.notify("No Python executable found", vim.log.levels.ERROR)
    return nil
  end

  local cmd = python .. " -c " .. vim.fn.shellescape(code)
  return vim.fn.system(cmd)
end

-- Start a Python REPL with the detected environment
function M.start_repl()
  local python = M.get_python_executable()
  if not python then
    vim.notify("No Python executable found", vim.log.levels.ERROR)
    return nil
  end

  -- Check if supriya is available
  local supriya_ok, msg = M.check_supriya_available()
  if not supriya_ok then
    vim.notify("Supriya not available: " .. msg, vim.log.levels.WARN)
    vim.notify("Install with: pip install supriya", vim.log.levels.INFO)
  end

  -- Prefer IPython if available, but use the correct Python from our environment
  local use_ipython = vim.fn.executable("ipython") == 1
  local cmd

  if use_ipython then
    -- Use IPython with startup code
    local startup_code = [[
try:
    import supriya
    from supriya.ugens import *
    from supriya import synthdef, Envelope
    print("🎵 Supriya loaded successfully!")
    print("Available: SinOsc, Out, EnvGen, synthdef, Envelope, etc.")
    print("Try: sine = SinOsc.ar(frequency=440)")
except ImportError:
    print("⚠️  Supriya not found. Install with: pip install supriya")
]]
    cmd = "ipython -c " .. vim.fn.shellescape(startup_code) .. " -i"
  else
    -- Use regular Python with inline startup
    local startup_code = [[
import sys
try:
    import supriya
    from supriya.ugens import *
    from supriya import synthdef, Envelope
    print("🎵 Supriya loaded successfully!")
    print("Available: SinOsc, Out, EnvGen, synthdef, Envelope, etc.")
except ImportError:
    print("⚠️  Supriya not found. Install with: pip install supriya")
]]
    cmd = python .. " -c " .. vim.fn.shellescape(startup_code) .. " -i"
  end

  -- Open terminal in a split
  vim.cmd("split")
  vim.cmd("term " .. cmd)

  -- Switch to terminal mode
  vim.cmd("startinsert")

  return true
end

-- Send code to an existing terminal buffer
function M.send_to_terminal(code)
  -- Find terminal buffer
  local term_buf = nil
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buftype == "terminal" then
      term_buf = buf
      break
    end
  end

  if not term_buf then
    vim.notify("No terminal found. Start REPL first with :SupriyaStartREPL", vim.log.levels.WARN)
    return false
  end

  -- Send code to terminal
  local job_id = vim.b[term_buf].terminal_job_id
  if job_id then
    vim.api.nvim_chan_send(job_id, code .. "\n")
    return true
  else
    vim.notify("Terminal not active", vim.log.levels.ERROR)
    return false
  end
end

-- Check if mypy is installed
function M.check_mypy_available()
  local python = M.get_python_executable()
  if not python then
    return false, "No Python executable found"
  end


  local check_cmd = python .. " -c 'import mypy; print(\"MyPy available\")'"
  local result = vim.fn.system(check_cmd)

  if vim.v.shell_error == 0 then
    return true, vim.trim(result)
  else
    return false, "MyPy not found in " .. python
  end
end

-- Install mypy in the current environment
function M.install_mypy()
  local python = M.get_python_executable()
  if not python then
    vim.notify("No Python executable found", vim.log.levels.ERROR)
    return false
  end

  vim.notify("Installing MyPy...", vim.log.levels.INFO)

  -- Use python -m pip to ensure we're using the same Python environment
  local install_cmd = python .. " -m pip install mypy"

  local result = vim.fn.system(install_cmd)

  if vim.v.shell_error == 0 then
    vim.notify("✅ MyPy installed successfully!", vim.log.levels.INFO)

    -- Verify installation by checking if we can import mypy
    local verify_cmd = python .. " -c 'import mypy; print(\"MyPy verification successful\")'"
    local verify_result = vim.fn.system(verify_cmd)

    if vim.v.shell_error == 0 then
      vim.notify("✅ MyPy verification: " .. vim.trim(verify_result), vim.log.levels.INFO)
    else
      vim.notify("⚠️ MyPy installed but not importable: " .. verify_result, vim.log.levels.WARN)
    end

    return true
  else
    vim.notify("❌ MyPy installation failed: " .. result, vim.log.levels.ERROR)
    return false
  end
end

-- Create or update mypy.ini with supriya plugin
function M.setup_mypy_config()
  local mypy_ini = "mypy.ini"
  local config_content = [[
[mypy]
plugins = supriya.ext.mypy
ignore_missing_imports = true

# Optional: Additional MyPy settings
warn_return_any = true
warn_unused_configs = true
]]

  -- Check if mypy.ini already exists
  if vim.fn.filereadable(mypy_ini) == 1 then
    -- Read existing file
    local existing_content = vim.fn.readfile(mypy_ini)
    local has_supriya_plugin = false

    for _, line in ipairs(existing_content) do
      if string.match(line, "supriya%.ext%.mypy") then
        has_supriya_plugin = true
        break
      end
    end

    if has_supriya_plugin then
      vim.notify("✅ mypy.ini already configured with supriya plugin", vim.log.levels.INFO)
      return true
    else
      vim.notify("mypy.ini exists but missing supriya plugin. Adding it...", vim.log.levels.WARN)
      -- Add supriya plugin to existing config
      local new_content = {}
      local in_mypy_section = false
      local plugins_added = false

      for _, line in ipairs(existing_content) do
        table.insert(new_content, line)

        if string.match(line, "^%[mypy%]") then
          in_mypy_section = true
        elseif string.match(line, "^%[.*%]") and not string.match(line, "^%[mypy%]") then
          in_mypy_section = false
        elseif in_mypy_section and string.match(line, "^plugins") then
          -- Add supriya to existing plugins line
          if not string.match(line, "supriya%.ext%.mypy") then
            new_content[#new_content] = line .. ", supriya.ext.mypy"
          end
          plugins_added = true
        end
      end

      -- If no plugins line exists in [mypy] section, add one
      if not plugins_added then
        table.insert(new_content, "plugins = supriya.ext.mypy")
      end

      vim.fn.writefile(new_content, mypy_ini)
    end
  else
    -- Create new mypy.ini
    vim.fn.writefile(vim.split(config_content, "\n"), mypy_ini)
    vim.notify("✅ Created mypy.ini with supriya plugin", vim.log.levels.INFO)
  end

  return true
end

-- Generate stub files for better LSP support
function M.generate_stubs()
  local python = M.get_python_executable()
  if not python then
    vim.notify("No Python executable found", vim.log.levels.ERROR)
    return
  end

  vim.notify("Generating supriya stub files...", vim.log.levels.INFO)

  -- First try stubgen command directly
  local stubgen_cmd = "stubgen supriya.ugens -o ."
  local result = vim.fn.system(stubgen_cmd)

  if vim.v.shell_error == 0 then
    vim.notify("✅ Stub files generated successfully!", vim.log.levels.INFO)
    vim.notify("Restart your LSP: :LspRestart", vim.log.levels.INFO)
    return
  end

  -- If that fails, try mypy stubgen
  local mypy_stubgen_cmd = python .. " -m mypy.stubgen supriya.ugens -o ."
  result = vim.fn.system(mypy_stubgen_cmd)

  if vim.v.shell_error == 0 then
    vim.notify("✅ Stub files generated successfully!", vim.log.levels.INFO)
    vim.notify("Restart your LSP: :LspRestart", vim.log.levels.INFO)
    return
  end
end


-- Run mypy on current file or project
function M.run_mypy(target)
  local python = M.get_python_executable()
  if not python then
    vim.notify("No Python executable found", vim.log.levels.ERROR)
    return
  end

  -- Check if mypy is available
  local mypy_ok, msg = M.check_mypy_available()
  if not mypy_ok then
    vim.notify("MyPy not available: " .. msg, vim.log.levels.ERROR)
    vim.notify("Install with :SupriyaInstallMyPy", vim.log.levels.INFO)
    return
  end

  target = target or vim.api.nvim_buf_get_name(0)
  if target == "" then
    vim.notify("No file to check", vim.log.levels.ERROR)
    return
  end

  local cmd = python .. " -m mypy " .. vim.fn.shellescape(target)

  vim.notify("Running MyPy on " .. target, vim.log.levels.INFO)

  -- Run mypy and show results in quickfix
  vim.fn.system(cmd)
  if vim.v.shell_error == 0 then
    vim.notify("✅ MyPy: No issues found", vim.log.levels.INFO)
  else
    -- Parse mypy output and populate quickfix
    local output = vim.fn.system(cmd)
    local lines = vim.split(output, "\n")
    local qf_items = {}

    for _, line in ipairs(lines) do
      local file, lnum, col, msg = string.match(line, "([^:]+):(%d+):(%d*):?%s*(.*)")
      if file and lnum then
        table.insert(qf_items, {
          filename = file,
          lnum = tonumber(lnum),
          col = tonumber(col) or 1,
          text = msg or line,
        })
      end
    end

    if #qf_items > 0 then
      vim.fn.setqflist(qf_items)
      vim.cmd("copen")
      vim.notify("MyPy found " .. #qf_items .. " issues. See quickfix window.", vim.log.levels.WARN)
    else
      vim.notify("MyPy completed with issues (see output)", vim.log.levels.WARN)
      print(output)
    end
  end
end

-- Get Python info for status display
function M.get_python_info()
  local python = M.get_python_executable()
  if not python then
    return "No Python found"
  end

  local venv = vim.env.VIRTUAL_ENV
  if venv then
    local venv_name = vim.fn.fnamemodify(venv, ":t")
    return "Python: " .. venv_name .. " (venv)"
  end

  local conda_env = vim.env.CONDA_DEFAULT_ENV
  if conda_env then
    return "Python: " .. conda_env .. " (conda)"
  end

  -- Check for pyenv
  local pyenv_version = vim.fn.system("pyenv version-name 2>/dev/null")
  if vim.v.shell_error == 0 then
    pyenv_version = vim.trim(pyenv_version)
    if python:find(pyenv_version) then
      return "Python: " .. pyenv_version .. " (pyenv)"
    end
  end

  return "Python: system"
end

return M
