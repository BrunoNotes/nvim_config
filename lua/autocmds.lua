local utils = require("utils");

vim.api.nvim_create_autocmd({ "BufWinEnter" }, {
    desc = "Format options",
    group = vim.api.nvim_create_augroup("b_format_options", { clear = true }),
    callback = function()
        -- vim.cmd("set formatoptions-=cro")
        vim.opt_local.formatoptions:remove({ "c", "r", "o" })
    end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "Highlight when yanking (copying) text",
    group = vim.api.nvim_create_augroup("b_highlight_yank", { clear = true }),
    callback = function()
        -- vim.hl.on_yank({ timeout = 50 })
        pcall(vim.hl.hl_op, { timeout = 50 })
    end,
})

vim.api.nvim_create_autocmd({ "BufWritePre" }, {
    desc = "Remove white space at the end",
    group = vim.api.nvim_create_augroup("b_remove_whitespace", { clear = true }),
    pattern = "*",
    -- command = [[%s/\s\+$//e]],
    callback = function()
        local view = vim.fn.winsaveview()
        pcall(vim.cmd, [[%s/\s\+$//e]])
        vim.fn.winrestview(view)
    end,
})

vim.api.nvim_create_autocmd({ "VimEnter", "VimLeave" }, {
    desc = "Clear jump list",
    group = vim.api.nvim_create_augroup("b_jump_list", { clear = true }),
    callback = function()
        vim.schedule(function()
            vim.cmd.cle();
        end)
    end,
})

vim.api.nvim_create_autocmd({ "TermEnter" }, {
    desc = "Terminal local options",
    group = vim.api.nvim_create_augroup("b_custom_term_open", {}),
    callback = function()
        vim.opt_local.number = false
        vim.opt_local.relativenumber = false
        vim.opt_local.scrolloff = 0
    end,
})

vim.api.nvim_create_autocmd({ "TermLeave" }, {
    desc = "Terminal local options",
    group = vim.api.nvim_create_augroup("b_custom_term_close", {}),
    callback = function()
        local win_config = vim.api.nvim_win_get_config(0)
        if win_config.relative ~= "" then
            -- floating
        else
            local current_buf = vim.api.nvim_get_current_buf()
            -- non floating
            if utils.term_buf == current_buf then
                vim.opt_local.number = true
                vim.opt_local.relativenumber = true
                vim.opt_local.scrolloff = 10
            end
        end
    end,
})

local git_status = {
    cwd = nil,
    text = nil,
    pending = false,
}

local function refreshGitStatus()
    if vim.fn.executable("git") == 0 then
        return
    end

    local cwd = vim.uv.cwd()
    if git_status.pending or git_status.cwd == cwd then
        return
    end

    git_status.cwd = cwd
    git_status.pending = true

    vim.system({ "git", "branch", "--show-current" }, { cwd = cwd }, function(result)
        vim.schedule(function()
            git_status.pending = false
            local branch = result.code == 0 and (result.stdout:gsub("%s+$", "")) or ""
            git_status.text = branch ~= "" and string.format("%s %s", utils.icons.Git, branch) or ""
            pcall(vim.cmd, "redrawstatus")
        end)
    end)
end

function _G.nvimStatusGit()
    return git_status.text or ""
end

vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "LspAttach", "LspDetach", "DirChanged" }, {
    desc = "Status line",
    group = vim.api.nvim_create_augroup("b_status_line", { clear = true }),
    callback = function()
        local ignored_filetypes = {
            ["TelescopePrompt"] = true,
            ["help"] = true,
        }
        if ignored_filetypes[vim.bo.filetype] then
            return
        end

        local ignored_buftypes = {
            ["nofile"] = true,
            ["prompt"] = true,
            ["popup"] = true,
            ["quickfix"] = true,
            ["terminal"] = true,
        }
        if ignored_buftypes[vim.bo.buftype] then
            return
        end

        local buf_id = vim.api.nvim_get_current_buf()

        local getLspName = function()
            local lsp_names = {}
            for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf_id })) do
                table.insert(lsp_names, tostring(client.name))
            end

            if #lsp_names == 0 then
                return ""
            end

            return string.format("%s %s", utils.icons.Gear, table.concat(lsp_names, ", "))
        end

        refreshGitStatus()

        vim.opt_local.statusline = table.concat({
            " %f%m",
            "%=",
            getLspName(),
            " ",
            "%{v:lua.nvimStatusGit()}",
            " ",
            "%l:%c",
            " ",
        })
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("b_custom_qf_autoclose", { clear = true }),
    pattern = "qf",
    callback = function()
        vim.keymap.set("n", "<CR>", function()
            local qf_line = vim.fn.line(".")

            vim.cmd.cclose()

            ---@diagnostic disable-next-line: param-type-mismatch
            local ok, _ = pcall(vim.cmd, qf_line .. "cc")
            if not ok then
                vim.notify("Could not jump to quickfix item", vim.log.levels.WARN)
            end
        end, { buffer = true, silent = true, desc = "Select item and auto-close quickfix" })
    end,
})

-- formats the quickfix list
function _G.qfFormat(info)
    local items = vim.fn.getqflist({ id = info.id, items = 1 }).items
    local list = {}
    -- utils.log(items)

    if items == nil then
        return list
    end

    for idx, item in ipairs(items) do
        if item then
            if item.bufnr == 0 and (item.text == "" or item.text == nil) then
                table.insert(list, item.raw or "")
            else
                local file_name = item.bufnr > 0 and vim.fn.bufname(item.bufnr) or ""
                if file_name ~= "" then
                    file_name = vim.fn.fnamemodify(file_name, ":~:.") -- Shorten path
                end

                local line_num = item.lnum > 0 and tostring(item.lnum) or ""
                local col = item.col > 0 and tostring(item.col) or ""
                local pos = line_num ~= "" and (col ~= "" and string.format("%s:%s", line_num, col) or line_num) or ""

                local text = item.text or ""

                local str = string.format("%-30s │ %-8s │ %s", file_name, pos, text)
                table.insert(list, str)
            end
        end
    end

    return list
end

-- Set Neovim to use our custom formatter globally
vim.o.quickfixtextfunc = "v:lua.qfFormat"

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("b_custom_qf_highlight", { clear = true }),
    pattern = "qf",
    callback = function()
        -- Clear standard layout quirks
        vim.wo.wrap = false

        vim.fn.matchadd("Comment", [[\v│]]) -- divider

        -- vim.fn.matchadd("DiagnosticError", [[\v[Ee]rror\ze:]])
        -- vim.fn.matchadd("DiagnosticWarn", [[\v[Ww]arning\ze:]])
        -- vim.fn.matchadd("Comment", [[\v[Nn]ote\ze:]])

        vim.fn.matchadd("Title", [[\v^[^│]+]]) -- file name
        vim.fn.matchadd("Number", [[\v│\s*\zs\d+:\d+\ze\s*│]]) -- position
    end,
})

vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("b_lsp_attach", { clear = true }),
    callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if not client then return end

        -- This stops the LSP from sending the "gray" tokens for inactive regions
        if client and client.name == "clangd" then
            client.server_capabilities.semanticTokensProvider = nil
        end
        vim.diagnostic.config({ underline = { severity = { min = vim.diagnostic.severity.HINT } } })
        vim.api.nvim_set_hl(0, "DiagnosticUnnecessary", {})

        if not package.loaded["blink.cmp"] and client:supports_method("textDocument/completion") then
            -- adds completion to the default list (<C-x><C-o>)
            vim.lsp.completion.enable(
                true,
                client.id,
                args.buf,
                {
                    autotrigger = false
                }
            )
            -- vim.cmd("set completeopt+=noselect")
        end

        vim.keymap.set("n", "<leader>lf", vim.lsp.buf.format)
        vim.keymap.set("n", "K", function() vim.lsp.buf.hover() end)
        vim.keymap.set("n", "H", function() vim.diagnostic.open_float() end)
        vim.keymap.set("i", "<C-S>", function() vim.lsp.buf.signature_help() end)
        vim.keymap.set("n", "gD", function() vim.lsp.buf.declaration() end)
        vim.keymap.set("n", "gd", function() vim.lsp.buf.definition() end)
        vim.keymap.set("n", "gi", function() vim.lsp.buf.implementation() end)
        vim.keymap.set("n", "<F2>", function() vim.lsp.buf.rename() end)

        -- vim.api.nvim_create_autocmd("BufWritePre", {
        --     desc = "Format on save",
        --     group = vim.api.nvim_create_augroup("b_lsp_format", { clear = true }),
        --     buffer = args.buf,
        --     callback = function()
        --         if client:supports_method("textDocument/formatting") then
        --             vim.lsp.buf.format({
        --                 bufnr = args.buf,
        --                 id = client.id,
        --                 timeout_ms = 1000
        --             })
        --         end
        --     end,
        -- })
    end
})

vim.api.nvim_create_autocmd({ "VimEnter" }, {
    desc = "Change CWD on enter",
    group = vim.api.nvim_create_augroup("b_change_cwd", { clear = true }),
    callback = function()
        utils:changeCWD(false)
    end,
})
