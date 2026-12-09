-- blox_pvp.lua
-- Target: Blox Fruits (Roblox) | Runtime: Lua 5.1
-- Version: 1.2.0 (Real Kill Aura + Auto Melee)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    kill_all = false,
    auto_pvp = false, -- Agora atua como Kill Aura Toggle
    aura_range = 25,  -- Raio do Kill Aura em studs
    attack_delay = 0.1,
    use_remote = true,
    auto_equip = true,
}

local function get_hrp(plr)
    local c = plr.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function get_humanoid(plr)
    local c = plr.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end

-- Trava de segurança: Evita que você tome dano ou morra
local function anti_self_damage()
    task.spawn(function()
        while task.wait(0.2) do
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health < hum.MaxHealth then
                hum.Health = hum.MaxHealth 
            end
        end
    end)
end
anti_self_damage()

-- Auto equipar estilo de luta (Melee)
local function equip_melee()
    if not CONFIG.auto_equip then return end
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char or not backpack then return end
    
    local equipped = char:FindFirstChildWhichIsA("Tool")
    if equipped then return end 
    
    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") and (item.Name:lower():find("melee") or item.Name:lower():find("combat")) then
            item.Parent = char
            break
        end
    end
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
    if t.humanoid and t.humanoid.Health > 0 and t.player ~= LocalPlayer then
        t.humanoid:TakeDamage(t.humanoid.MaxHealth)
    end
end

local function damage_remote_method(t)
    if t.player == LocalPlayer then return end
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

-- Lógica do Kill Aura Real
local function kill_aura_tick()
    if not CONFIG.auto_pvp then return end
    equip_melee()
    
    local hrp = get_hrp(LocalPlayer)
    if not hrp then return end
    
    local targets = get_all_targets()
    if #targets == 0 then return end
    
    local char = LocalPlayer.Character
    local tool = char and char:FindFirstChildWhichIsA("Tool")

    for _, t in ipairs(targets) do
        local dist = (t.hrp.Position - hrp.Position).Magnitude
        if dist <= CONFIG.aura_range then
            -- Se tiver arma equipada, ataca (o server processa o hit)
            if tool then 
                tool:Activate() 
            end
            -- Força o dano via remote pra garantir a morte
            if CONFIG.use_remote then 
                damage_remote_method(t) 
            end
        end
    end
end

task.spawn(function()
    while true do
        pcall(function()
            if CONFIG.kill_all then kill_all() end
            kill_aura_tick()
        end)
        task.wait(CONFIG.attack_delay)
    end
end)

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "BF_PvP"
gui.Parent = game:GetService("CoreGui")
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 240, 0, 210)
frame.Position = UDim2.new(0, 10, 0, 10)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Parent = gui
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.Text = "KILL AURA — karpa v1.2"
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

local ab
ab = mk("KILL AURA: OFF", 75, Color3.fromRGB(40, 40, 40), function()
    CONFIG.auto_pvp = not CONFIG.auto_pvp
    ab.Text = "KILL AURA: " .. (CONFIG.auto_pvp and "ON" or "OFF")
    ab.BackgroundColor3 = CONFIG.auto_pvp and Color3.fromRGB(150, 20, 20) or Color3.fromRGB(40, 40, 40)
end)

local kb
kb = mk("KILL LOOP: OFF", 115, Color3.fromRGB(40, 40, 40), function()
    CONFIG.kill_all = not CONFIG.kill_all
    kb.Text = "KILL LOOP: " .. (CONFIG.kill_all and "ON" or "OFF")
    kb.BackgroundColor3 = CONFIG.kill_all and Color3.fromRGB(150, 20, 20) or Color3.fromRGB(40, 40, 40)
end)

local eb
eb = mk("AUTO MELEE: ON", 155, Color3.fromRGB(30, 100, 30), function()
    CONFIG.auto_equip = not CONFIG.auto_equip
    eb.Text = "AUTO MELEE: " .. (CONFIG.auto_equip and "ON" or "OFF")
    eb.BackgroundColor3 = CONFIG.auto_equip and Color3.fromRGB(30, 100, 30) or Color3.fromRGB(40, 40, 40)
end)
