-- blox_pvp.lua
-- Target: Blox Fruits (Roblox) | Runtime: Lua 5.1
-- Version: 1.9.0 (True Safe Zone Bypass)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    auto_pvp = false,
    attack_delay = 0.1,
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

-- Checagem real de PvP e SafeZone baseada em Atributos do Roblox
local function can_attack(target_player)
    -- 1. Se o cara tiver atributo "PvP" e estiver falso, ignora
    if target_player:GetAttribute("PvP") == false then return false end
    if target_player:GetAttribute("SafeZone") == true then return false end
    
    local char = target_player.Character
    if not char then return false end
    
    -- 2. Se a Humanoid estiver com proteção (Forcefield / Shield)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum:FindFirstChild("Forcefield") then return false end
    
    -- 3. Se o cara estiver num Team que bloqueia PvP (comum em Blox Fruits)
    if target_player.Team and (target_player.Team.Name:lower():find("safe") or target_player.Team.Name:lower():find("neutral")) then
        return false
    end
    
    -- 4. Raio de exclusão do Spawn principal (Ilha Inicial)
    local hrp = get_hrp(target_player)
    if hrp and (hrp.Position - Vector3.new(0, 50, 0)).Magnitude < 200 then
        return false 
    end

    return true -- Passou por todos os testes, pode matar
end

local function find_target()
    local closest, min_dist = nil, math.huge
    local my_hrp = get_hrp(LocalPlayer)
    if not my_hrp then return nil end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local h = get_humanoid(plr)
            local r = get_hrp(plr)
            if h and r and h.Health > 0 then
                if can_attack(plr) then -- Aplica o filtro PvP/SafeZone
                    local dist = (r.Position - my_hrp.Position).Magnitude
                    if dist < min_dist then
                        closest = {player = plr, humanoid = h, hrp = r}
                        min_dist = dist
                    end
                end
            end
        end
    end
    return closest
end

local function attack_target(target)
    equip_melee()
    local char = LocalPlayer.Character
    local my_hrp = get_hrp(LocalPlayer)
    if not char or not my_hrp then return end
    local tool = char:FindFirstChildWhichIsA("Tool")
    
    my_hrp.Anchored = true
    local pos = target.hrp.Position
    my_hrp.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0), pos)
    my_hrp.Anchored = false
    
    if tool then
        pcall(function() tool:Activate() end)
    end
    
    local r = ReplicatedStorage:FindFirstChild("CombatRemote", true) or ReplicatedStorage:FindFirstChild("Damage", true)
    if r then
        pcall(function() r:FireServer(target.player.Character) end)
    end
end

local function hunter_tick()
    if not CONFIG.auto_pvp then return end
    local target = find_target()
    if target then
        attack_target(target)
    end
end

task.spawn(function()
    while true do
        pcall(function()
            hunter_tick()
        end)
        task.wait(CONFIG.attack_delay)
    end
end)

-- ===== GUI =====
local gui = Instance.new("ScreenGui")
gui.Name = "MysticPvP"
gui.Parent = game:GetService("CoreGui")
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 240, 0, 180)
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

local ab
ab = mk("PLAYER HUNTER: OFF", 40, Color3.fromRGB(40, 40, 40), function()
    CONFIG.auto_pvp = not CONFIG.auto_pvp
    ab.Text = "PLAYER HUNTER: " .. (CONFIG.auto_pvp and "ON" or "OFF")
    ab.BackgroundColor3 = CONFIG.auto_pvp and Color3.fromRGB(180, 50, 255) or Color3.fromRGB(40, 40, 40)
end)

local eb
eb = mk("AUTO MELEE: ON", 85, Color3.fromRGB(30, 100, 30), function()
    CONFIG.auto_equip = not CONFIG.auto_equip
    eb.Text = "AUTO MELEE: " .. (CONFIG.auto_equip and "ON" or "OFF")
    eb.BackgroundColor3 = CONFIG.auto_equip and Color3.fromRGB(30, 100, 30) or Color3.fromRGB(40, 40, 40)
end)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 30)
status.Position = UDim2.new(0, 10, 0, 130)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(150, 150, 150)
status.Font = Enum.Font.Code
status.TextSize = 12
status.Text = "Procurando alvos..."
status.Parent = frame

task.spawn(function()
    while task.wait(1) do
        if CONFIG.auto_pvp then
            local t = find_target()
            if t then
                status.Text = "Atacando: " .. t.player.Name
                status.TextColor3 = Color3.fromRGB(255, 100, 100)
            else
                status.Text = "Nenhum alvo liberado no mapa"
                status.TextColor3 = Color3.fromRGB(150, 150, 150)
            end
        else
            status.Text = "Hunter Desligado"
            status.TextColor3 = Color3.fromRGB(150, 150, 150)
        end
    end
end)
