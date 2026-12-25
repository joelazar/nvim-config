local M = {}

local active_conversions = {}

local named_entities = { amp = "&", lt = "<", gt = ">", quot = '"', apos = "'", nbsp = " " }

local function decode_entities(text)
  -- single pass, so "&amp;lt;" decodes to "&lt;" and not "<"
  return (
    text:gsub("&(#?%w+);", function(entity)
      local hex, dec = entity:match("^#[xX](%x+)$"), entity:match("^#(%d+)$")
      local codepoint = hex and tonumber(hex, 16) or dec and tonumber(dec, 10)
      if codepoint and codepoint > 0 and codepoint <= 0x10FFFF then
        return vim.fn.nr2char(codepoint, true)
      end
      return named_entities[entity]
    end)
  )
end

local function fetch_title_async(url, callback)
  -- sites serve og-tagged HTML with a real <title> to link-preview crawlers
  local req = vim.net.request(
    url,
    { headers = { ["User-Agent"] = "facebookexternalhit/1.1" }, retry = 0 },
    function(err, res)
      local title = not err and res.body:match("<title[^>]*>([^<]*)</title>")
      if not title then
        return callback(nil)
      end
      title = vim.trim(decode_entities(title)):gsub("\n", " ")
      callback(title ~= "" and title or nil)
    end
  )
  -- vim.net.request has no timeout; closing it fires the callback with an error
  vim.defer_fn(function()
    if not req:is_closing() then
      req:close()
    end
  end, 10000)
end

function M.url_to_markdown()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2]
  local line_num = vim.api.nvim_win_get_cursor(0)[1]
  local buf = vim.api.nvim_get_current_buf()

  local url_pattern = "https?://[%w-._~:/?#@!$&'*+,;=%%]+"
  local url_start, url_end, url = nil, nil, nil

  for start, link_url, finish in line:gmatch("()%[[^%]]*%]%((" .. url_pattern .. ")%)()") do
    if start - 1 <= col and col < finish - 1 then
      url_start, url_end, url = start, finish - 1, link_url
      break
    end
  end

  if not url_start then
    for start, finish in line:gmatch("()" .. url_pattern .. "()") do
      if start - 1 <= col and col < finish - 1 then
        url_start, url_end = start, finish - 1
        url = line:sub(url_start, url_end)
        break
      end
    end
  end

  if not url_start then
    vim.notify("No URL found under cursor", vim.log.levels.WARN)
    return
  end

  local original = line:sub(url_start, url_end)

  local conversion_key = string.format("%d:%d:%d:%s", buf, line_num, url_start, url)

  if active_conversions[conversion_key] then
    vim.notify("Conversion already in progress for this URL", vim.log.levels.INFO)
    return
  end

  active_conversions[conversion_key] = true

  vim.notify("Fetching title for: " .. (url:len() > 50 and url:sub(1, 50) .. "..." or url), vim.log.levels.INFO)

  fetch_title_async(url, function(title)
    active_conversions[conversion_key] = nil

    if not vim.api.nvim_buf_is_valid(buf) then
      vim.notify("Buffer no longer valid", vim.log.levels.WARN)
      return
    end

    local current_line = vim.api.nvim_buf_get_lines(buf, line_num - 1, line_num, false)[1]
    if not current_line then
      vim.notify("Line no longer exists", vim.log.levels.WARN)
      return
    end

    if current_line:sub(url_start, url_end) ~= original then
      vim.notify("URL has changed, skipping conversion", vim.log.levels.WARN)
      return
    end

    if not title then
      title = url
      vim.notify("Could not fetch title, using URL", vim.log.levels.WARN)
    end

    local md_link = string.format("[%s](%s)", title, url)
    vim.api.nvim_buf_set_text(buf, line_num - 1, url_start - 1, line_num - 1, url_end, md_link)

    vim.notify("✓ Converted to markdown link", vim.log.levels.INFO)
  end)
end

function M.setup(opts)
  opts = opts or {}

  vim.api.nvim_create_user_command("UrlToMarkdown", M.url_to_markdown, {})

  if opts.keybind then
    vim.keymap.set("n", opts.keybind, M.url_to_markdown, { desc = "Convert URL to markdown link" })
  end
end

return M
