return {
  "nvim-lualine/lualine.nvim",
  event = "VeryLazy",
  opts = function(_, opts)
    local function is_textfile()
      return vim.list_contains({ "markdown", "asciidoc", "pandoc", "tex", "text" }, vim.bo.filetype)
    end

    local function wordcount()
      local wc = vim.fn.wordcount()
      local visual_words = wc.visual_words or wc.words
      local word_string = visual_words == 1 and " word" or " words"
      return tostring(visual_words) .. word_string
    end

    table.insert(opts.sections.lualine_z, { wordcount, cond = is_textfile })

    local function obsidian_status()
      return package.loaded["obsidian.sync.status"]
    end
    table.insert(opts.sections.lualine_x, 1, {
      function()
        return obsidian_status().icon()
      end,
      color = function()
        local status = obsidian_status()
        return status and status.color()
      end,
      cond = function()
        local status = obsidian_status()
        return status ~= nil and status.cond()
      end,
    })

    -- diagnostic.status() wraps each count in a %#( ... %#) highlight group; lualine's padding
    -- lands inside the leading group and splits the closing "%#)", so pad manually
    table.insert(opts.sections.lualine_x, 1, {
      function()
        local status = vim.diagnostic.status()
        return status ~= "" and " " .. status .. " " or ""
      end,
      padding = 0,
    })

    -- progress_status() returns e.g. "50%(2)" with an unescaped %, which opens a statusline group
    table.insert(opts.sections.lualine_x, 1, {
      function()
        return (vim.ui.progress_status():gsub("%%", "%%%%"))
      end,
    })

    -- pretty_path is an anonymous function, so find it as the item after LazyVim's filetype icon
    for i, item in ipairs(opts.sections.lualine_c) do
      if type(item) == "table" and item[1] == "filetype" then
        opts.sections.lualine_c[i + 1] = { LazyVim.lualine.pretty_path({ length = 0 }) }
        break
      end
    end
  end,
}
