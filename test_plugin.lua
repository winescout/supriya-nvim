-- Test script for supriya-nvim plugin
-- Run with: nvim --headless -l test_plugin.lua

-- Add our plugin to the Lua path
local plugin_root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h")
package.path = package.path .. ";" .. plugin_root .. "/lua/?.lua;" .. plugin_root .. "/lua/?/init.lua"

local success, plugin = pcall(require, "supriya")

if not success then
  print("❌ Failed to load supriya plugin:", plugin)
  vim.cmd("q!")
  return
end

print("🧪 Testing supriya-nvim plugin...")

-- Test 1: Plugin loads without error
print("✅ Plugin loaded successfully")

-- Test 2: Setup works
local setup_ok = pcall(plugin.setup, {})
if setup_ok then
  print("✅ Plugin setup successful")
else
  print("❌ Plugin setup failed")
end

-- Test 3: Python detection works
local python = require("supriya.python")
local python_exe = python.get_python_executable()
if python_exe then
  print("✅ Python detected:", python_exe)
else
  print("❌ No Python detected")
end

-- Test 4: Check if supriya is available
local supriya_ok, msg = python.check_supriya_available()
if supriya_ok then
  print("✅ Supriya available:", msg)
else
  print("⚠️  Supriya not available:", msg)
end

-- Test 5: Commands are registered
local commands = vim.api.nvim_get_commands({})
local expected_commands = {
  "SupriyaStartREPL",
  "SupriyaStatus",
  "SupriyaTemplate",
  "SupriyaSendLine",
  "SupriyaSendBlock",
  "SupriyaSendBuffer",
  "SupriyaInstallMyPy",
  "SupriyaSetupMyPy",
  "SupriyaCheckMyPy",
}

for _, cmd in ipairs(expected_commands) do
  if commands[cmd] then
    print("✅ Command registered:", cmd)
  else
    print("❌ Command missing:", cmd)
  end
end

-- Test 6: Template insertion (dry run)
local template_ok = pcall(function()
  -- Create a temporary buffer for testing
  vim.cmd("new")
  plugin.insert_template("synthdef")
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  if #lines > 0 and string.match(lines[1], "@synthdef") then
    print("✅ Template insertion works")
  else
    print("❌ Template insertion failed")
  end
  vim.cmd("bd!")
end)

if not template_ok then
  print("❌ Template test failed")
end

print("\n🎉 Plugin testing complete!")
print("Run ':SupriyaStatus' in nvim to check your environment")

vim.cmd("q!")