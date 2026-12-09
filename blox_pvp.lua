-- blox_pvp.lua
-- Target: Blox Fruits (Roblox) | Runtime: Lua 5.1
-- Version: 1.0.0 (sem key)
local VERSION = "1.0.0"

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
