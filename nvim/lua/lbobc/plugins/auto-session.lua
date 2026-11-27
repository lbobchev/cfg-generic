return {
  "rmagatti/auto-session",
  lazy = false,
  opts = {
    enabled = vim.env.CFG_REVIEW == nil,
    close_filetypes_on_save = {
      "checkhealth", "netrw",
      "dapui_scopes", "dapui_breakpoints", "dapui_stacks", "dapui_watches", "dapui_console", "dap-repl",
    },
  },
  config = function(_, opts)
    local auto_session = require("auto-session")
    auto_session.setup(opts)

    -- A save closes every window without a readable file (quickfix, DAP UI, unnamed
    -- buffers). A background save must not change the layout, so it waits until none is open.
    local function only_file_windows()
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        if vim.bo[buf].buftype ~= "terminal" and vim.fn.filereadable(vim.api.nvim_buf_get_name(buf)) == 0 then
          return false
        end
      end
      return true
    end

    -- auto-session saves only on exit; also save while running, so a power-off keeps the session.
    local function save()
      if vim.v.vim_did_enter == 1 and not auto_session.restore_in_progress and only_file_windows() then
        pcall(auto_session.auto_save_session)
      end
    end
    -- Save 2 s after the last event: events can fire while Neovim forbids a buffer
    -- switch (E788, for example setqflist loading the files of LSP references).
    local timer = vim.uv.new_timer()
    local function save_later()
      timer:stop()
      timer:start(2000, 0, vim.schedule_wrap(save))
    end
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "FocusLost" }, {
      group = vim.api.nvim_create_augroup("lbobc_auto_session_save", { clear = true }),
      callback = save_later,
    })
    vim.fn.timer_start(60 * 1000, vim.schedule_wrap(save), { ["repeat"] = -1 })
  end,
}
