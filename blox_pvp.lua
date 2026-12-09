-- blox_pvp.lua
-- Target: Blox Fruits (Roblox) | Runtime: Lua 5.1
-- Version: 1.6.0 (Teleport Fix)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    kill_all = false,
    auto_pvp = false,
    aura_range = 40,
    attack_delay = 0.05,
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

local function equip_melee()
    if not CONFIG.auto_equip then return end
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char or not backpack then return end
    local equipped = char:FindFirstChildWhichIsA("Tool")
    if equipped then return end
    
    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") and (item.Name:lower():find("melee") or item.Name:lower():find("combat") or item.Name:lower():find("sword")) then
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

-- Nova função de ataque com teleporte forçado
local function attack_target(target)
    equip_melee()
    local char = LocalPlayer.Character
    local my_hrp = get_hrp(LocalPlayer)
    if not char or not my_hrp then return end
    local tool = char:FindFirstChildWhichIsA("Tool")
    
    -- 1. Bloqueia a física pra forçar o teleporte
    my_hrp.Anchored = true
    
    -- 2. Teleporta pra cima do cara (colado)
    local pos = target.hrp.Position
    my_hrp.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0), pos)
    
    -- 3. Libera a física (deixa o Roblox calcular o impacto)
    my_hrp.Anchored = false
    
    -- 4. Ativa a arma no mesmo tick
    if tool then
        pcall(function() tool:Activate() end)
    end
    
    -- 5. Dispara o Remote de combate extra
    local r = ReplicatedStorage:FindFirstChild("CombatRemote", true) or ReplicatedStorage:FindFirstChild("Damage", true)
    if r then
        pcall(function() r:FireServer(target.player.Character) end)
    end
end

local function kill_all()
    local ts = get_all_targets()
    for _, t in ipairs(ts) do
        attack_target(t)
    end
    return #ts
end

local function kill_aura_tick()
    if not CONFIG.auto_pvp then return end
    local my_hrp = get_hrp(LocalPlayer)
    if not my_hrp then return end
    
    local targets = get_all_targets()
    if #targets == 0 then return end

    for _, t in ipairs(targets) do
        local dist = (t.hrp.Position - my_hrp.Position).Magnitude
        if dist <= CONFIG.aura_range then
            attack_target(t)
            break -- Bate em um por vez pra não dar erro de física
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
gui.Name = "MysticPvP"
gui.Parent = game:GetService("CoreGui")
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 240, 0, 210)
frame.Position = UDim2.new(0, 10, 0, 10)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
frame.BorderSizePixel = 0
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.Text = "MYSTIC PVP"
title.TextColor3 = Color3.fromRGB(180, 50, 255)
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
    print("[MYSTIC PVP] killed " .. kill_all())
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
