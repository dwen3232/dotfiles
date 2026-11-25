-- lean.nvim sets up the Lean server itself; do not enable it via vim.lsp or Mason
return {
  "Julian/lean.nvim",
  event = { "BufReadPre *.lean", "BufNewFile *.lean" },
  dependencies = { "nvim-telescope/telescope.nvim" },
  init = function()
    vim.g.lean_config = { mappings = true }
  end,
}
