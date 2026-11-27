-- Roslyn launcher. Plain vim.lsp.config("roslyn", …) only carries *settings*;
-- this plugin supplies the actual `cmd` (the mason-installed roslyn-language-server)
-- and the custom initialization Roslyn needs, then enables it. The C# server
-- settings live in lua/lbobc/lsp/csharp.lua (merged in via vim.lsp.config).
--
-- Loaded eagerly (lazy=false) so the roslyn cmd is registered before the first
-- .cs buffer opens, avoiding a race with the LSP FileType trigger.
return {
  "seblyng/roslyn.nvim",
  lazy = false,
  ---@module 'roslyn.config'
  ---@type RoslynNvimConfig
  opts = {
    -- Nothing watches the filesystem for Roslyn. The *.IntegrationTests
    -- projects use Reqnroll, whose targets rewrite .feature.cs/.feature.ndjson
    -- into obj/ on every design-time build. Any watcher that sees those writes
    -- reports them back, Roslyn invalidates the workspace, rebuilds, and writes
    -- them again — a solution-wide design-time build every ~5s indefinitely.
    -- "auto" (Neovim watches) and "roslyn" (Roslyn's own watcher) both loop;
    -- "roslyn" was measured still rebuilding every ~5s. "off" blanks the
    -- watcher registration entirely, which is the only setting that breaks it.
    -- Cost: file changes made outside Neovim need `:Roslyn restart`.
    filewatching = "off",
  },
}
