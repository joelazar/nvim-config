vim.filetype.add({
  pattern = {
    ["[Bb]rewfile%.[%w_.-]+"] = function(path)
      if not path:match("%.lock%.json$") then
        return "ruby"
      end
    end,
  },
})

vim.treesitter.language.register("bash", "env")
