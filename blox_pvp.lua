-- blox_pvp.lua
-- Target: Blox Fruits (Roblox) | Runtime: Lua 5.1
-- Version: 1.0.0 | karpa build
local VERSION = "1.0.0"

-- ===== KEY CHECK =====
local KEY_URL = "https://raw.githubusercontent.com/davilucca2016123-pixel/mystic-pvp/main/keys.txt"
local HWID = tostring(game:GetService("Players").LocalPlayer.UserId)

local function check_key()
    local input = nil
    -- GUI de input de key
    local sg = Instance.new("ScreenGui")
    sg.Name = "KeyCheck"
    sg.Parent = game:GetService("CoreGui")
    local fr = Instance.new("Frame")
    fr.Size = UDim2.new(0, 300, 0, 150)
    fr.Position = UDim2.new(0.5, -150, 0.5, -75)
    fr.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
    fr.Parent = sg
    local tb = Instance.new("TextBox")
    tb.Size = UDim2.new(1, -20, 0, 35)
    tb.Position = UDim2.new(0, 10, 0, 10)
    tb.PlaceholderText = "Insere a key..."
    tb.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    tb.TextColor3 = Color3.fromRGB(255, 255, 255)
    tb.Font = Enum.Font.Code
    tb.Parent = fr
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 35)
    btn.Position = UDim2.new(0, 10, 0, 55)
    btn.Text = "VALIDAR"
    btn.BackgroundColor3 = Color3.fromRGB(30, 100, 30)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.Code
    btn.Parent = fr
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -20, 0, 30)
    status.Position = UDim2.new(0, 10, 0, 100)
    status.BackgroundTransparency = 1
    status.TextColor3 = Color3.fromRGB(255, 100, 100)
    status.Font = Enum.Font.Code
    status.Parent = fr

    local done = false
    btn.MouseButton1Click:Connect(function()
        local key = tb.Text:gsub("%s", "")
        if key == "" then return end
        local ok, keys = pcall(function()
            return game:HttpGet(KEY_URL)
        end)
        if not ok then
            status.Text = "Erro ao carregar keys"
            return
        end
        for line in keys:gmatch("[^\r\n]+") do
            if line:gsub("%s", "") == key then
                done = true
                status.Text = "Key válida!"
                status.TextColor3 = Color3.fromRGB(100, 255, 100)
                task.wait(0.5)
                sg:Destroy()
                return
            end
        end
        status.Text = "Key inválida"
    end)

    repeat task.wait(0.1) until done
end

check_key()

-- ===== UPDATE CHECK =====
pcall(function()
    local latest = game:HttpGet("https://raw.githubusercontent.com/davilucca2016123-pixel/mystic-pvp/main/version.txt")
    if latest ~= VERSION then
        warn("[update] nova versão disponível: " .. latest)
    end
end)

-- ===== PAYLOAD =====
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    kill_all = false,
    auto_pvp = false,
    attack_delay = 0.1,
    use_remote = true,
}

local function get_hrp(plr)
    local c = plr.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function get_humanoid(plr)
    local c = plr.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function get_all_targets()
    local t = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local h = get_humanoid(plr)
            local r = get_hrp(plr)
            if h and r and h.Health > 0 then
                table.insert(t, {player = plr, humanoid = h, hrp = r})
            end
        end
    end
    return t
end

local damage_remote = nil
local function find_damage_remote()
    if damage_remote then return damage_remote end
    local pats = {"damage", "attack", "hit", "combat", "pvp", "sword", "melee"}
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            local n = obj.Name:lower()
            for _, p in ipairs(pats) do
                if n:find(p) then damage_remote = obj; return obj end
            end
        end
    end
end

local function damage_direct(t)
    if t.humanoid and t.humanoid.Health > 0 then
        t.humanoid:TakeDamage(t.humanoid.MaxHealth)
    end
end

local function damage_remote_method(t)
    local r = find_damage_remote()
    if not r then return damage_direct(t) end
    local hrp = get_hrp(LocalPlayer)
    if not hrp then return end
    pcall(function()
        if r:IsA("RemoteEvent") then
            r:FireServer(t.player.Character, 999999, hrp.Position)
        else
            r:InvokeServer(t.player.Character, 999999, hrp.Position)
        end
    end)
    damage_direct(t)
end

local function kill_all()
    local ts = get_all_targets()
    for _, t in ipairs(ts) do
        if CONFIG.use_remote then damage_remote_method(t) else damage_direct(t) end
    end
    return #ts
end

local function auto_pvp_tick()
    if not CONFIG.auto_pvp then return end
    local ts = get_all_targets()
    if #ts == 0 then return end
    local hrp = get_hrp(LocalPlayer)
    if not hrp then return end
    local closest, cd = nil, math.huge
    for _, t in ipairs(ts) do
        local d = (t.hrp.Position - hrp.Position).Magnitude
        if d < cd then closest, cd = t, d end
    end
    if closest then
        hrp.CFrame = closest.hrp.CFrame * CFrame.new(0, 0, 3)
        local c = LocalPlayer.Character
        if c then
            local tool = c:FindFirstChildWhichIsA("Tool")
            if tool then tool:Activate() end
        end
        if CONFIG.use_remote then damage_remote_method(closest) end
    end
end

task.spawn(function()
    while true do
        pcall(function()
            if CONFIG.kill_all then kill_all() end
            auto_pvp_tick()
        end)
        task.wait(CONFIG.attack_delay)
    end
end)

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "BF_PvP"
gui.Parent = game:GetService("CoreGui")
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 240, 0, 180)
frame.Position = UDim2.new(0, 10, 0, 10)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Parent = gui
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.Text = "PVP KILL-ALL — karpa v" .. VERSION
title.TextColor3 = Color3.fromRGB(255, 50, 50)
title.BackgroundTransparency = 1
title.Font = Enum.Font.Code
title.Parent = frame
local function mk(text, y, color, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -20, 0, 32)
    b.Position = UDim2.new(0, 10, 0, y)
    b.BackgroundColor3 = color
    b.TextColor3 = Color3.fromRGB(255, 255, 255)
    b.Font = Enum.Font.Code
    b.Text = text
    b.Parent = frame
    b.MouseButton1Click:Connect(cb)
    return b
end
mk("KILL ALL AGORA", 35, Color3.fromRGB(150, 20, 20), function()
    print("[karpa] killed " .. kill_all())
end)
local pb
pb = mk("AUTO PVP: OFF", 75, Color3.fromRGB(40, 40, 40), function()
    CONFIG.auto_pvp = not CONFIG.auto_pvp
    pb.Text = "AUTO PVP: " .. (CONFIG.auto_pvp and "ON" or "OFF")
    pb.BackgroundColor3 = CONFIG.auto_pvp and Color3.fromRGB(150, 20, 20) or Color3.fromRGB(40, 40, 40)
end)
local kb
kb = mk("KILL LOOP: OFF", 115, Color3.fromRGB(40, 40, 40), function()
    CONFIG.kill_all = not CONFIG.kill_all
    kb.Text = "KILL LOOP: " .. (CONFIG.kill_all and "ON" or "OFF")
    kb.BackgroundColor3 = CONFIG.kill_all and Color3.fromRGB(150, 20, 20) or Color3.fromRGB(40, 40, 40)
end)
