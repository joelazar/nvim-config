local M = {}

---Execute a command with sudo privileges
---@param cmd string The command to execute
---@param print_output boolean Whether to print the command output
---@return boolean success Whether the command executed successfully
M.sudo_exec = function(cmd, print_output)
  local password = vim.fn.inputsecret("Password: ")
  local out = vim.fn.system(string.format("/usr/bin/sudo -p '' -S %s", cmd), password)
  if vim.v.shell_error ~= 0 then
    print("\r\n")
    print(out)
    return false
  end
  if print_output then
    print("\r\n", out)
  end
  return true
end

---Write the current buffer to a file with sudo privileges
---@param tmpfile? string Optional temporary file path
---@param filepath? string Optional target file path (defaults to current buffer's file)
M.sudo_write = function(tmpfile, filepath)
  if not tmpfile then
    tmpfile = vim.fn.tempname()
  end
  if not filepath then
    filepath = vim.fn.expand("%")
  end
  if not filepath or #filepath == 0 then
    print("E32: No file name")
    return
  end
  -- `bs=1048576` is equivalent to `bs=1M` for GNU dd or `bs=1m` for BSD dd
  -- Both `bs=1M` and `bs=1m` are non-POSIX
  local cmd = string.format("dd if=%s of=%s bs=1048576", vim.fn.shellescape(tmpfile), vim.fn.shellescape(filepath))
  vim.api.nvim_exec2(string.format("write! %s", tmpfile), { output = true })
  if M.sudo_exec(cmd, false) then
    print(string.format('\r\n"%s" written', filepath))
    vim.cmd("e!")
  end
  vim.fn.delete(tmpfile)
end

return M
