-- PR review windows opened by bin/pr-review-open. The environment gives:
--   PR_REVIEW_BASE      merge base of the PR branch and the target branch
--   PR_REVIEW_BASE_DIR  worktree of the target branch
--   PR_REVIEW_TARGET    target branch, for example origin/master
local M = {}

local function current_path()
  local ok, lib = pcall(require, "diffview.lib")
  local view = ok and lib.get_current_view()
  local entry = view and view.infer_cur_file and view:infer_cur_file()
  if entry and entry.path then
    return entry.path
  end
  local file = vim.api.nvim_buf_get_name(0)
  local root = vim.fs.root(file, ".git")
  return root and vim.fs.relpath(root, file) or nil
end

local LSP_KEYS = { "<leader>gd", "<leader>fr", "<leader>gi", "<leader>D", "<leader>dd" }

-- Open the target-branch and PR versions of the current file side by side in a
-- new tab. Both are real worktree files, so LSP navigation works on both sides.
-- With from_old, the cursor goes to the same line in the target-branch file.
function M.open_base(from_old)
  local base_dir = vim.env.PR_REVIEW_BASE_DIR
  local rel = current_path()
  if not base_dir or not rel then
    vim.notify("review: no target-branch worktree or no file under the cursor", vim.log.levels.WARN)
    return
  end
  local old, new = vim.fs.joinpath(base_dir, rel), vim.fs.joinpath(vim.fn.getcwd(), rel)
  if vim.fn.filereadable(old) == 0 then
    vim.notify("review: new file in this PR", vim.log.levels.INFO)
    return
  end
  local pos = vim.api.nvim_win_get_cursor(0)
  vim.cmd.tabnew(vim.fn.fnameescape(old))
  local old_win = vim.api.nvim_get_current_win()
  vim.cmd.diffthis()
  vim.cmd("vertical rightbelow split " .. vim.fn.fnameescape(new))
  vim.cmd.diffthis()
  local target = from_old == true and old_win or vim.api.nvim_get_current_win()
  vim.api.nvim_set_current_win(target)
  pcall(vim.api.nvim_win_set_cursor, target, pos)
  if from_old == true then
    vim.notify("review: target-branch file opened with LSP; press the key again when LSP is ready")
  end
end

-- Diffview calls this for each diff buffer: Enter opens a closed fold, and in
-- the read-only target-side buffer the LSP keys open the real target file.
function M.setup_diff_buffer(bufnr)
  vim.keymap.set("n", "<CR>", function()
    return vim.fn.foldclosed(".") ~= -1 and "zo" or "<CR>"
  end, { buffer = bufnr, expr = true, desc = "Open the fold under the cursor" })
  if vim.env.PR_REVIEW_BASE_DIR and vim.api.nvim_buf_get_name(bufnr):match("^diffview://") then
    for _, key in ipairs(LSP_KEYS) do
      vim.keymap.set("n", key, function() M.open_base(true) end,
        { buffer = bufnr, desc = "Review: no LSP here; open the target-branch file with LSP" })
    end
  end
end

function M.open()
  vim.keymap.set("n", "<leader>ro", function() M.open_base() end, { desc = "Review: open target and PR file with LSP" })
  local base = vim.env.PR_REVIEW_BASE
  if not base or base == "" then
    vim.notify("review: PR_REVIEW_BASE is not set", vim.log.levels.ERROR)
    return
  end
  vim.cmd("DiffviewOpen " .. base)
end

return M
