return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },
  opts = {
    current_line_blame_opts = { delay = 300 },
    on_attach = function(bufnr)
      local gs = require("gitsigns")
      local map = function(keys, fn, desc)
        vim.keymap.set("n", keys, fn, { buffer = bufnr, desc = "Git: " .. desc })
      end

      -- In diff mode (Diffview, :diffthis) ]c and [c keep the built-in diff jumps.
      map("]c", function()
        if vim.wo.diff then
          vim.cmd.normal({ "]c", bang = true })
        else
          gs.nav_hunk("next")
        end
      end, "Next change")
      map("[c", function()
        if vim.wo.diff then
          vim.cmd.normal({ "[c", bang = true })
        else
          gs.nav_hunk("prev")
        end
      end, "Previous change")

      map("<leader>gb", function() gs.blame_line({ full = true }) end, "Blame for the current line")
      map("<leader>gB", gs.blame, "Blame for the whole file")
      map("<leader>gt", gs.toggle_current_line_blame, "Inline blame on or off")
    end,
  },
}
