return {
  "nvim-telescope/telescope.nvim",
  branch = "master",
  event = "VeryLazy",
  dependencies = {
    "nvim-lua/plenary.nvim",
    -- Native fzf sorter: adds fzf search operators in the prompt, e.g.
    --   Service.cs$  (ends with)   ^src (starts with)   'exact   !exclude
    { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
  },
  config = function()
    require("telescope").setup({
      defaults = {
        -- Near-fullscreen horizontal layout: wide results column for long
        -- file names + a large preview that is always shown.
        layout_strategy = "horizontal",
        layout_config = {
          horizontal = {
            width = 0.95,
            height = 0.95,
            preview_width = 0.45,
            preview_cutoff = 0, -- always show the preview, even when narrow
          },
        },
        -- Truncate long paths from the left so the file name stays visible.
        path_display = { "truncate" },
      },
      pickers = {
        -- Include dot-directories (for example .claude/, .github/); .gitignore still applies.
        find_files = {
          find_command = { "rg", "--files", "--color", "never", "--hidden", "--glob", "!**/.git/*" },
        },
      },
      extensions = {
        fzf = {
          fuzzy = true,                   -- false = exact-match only
          override_generic_sorter = true,
          override_file_sorter = true,
          case_mode = "smart_case",       -- case-insensitive unless you type uppercase
        },
      },
    })
    require("telescope").load_extension("fzf") -- enable the native sorter + operators

    local builtin = require("telescope.builtin")
    vim.keymap.set("n", "<leader>ff", builtin.find_files, {})
    vim.keymap.set("n", "<leader>fg", builtin.git_files, {})
    vim.keymap.set("n", "<leader>fs", function()
      builtin.grep_string({ search = vim.fn.input("Grep > ") })
    end)

    -- Grep a string with an optional trailing file glob — ONE prompt.
    -- Type:  <text> [glob]      e.g.  _logger *UnitTests.cs
    -- If the last space-separated token contains a wildcard (* ? [), it's used
    -- as a ripgrep --glob and the rest is the search; otherwise the whole input
    -- is the search (same as <leader>fs). Text is matched literally.
    vim.keymap.set("n", "<leader>fS", function()
      local input = vim.trim(vim.fn.input("Grep [glob] > "))
      if input == "" then return end
      local search, glob = input, nil
      local last = input:match("%S+$")
      if last and (last:find("%*") or last:find("%?") or last:find("%[")) then
        glob = last
        search = vim.trim(input:sub(1, #input - #last))
      end
      if search == "" then return end
      local opts = { search = search }
      if glob then
        -- grep_string reads additional_args (raw rg flags), not glob_pattern.
        opts.additional_args = { "--glob=" .. glob }
      end
      builtin.grep_string(opts)
    end, { desc = "Grep string, optional trailing file glob" })

    vim.keymap.set("n", "<leader>gc", function()
      local word = vim.fn.expand("<cword>") -- e.g., "AccountEntity"
      local pattern = string.format(
        [[\b(public|private|protected|internal)\s+(static|abstract|sealed|virtual)?\s*(class|enum|interface|record)\s+\b%s\b]],
        word
      )
      builtin.grep_string({ search = pattern, use_regex = true })
    end)

    vim.keymap.set("n", "<leader>gm", function()
      local method_name = vim.fn.expand("<cword>") -- word under cursor (e.g., "GetAccountFromDb")
      local pattern = string.format(
        [[\b(public|private|internal|protected)\s+(static|virtual|abstract|override)?\s+([\w<>,\s]+?)\s+%s\b]],
        method_name
      )
      builtin.grep_string({
        search = pattern,
        use_regex = true,
        word_match = "-w",       -- Match whole words only
        case_mode = "smart_case" -- Case-sensitive only if uppercase
      })
    end)

    -- Project-wide grep of the word under the cursor (every textual occurrence).
    -- Moved off <leader>fr so that key is exclusively LSP find-references.
    vim.keymap.set("n", "<leader>fw", function()
      local word = vim.fn.expand("<cword>") -- Get the word under cursor
      builtin.grep_string({ search = word }) -- Auto-search without input()
    end)
  end,
}
