return {
  -- 1. Configure HTML and CSS Language Servers
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        html = {},
        cssls = {},
      },
    },
  },

  -- 2. Ensure Treesitter parsers for css and json5 are installed
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, {
        "css",
        "json5",
      })
    end,
  },

  -- 3. Mason tool ensure_installed list for our approved stack
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, {
        "vtsls",
        "pyright",
        "ruff",
        "html-lsp",
        "css-lsp",
        "json-lsp",
        "lua-language-server",
        "prettier",
        "stylua",
      })
    end,
  },
}
