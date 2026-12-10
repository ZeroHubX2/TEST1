if not game:IsLoaded() then game.Loaded:Wait() end

local GAME_ID = 10775368313
local SLUG = "thepran"
local SELF_URL = "https://raw.githubusercontent.com/ZeroHubX2/TEST1/main/pran-test.lua"
local KEY_FILE = "The Pran/test-key.txt"
local APIS = {
    "https://api.zerohubx2.com",
    "http://api.zerohubx2.com",
    "https://zerohub-contact.onrender.com",
}

local Env = (getgenv and getgenv()) or _G
local Http = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")

local function note(msg, dur)
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = "The Pran", Text = msg, Duration = dur or 6 })
    end)
end

if game.GameId ~= GAME_ID then
    note("สคริปต์นี้ใช้ได้แค่ในเกม The Pran", 8)
    return
end

local function hwid()
    local id
    pcall(function() if gethwid then id = gethwid() end end)
    if type(id) ~= "string" or #id < 4 then
        pcall(function() id = game:GetService("RbxAnalyticsService"):GetClientId() end)
    end
    return tostring(id or "")
end

local function readKey()
    local k = Env.Key
    if type(k) ~= "string" or k == "" then
        pcall(function()
            if isfile and isfile(KEY_FILE) then k = readfile(KEY_FILE) end
        end)
    end
    if type(k) ~= "string" then return "" end
    return (k:gsub("%s", ""))
end

local function saveKey(k)
    pcall(function()
        if not isfolder("The Pran") then makefolder("The Pran") end
        writefile(KEY_FILE, k)
    end)
end

local function enc(v) return Http:UrlEncode(tostring(v)) end
local function nonce() return tostring(math.floor(os.clock() * 1e6)) .. tostring(math.random(100000, 999999)) end

local function get(url)
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok and type(res) == "string" and res ~= "" then return res end
    local req = request or http_request or (syn and syn.request)
    if not req then return nil end
    local ok2, r = pcall(req, { Url = url, Method = "GET" })
    if ok2 and type(r) == "table" and type(r.Body) == "string" and r.Body ~= "" then return r.Body end
    return nil
end

local function fetch(api, key, id)
    local base = api .. "/api/key/script?game=" .. SLUG .. "&key=" .. enc(key) .. "&hwid=" .. enc(id)
    local res = get(base .. "&cdn=1&n=" .. nonce())
    if not res or res:sub(1, 1) == "<" then return nil end

    if res:sub(1, 6) == "ZHCDN:" then
        local url, sess = res:match("^ZHCDN:(%S+)\n%-%-ZHS:([%w%._%-]+)")
        if url then
            local body = get(url .. "&n=" .. nonce())
            if body and #body > 1000 and body:sub(1, 6) ~= "ZHERR:" and body:sub(1, 1) ~= "<" then
                return sess, body
            end
        end
        res = get(base .. "&n=" .. nonce())
        if not res or res:sub(1, 1) == "<" then return nil end
    end

    if res:sub(1, 6) == "ZHERR:" then return false, res:sub(7) end
    local sess = res:match("^%-%-ZHS:([%w%._%-]+)")
    if not sess then return nil end
    return sess, res
end

local key = readKey()
if key == "" then
    note("ใส่คีย์ก่อน: getgenv().Key = \"คีย์ของคุณ\"", 10)
    return
end

local id = hwid()
local session, source, used
for _, api in ipairs(APIS) do
    local s, body = fetch(api, key, id)
    if s == false then
        note(tostring(body), 10)
        return
    end
    if s then
        session, source, used = s, body, api
        break
    end
end

if not session then
    note("เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ลองใหม่อีกครั้ง", 8)
    return
end

local fn, err = loadstring(source)
if not fn then
    warn("[The Pran] " .. tostring(err))
    note("โหลดสคริปต์ไม่สำเร็จ ลองใหม่อีกครั้ง", 8)
    return
end

saveKey(key)

local queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport)
if type(queue) == "function" and not Env.PR_TestQueued then
    Env.PR_TestQueued = true
    pcall(queue, ("getgenv().Key = %q\nloadstring(game:HttpGet(%q))()"):format(key, SELF_URL))
end

Env.ZH_API = used
Env.ZH_SESSION = session
task.spawn(function()
    local ok, e = pcall(fn)
    if not ok then warn("[The Pran] " .. tostring(e)) end
end)
