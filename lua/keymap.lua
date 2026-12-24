local utils = require("utils");

-------------------------------------
-- insert
-------------------------------------

-- vim.keymap.set("i", "<C-j>", "<C-n>")
-- vim.keymap.set("i", "<C-k>", "<C-p>")
--
-- vim.keymap.set("i", "<CR>", function()
--     return vim.fn.pumvisible() == 1 and "<C-y>" or "<CR>"
-- end, { expr = true, replace_keycodes = true })
--
-- vim.keymap.set("i", "<Esc>", function()
--     return vim.fn.pumvisible() == 1 and "<C-e>" or "<Esc>"
-- end, { expr = true, replace_keycodes = true })

-------------------------------------
-- command
-------------------------------------

-- vim.keymap.set("c", "<C-k>", function()
--     return vim.fn.pumvisible() == 1
--         -- and "<C-p>"
--         -- and "<C-k>"
--         or vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Tab>", true, true, true), "t", false)
-- end, { expr = true, replace_keycodes = true })
--
-- vim.keymap.set("c", "<C-j>", function()
--     return vim.fn.pumvisible() == 1
--         and "<C-n>"
--         -- and "<C-j>"
--         or vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Tab>", true, true, true), "t", false)
-- end, { expr = true, replace_keycodes = true })
--
-- vim.keymap.set("c", "<CR>", function()
--     return vim.fn.pumvisible() == 1 and "<C-y>" or "<CR>"
-- end, { expr = true, replace_keycodes = true })

-------------------------------------
-- terminal
-------------------------------------

vim.keymap.set("t", "<Esc><Esc>", function()
    vim.fn.feedkeys(vim.keycode("<C-\\><C-n>"))
    -- utils.closeFloatingWin()
end, { desc = "Exit terminal mode" })

-------------------------------------
-- visual
-------------------------------------

vim.keymap.set("v", "<", "<gv", { desc = "Indent text left" })
vim.keymap.set("v", ">", ">gv", { desc = "Indent text right" })
vim.keymap.set("v", "J", ":move '>+1<CR>gv=gv", { desc = "Move text down" })
vim.keymap.set("v", "K", ":move '<-2<CR>gv=gv", { desc = "Move text up" })
vim.keymap.set("x", "K", ":move '<-2<CR>gv=gv", { desc = "Move text up" })
vim.keymap.set("x", "J", ":move '>+1<CR>gv=gv", { desc = "Move text down" })
vim.keymap.set("x", "p", '"_dP', { desc = "Paste on top of a word without copying" })
vim.keymap.set("v", "<leader>y", "\"+y", { desc = "Copy to system clipboard" })
vim.keymap.set("v", "p", '"_dP', { desc = "Paste on top of a word without copying" })
vim.keymap.set("v", "<leader>Y", "\"+Y", { desc = "Copy to system clipboard" })

vim.keymap.set({ "x", "v", "n" }, "<leader>P", '"+P', { desc = "Paste from system clipboard" })
vim.keymap.set({ "x", "v", "n" }, "<leader>p", '"+p', { desc = "Paste from system clipboard" })

local function getSelection()
    -- does not handle rectangular selection
    local s_start = vim.fn.getpos(".")
    local s_end = vim.fn.getpos("v")
    local lines = vim.fn.getregion(s_start, s_end)
    return lines
end

vim.keymap.set("x", "<leader>rw", function()
    local selection = getSelection()
    local text = vim.fn.escape(selection[1], [[\/]])

    local clear_selection = vim.keycode("<C-u>")
    local double_left = vim.keycode("<Left><Left><Left>")
    local keys_to_feed = ":" .. clear_selection .. "%s/" .. text .. "//gc" .. double_left

    vim.fn.feedkeys(keys_to_feed)
end, { desc = "Replaces word under cursor" })

vim.keymap.set("x", "<leader>ra", function()
    local selection = getSelection()
    local text = vim.fn.escape(selection[1], [[\/]])

    local clear_selection = vim.keycode("<C-u>")
    local double_left = vim.keycode("<Left><Left><Left>")
    local keys_to_feed = ":" .. clear_selection .. "%s/" .. text .. "/" .. text .. "/gc" .. double_left

    vim.fn.feedkeys(keys_to_feed)
end, { desc = "Replaces word under cursor" })

vim.keymap.set("v", "<leader>x", function()
    vim.cmd(":. lua")
end, { silent = true, desc = "Execute current line" })

-------------------------------------
-- normal
-------------------------------------

vim.keymap.set("n", "<leader><leader>x", function()
    vim.cmd(":source %")
end, { silent = true, desc = "Source current file" })

vim.keymap.set("n", "<leader>x", function()
    vim.cmd(":. lua")
end, { silent = true, desc = "Execute current line" })

vim.keymap.set("n", "<C-s>", function()
    vim.cmd.w()
end, { silent = true, desc = "Save file" })

local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

vim.keymap.set("n", "<ESC>", function()
    local has_cursors = #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0
    if has_cursors then
        vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
    else
        vim.cmd("nohlsearch")
    end
end, { desc = "Clear multicursors or search highlight" })

vim.keymap.set("n", "n", "nzzzv", { desc = "Keeps the mouse in place while searching" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Keeps the mouse in place while searching" })
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Keeps the mouse in place while moving" }) -- Move half a page down (zz centers)
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Keeps the mouse in place while moving" }) -- Move half a page up (zz centers)
vim.keymap.set("n", "J", "mzJ`z", { desc = "Leaves the mouse in place while moving text" })
vim.keymap.set("n", "<leader>y", "\"+y", { desc = "Copy to system clipboard" })
vim.keymap.set("n", "<leader>Y", "\"+Y", { desc = "Copy to system clipboard" })

local function growBorder(side)
    local cur = vim.api.nvim_get_current_win()

    local function geom(win)
        local pos = vim.api.nvim_win_get_position(win)
        return {
            id = win,
            row = pos[1],
            col = pos[2],
            width = vim.api.nvim_win_get_width(win),
            height = vim.api.nvim_win_get_height(win),
        }
    end

    local me = geom(cur)

    local function adjacent(edge_before, edge_after)
        return edge_after - edge_before == 0 or edge_after - edge_before == 1
    end

    local target
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if win ~= cur and vim.api.nvim_win_get_config(win).relative == "" and not target then
            local w = geom(win)
            local v_overlaps = w.row < me.row + me.height and me.row < w.row + w.height
            local h_overlaps = w.col < me.col + me.width and me.col < w.col + w.width
            if side == "left" and v_overlaps and adjacent(w.col + w.width, me.col) then
                target = w
            elseif side == "right" and v_overlaps and adjacent(me.col + me.width, w.col) then
                target = w
            elseif side == "down" and h_overlaps and adjacent(me.row + me.height, w.row) then
                target = w
            elseif side == "up" and h_overlaps and adjacent(w.row + w.height, me.row) then
                target = w
            end
        end
    end

    target = target or me
    local anchors = { left = "left", right = "right", up = "top", down = "bottom" }
    local width_axis = side == "left" or side == "right"
    pcall(vim.api.nvim_win_resize, target.id,
        width_axis and target.width + 2 or -1,
        width_axis and -1 or target.height + 2,
        { anchor = anchors[side] })
end

vim.keymap.set("n", "<A-k>", function()
    growBorder("down")
end, { desc = "Move horizontal border up" })

vim.keymap.set("n", "<A-j>", function()
    growBorder("up")
end, { desc = "Move horizontal border down" })

vim.keymap.set("n", "<A-h>", function()
    growBorder("right")
end, { desc = "Move vertical border right" })

vim.keymap.set("n", "<A-l>", function()
    growBorder("left")
end, { desc = "Move vertical border left" })

vim.keymap.set("n", "<C-w>r", "<C-w><C-r>", { desc = "Swap windows position" })

vim.keymap.set("n", "<leader>bp", function()
    vim.cmd(":bprevious")
end, { desc = "Previous buffer" })

vim.keymap.set("n", "<leader>bn", function()
    vim.cmd(":bnext")
end, { desc = "Next buffer" })

vim.keymap.set("n", "<leader>bx", function()
    vim.cmd(":bd!")
end, { desc = "Close buffers" })

vim.keymap.set("n", "<leader>bq", function()
    local current_buf = vim.api.nvim_get_current_buf()
    local count = 0
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if (current_buf ~= buf) then
            vim.api.nvim_buf_delete(buf, { force = true })
            -- vim.api.nvim_buf_delete(buf, { unload = true })
            -- vim.api.nvim_buf_delete(buf, {})
            count = count + 1
        end
    end

    print("Closed " .. count .. " buffers")
end, { desc = "Closes other buffers, leaves current buffer open" })

vim.keymap.set("n", "<leader>sp", function()
    vim.cmd(":setlocal spell!")
end, { desc = "Activate spell check" })

vim.keymap.set("n", "<leader>sr", function()
    vim.cmd(":spellr")
end, { desc = "Repeat spell correction to matching words" })

vim.keymap.set("n", "<leader>cc", function()
    local message = vim.fn.input("Commit message: ")
    if message == "" then
        return
    end

    vim.system({ "git", "add", "." }, nil, function(add)
        if add.code ~= 0 then
            vim.schedule(function()
                vim.notify("git add failed: " .. (add.stderr or ""), vim.log.levels.ERROR)
            end)
            return
        end

        vim.system({ "git", "commit", "-m", message }, nil, function(commit)
            vim.schedule(function()
                if commit.code == 0 then
                    print("Committed: " .. message)
                else
                    vim.notify("git commit failed: " .. (commit.stdout or commit.stderr or ""),
                        vim.log.levels.ERROR)
                end
            end)
        end)
    end)
end, { desc = "Quick commit" })

vim.keymap.set("n", "<leader>qf", function()
    if vim.fn.getqflist({ winid = 0 }).winid > 0 then
        vim.cmd.cclose()
    else
        vim.cmd.copen()
    end
end, { desc = "Toggle quickfix list" })

vim.keymap.set("n", "<leader>qj", function()
    vim.cmd.cnext()
end, { desc = "Goes to next quickfix list item" })

vim.keymap.set("n", "<leader>qk", function()
    vim.cmd.cprevious()
end, { desc = "Goes to next quickfix list item" })

-- local function isQuickfixOpen()
--     local result = {
--         open = false,
--         win = nil,
--     }
--   -- Get info for all windows in the current tab page
--   local tab_wins = vim.fn.getwininfo()
--
--   for _, win in ipairs(tab_wins) do
--     -- Check if it's a quickfix layout AND specifically NOT a location list
--     if win.quickfix == 1 and win.loclist == 0 then
--         result.open = true
--         result.win = win
--         break
--     end
--   end
--
--   return result
-- end

vim.keymap.set("n", "<A-q>", function()
    if vim.fn.getqflist({ winid = 0 }).winid > 0 then
        vim.cmd.cclose()
    else
        vim.cmd.copen()
    end
end, { desc = "Toggle quickfix list" })

vim.keymap.set("n", "<leader>cj", function()
    vim.cmd.cle()
    print("Cleared jump list")
end, { desc = "Clear jump list" })

vim.keymap.set("n", "<leader><CR>", function()
    utils:openTerminal({})
end, { desc = "Opens terminal" })

vim.keymap.set("n", "<leader>sc", function()
    local buf = vim.api.nvim_create_buf(true, true)
    vim.api.nvim_set_current_buf(buf)
end, { desc = "Opens scratch buffer" })

vim.keymap.set("n", "<leader>gs", function()
    utils:runOnTerminal({ cmd = "lazygit" })
end, { desc = "Run lazygit in a floating terminal" })

local build_cmd = ""

vim.keymap.set("n", "<A-b>", function()
    local default_cmd = build_cmd ~= "" and build_cmd or "make"
    local in_cmd = vim.fn.input("Command: ", default_cmd)
    build_cmd = in_cmd

    if build_cmd ~= "" then
        vim.opt.makeprg = build_cmd

        vim.cmd.make()
    else
        print("Command not specified")
    end
end, { desc = "Build" })
