return {
  "johmsalas/text-case.nvim",
  keys = { { "ga", mode = { "n", "x" } } },
  cmd = { "Subs", "TextCaseStartReplacingCommand" },
  config = function()
    require("textcase").setup({})
  end,
}
