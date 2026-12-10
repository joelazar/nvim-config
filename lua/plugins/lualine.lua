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

    table.insert(opts.sections.lualine_x, 1, {
      function()
        return vim.diagnostic.status() or ""
      end,
    })

    table.insert(opts.sections.lualine_x, 1, {
      function()
        return vim.ui.progress_status() or ""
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
