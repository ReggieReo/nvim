--<--- rex resume protocal
local token = vim.env.OSC7577_TOKEN
vim.env.OSC7577_TOKEN = nil

vim.api.nvim_create_autocmd("SessionWritePost", {
    callback = function()
        if not token then return end
        local argv = { "nvim", "-S", vim.v.this_session }
        for i, arg in ipairs(argv) do argv[i] = vim.base64.encode(arg) end
        -- This process is Neovim's server. The terminal runs its parent, the TUI.
        local body = ("pid=%d:time=%d:argv=%s"):format(
            vim.uv.os_getppid(), os.time(), table.concat(argv, ","))
        local mac = vim.fn.sha256(body .. ":" .. token)
        io.stderr:write("\27]7577;", body, ":mac=", mac, "\27\\")
    end,
})
--->
---
---
--- saving_session
local session_dir = vim.fn.stdpath("state") .. "/sessions"
vim.fn.mkdir(session_dir, "p")

local pinned_session
local loading_session = false

-- Neovim expands '%' and '#' in the file given to `-S`, just like `:source`
-- does, so the session file name has to survive `nvim -S <name>` verbatim.
-- The old scheme encoded path separators as '%', which made Rex's resume
-- command fail with E499 ("Empty file name for '%' or '#'").
local function session_name_for(cwd)
    local slug = vim.fn.fnamemodify(cwd, ":t"):gsub("[^%w._-]", "-")
    slug = slug:gsub("^%.+", ""):sub(1, 64)
    if slug == "" then slug = "session" end
    return ("%s-%s.vim"):format(slug, vim.fn.sha256(cwd):sub(1, 12))
end

local function legacy_session_file(cwd)
    return session_dir .. "/" .. cwd:gsub("[/\\:]", "%%") .. ".vim"
end

local function get_session_file()
    if pinned_session then return pinned_session end

    local cwd = vim.fn.getcwd()
    local session = session_dir .. "/" .. session_name_for(cwd)

    local current = vim.v.this_session
    if current ~= "" then
        -- Keep a session the user opened explicitly. Only take over names in
        -- our own directory that `-S` cannot open.
        local in_our_dir = vim.fs.dirname(vim.fn.fnamemodify(current, ":p")) == session_dir
        local unsafe = vim.fs.basename(current):find("[%%#]") ~= nil
        if not (in_our_dir and unsafe) then
            pinned_session = current
            return pinned_session
        end
    end

    -- The first save after the name change moves the old '%' session over.
    local legacy = legacy_session_file(cwd)
    if vim.uv.fs_stat(session) == nil and vim.uv.fs_stat(legacy) then
        vim.uv.fs_rename(legacy, session)
    end

    pinned_session = session
    return pinned_session
end

local function save_session()
    if loading_session then return end
    vim.cmd("mksession! " .. vim.fn.fnameescape(get_session_file()))
end

-- Debounce layout/buffer changes: save 2 seconds after the last change.
local save_timer = vim.uv.new_timer()
local function schedule_save()
    save_timer:stop()
    save_timer:start(2000, 0, vim.schedule_wrap(save_session))
end

vim.api.nvim_create_autocmd(
    { "BufEnter", "BufWinEnter", "TabEnter", "WinEnter", "DirChanged" },
    { callback = schedule_save }
)

-- Backstop for changes that fire no useful event (folds, options, etc.).
local periodic = vim.uv.new_timer()
periodic:start(60000, 60000, vim.schedule_wrap(save_session))

-- Save promptly when you switch away from the terminal.
vim.api.nvim_create_autocmd("FocusLost", { callback = save_session })
vim.api.nvim_create_autocmd("VimLeavePre", { callback = save_session })

vim.api.nvim_create_autocmd("SessionLoadPre", {
    callback = function() loading_session = true end,
})
vim.api.nvim_create_autocmd("SessionLoadPost", {
    callback = function() loading_session = false end,
})
