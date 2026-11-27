return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  build = ":TSUpdate",
  lazy = false,
  config = function()
    require("nvim-treesitter").setup({})
    local ensure_installed = {
      "c_sharp", "python", "lua",
      "angular", "typescript", "tsx", "javascript", "html", "css", "scss",
      "markdown", "markdown_inline",
      "yaml", "bicep", "terraform", "hcl",
    }
    -- .bicepparam files use the bicep grammar.
    vim.treesitter.language.register("bicep", "bicep-params")
    local installed = require("nvim-treesitter.config").get_installed()
    local to_install = vim.tbl_filter(function(lang)
      return not vim.list_contains(installed, lang)
    end, ensure_installed)
    if #to_install > 0 then
      require("nvim-treesitter").install(to_install):wait(300000)
    end
    vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
            pcall(vim.treesitter.start, args.buf)
        end,
    })
  end,
}
