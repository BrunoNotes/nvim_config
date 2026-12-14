-- csharp
local utils = require("utils");

local omnisharp_json = [[
{
    "FormattingOptions": {
        "NewLinesForBracesInLambdaExpressionBody": false,
        "NewLinesForBracesInAnonymousMethods": false,
        "NewLinesForBracesInAnonymousTypes": false,
        "NewLinesForBracesInControlBlocks": false,
        "NewLinesForBracesInTypes": false,
        "NewLinesForBracesInMethods": false,
        "NewLinesForBracesInProperties": false,
        "NewLinesForBracesInObjectCollectionArrayInitializers": false,
        "NewLinesForBracesInAccessors": false,
        "NewLineForElse": false,
        "NewLineForCatch": false,
        "NewLineForFinally": false
    }
}
]]

vim.api.nvim_create_user_command("GenOmnisharpJson", function()
    local path = vim.fn.getcwd() .. utils.path_char .. "omnisharp.json"
    local in_path = vim.fn.input("Path: ", path)
    utils.writeFile(in_path, omnisharp_json)
end, { desc = "Generate omnisharp.json for C#", nargs = '*' })

-- C#
-- dotnet tool install --global roslyn-language-server --prerelease
-- keepalive env must be set BEFORE the server spawns, otherwise it can be missed
vim.env.ROSLYN_LANGUAGE_SERVER_DAEMON_KEEPALIVE = "0"

local ok_lsp, _ = pcall(vim.lsp.enable, "roslyn_ls")
if not ok_lsp then
    print("Unable to start language server")
end

local reload_debounce = {} 

local function norm_path(p)
    return (vim.fs.normalize(p):lower():gsub("\\", "/"))
end

local function find_project_file(dir, stop_dir)
    local stop = stop_dir and norm_path(stop_dir) or nil
    local cur = dir

    while cur and cur ~= "" do
        local ok, iter = pcall(vim.fs.dir, cur)
        if ok then
            local csproj, sln
            for name, ty in iter do
                if ty ~= "directory" then
                    local lower = name:lower()
                    if csproj == nil and lower:match("%.csproj$") then
                        csproj = vim.fs.joinpath(cur, name)
                    end
                    if sln == nil and (lower:match("%.sln$") or lower:match("%.slnx$")) then
                        sln = vim.fs.joinpath(cur, name)
                    end
                end
            end
            if csproj ~= nil or sln ~= nil then
                return csproj or sln
            end
        end

        if stop ~= nil and norm_path(cur) == stop then
            break
        end

        local parent = vim.fs.dirname(cur)
        if parent == cur then
            break
        end
        cur = parent
    end
end

local function notify_new_file(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end
    local fname = vim.api.nvim_buf_get_name(bufnr)
    if fname == "" or vim.fn.filereadable(fname) ~= 1 then
        return
    end

    for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, name = "roslyn_ls" })) do
        local proj = find_project_file(vim.fs.dirname(fname), client.config.root_dir)
        if proj ~= nil and reload_debounce[proj] == nil then
            reload_debounce[proj] = true
            vim.defer_fn(function() reload_debounce[proj] = nil end, 1000)
            client:notify("workspace/didChangeWatchedFiles", {
                changes = {
                    { type = vim.lsp.protocol.FileChangeType.Created, uri = vim.uri_from_fname(fname) },
                    { type = vim.lsp.protocol.FileChangeType.Changed, uri = vim.uri_from_fname(proj) },
                },
            })
        end
    end
end

local grp = vim.api.nvim_create_augroup("b_cs_newfile", { clear = true })

vim.api.nvim_create_autocmd("BufNewFile", {
    group = grp,
    pattern = "*.cs",
    desc = "roslyn_ls: mark newly created C# files",
    callback = function()
        vim.b.cs_is_new = true
    end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
    group = grp,
    pattern = "*.cs",
    desc = "roslyn_ls: mark recently created C# files",
    callback = function()
        local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(0))
        if stat and (vim.uv.now() / 1000 - stat.mtime.sec) < 120 then
            vim.b.cs_is_new = true
        end
    end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
    group = grp,
    pattern = "*.cs",
    desc = "roslyn_ls: force project reload when a new C# file is saved",
    callback = function(args)
        if vim.b.cs_is_new then
            vim.b.cs_is_new = nil
            vim.schedule(function()
                notify_new_file(args.buf)
            end)
        end
    end,
})

vim.api.nvim_create_user_command("CsReloadProject", function()
    notify_new_file(vim.api.nvim_get_current_buf())
end, { desc = "Force roslyn_ls to reload the project of the current file" })
