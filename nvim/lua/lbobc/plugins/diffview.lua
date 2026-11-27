return {
  "sindrets/diffview.nvim",
  cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
  opts = {
    use_icons = false,
    hooks = {
      diff_buf_read = function(bufnr)
        require("lbobc.review").setup_diff_buffer(bufnr)
      end,
    },
  },
}
