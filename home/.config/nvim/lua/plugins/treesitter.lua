-- Treesitter configuration

return {
  -- Treesitter for NeoVim
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master", -- "main" is an incompatible rewrite; this config uses the master API
    config = function()
      local ts = require("nvim-treesitter.configs")
      ts.setup({ 
        ensure_installed = {"python", "rust", "markdown", "markdown_inline"}, 
        sync_install = #vim.api.nvim_list_uis() == 0, -- headless installs finish before quitting
        highlight = { enable = true } 
      })
    end,
  },
}