--[===[
## キーバインドとコマンド

* タグジャンプ由来
  * CTRL-] 定義へジャンプ。
  * CTRL-O 戻る。
* lsp由来
  * grr 参照箇所一覧。
  * grt 型定義へジャンプ。
  * <leader>ch C/C++で関数の定義と宣言の相互ジャンプ。
* エラーや警告
  * <leader>q quickfixウィンドウを開く、閉じるのトグル。
  * ]q quickfixの次の行
  * [q quickfixの前の行
* 左の2列（signcolumn）の表示制御
  * :set scl=no 左の2列を非表示
  * :set scl=auto 左の2列の表示を自動制御
]===]

vim.pack.add {
  { src = "https://github.com/romus204/tree-sitter-manager.nvim" },
  { src = 'https://github.com/neovim/nvim-lspconfig' },
  { src = 'https://github.com/nvim-mini/mini.files' },
}

require("tree-sitter-manager").setup()

-- language-server
vim.lsp.config("emmylua_ls", {
	cmd = { "emmylua_ls" },
	filetypes = { "lua" },
	root_markers = { ".emmyrc.json", ".luarc.json", ".git" },
})

vim.lsp.enable("emmylua_ls")

vim.lsp.enable("clangd")
vim.lsp.enable("gopls")
vim.lsp.enable("pyright")
vim.lsp.enable("rust_analyzer")
vim.lsp.enable("bashls")
vim.lsp.enable("perlpls")

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client then return end

    -- enable completion for all LSP clients
    vim.lsp.completion.enable(true, ev.data.client_id, ev.buf, {
      auto_trigger = true,
      show_autocomplete = true
    })

    if client.name == "gopls" then
      -- organize imports and format code on saving Go files
      -- based on https://go.dev/gopls/editor/vim#neovim-imports
      vim.api.nvim_create_autocmd("BufWritePre", {
        buffer = ev.buf,
        callback = function()
          local params = vim.lsp.util.make_range_params(0)
          params.context = {only = {"source.organizeImports"}}
          -- buf_request_sync defaults to a 1000ms timeout. Depending on your
          -- machine and codebase, you may want longer. Add an additional
          -- argument after params if you find that you have to write the file
          -- twice for changes to be saved.
          -- E.g., vim.lsp.buf_request_sync(0, "textDocument/codeAction", params, 3000)
          local result = vim.lsp.buf_request_sync(0, "textDocument/codeAction", params)
          for cid, res in pairs(result or {}) do
            for _, r in pairs(res.result or {}) do
              if r.edit then
                local enc = (vim.lsp.get_client_by_id(cid) or {}).offset_encoding or "utf-16"
                vim.lsp.util.apply_workspace_edit(r.edit, enc)
              end
            end
          end
          vim.lsp.buf.format({async = false})
        end,
      })
    elseif client.name == "clangd" then
      vim.keymap.set(
        "n",
        "<leader>ch",
        "<cmd>LspClangdSwitchSourceHeader<CR>",
        { buffer = ev.buf, desc = "Switch source/header" }
      )
    end
  end,
})

-- diagnotic quickfix
vim.keymap.set("n", "<leader>q", function()
  for _, win in ipairs(vim.fn.getwininfo()) do
    if win.quickfix == 1 then
      vim.cmd.cclose()
      return
    end
  end

  vim.diagnostic.setqflist()
  vim.cmd.copen()
end, { desc = "Toggle diagnostic quickfix" })

-- file browser
-- キーマップの表示は以下のコマンドで確認できる。
-- :lua =require("mini.files").config.mappings
require('mini.files').setup()

vim.keymap.set("n", "<leader>e", function()
  MiniFiles.open(vim.api.nvim_buf_get_name(0), true)
end, { desc = "Open mini.files at current file" })

vim.opt.grepprg = "rg --vimgrep"
vim.opt.grepformat = "%f:%l:%c:%m"
vim.api.nvim_create_autocmd("QuickFixCmdPost", {
  pattern = "grep",
  callback = function()
    if #vim.fn.getqflist() > 0 then
      vim.cmd("copen")
    end
  end
})
