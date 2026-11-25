-- lean.nvim sets up the Lean server itself; do not enable it via vim.lsp or Mason
return {
  "Julian/lean.nvim",
  event = { "BufReadPre *.lean", "BufNewFile *.lean" },
  dependencies = { "nvim-telescope/telescope.nvim" },
  init = function()
    -- Graphics probe leaks the terminal reply into the buffer on Nvim 0.11
    vim.g.lean_config = { mappings = true, graphics = { enabled = false } }
  end,
}
