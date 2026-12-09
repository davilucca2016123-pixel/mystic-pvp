-- blox_pvp.lua
-- Target: Blox Fruits (Roblox) | Runtime: Lua 5.1
-- Version: 6.0.0 (The Definitive Hunter)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    auto_pvp = false,
    auto_equip = true,
    walk_range = 18,
}

local current_target = nil
local jump_connection = nil

-- ==========================================
-- ZONAS SEGURAS (Coordenadas exatas do mapa)
-- ==========================================
local SAFE_ZONES = {
    -- Centro do Spawn (First Sea)
    {center = Vector3.new(0, 50, 0), size = Vector3.new(500, 300, 500)},
    -- Café (First Sea)
    {center = Vector3.new(-750, 50, -750), size = Vector3.new(300, 300, 300)},
    -- Mansão (First Sea)
    {center = Vector3.new(1250, 150, 1250), size = Vector3.new(400, 400, 400)},
}

local function is_in_safe_zone(pos)
    for _, zone in ipairs(SAFE_ZONES) do
        local relative = pos - zone.center
        local half = zone.size / 2
        if math.abs(relative.X) <= half.X and math.abs(relative.Y) <= half.Y and math.abs(relative.Z) <= half.Z then
            return true
        end
    end
    return false
end
-- ==========================================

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

-- Checagem blindada de PvP e Safe Zone
local function can_attack(target_player)
    local char = target_player.Character
    if not char then return false end
    
    local hum = get_humanoid(target_player)
    if not hum or hum.Health <= 0 then return false end
    
    -- 1. Filtro de Team (Neutral = Safe Zone)
    if target_player.Team and target_player.Team.Name == "Neutral" then return false end
    
    -- 2. Filtro de Atributo (se o jogo usa)
    if target_player:GetAttribute("PvP") == false then return false end
    
    -- 3. Filtro de Coordenada (Safe Zones manuais)
    local hrp = get_hrp(target_player)
    if hrp and is_in_safe_zone(hrp.Position) then return false end

    return true -- Pode atacar
end

local function find_target()
    local closest, min_dist = nil, math.huge
    local my_hrp = get_hrp(LocalPlayer)
    if not my_hrp then return nil end
    
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local h = get_humanoid(plr)
            local r = get_hrp(plr)
            if h and r and can_attack(plr) then
                local dist = (r.Position - my_hrp.Position).Magnitude
                if dist < min_dist then
                    closest = {player = plr, humanoid = h, hrp = r}
                    min_dist = dist
                end
            end
        end
    end
    return closest
end

local function stop_moving()
    local my_hum = get_humanoid(LocalPlayer)
    local my_hrp = get_hrp(LocalPlayer)
    if my_hum and my_hrp then my_hum:MoveTo(my_hrp.Position) end
    if jump_connection then
        jump_connection:Disconnect()
        jump_connection = nil
    end
end

local function hunter_tick()
    if not CONFIG.auto_pvp then 
        if current_target then
            current_target = nil
            stop_moving()
        end
        return 
    end
    
    local target = find_target()
    if not target then
        if current_target then
            current_target = nil
            stop_moving()
        end
        return
    end
    
    local my_hrp = get_hrp(LocalPlayer)
    local my_hum = get_humanoid(LocalPlayer)
    local char = LocalPlayer.Character
    
    if not my_hrp or not my_hum or not char then return end
    
    local dist = (target.hrp.Position - my_hrp.Position).Magnitude
    
    if dist > CONFIG.walk_range then
        -- CORRER E PULAR (O "TUIM")
        if current_target ~= target.player then
            current_target = target.player
            if jump_connection then jump_connection:Disconnect() end
            
            -- Loop de pulo paralelo pra n travar a movimentação
            jump_connection = task.spawn(function()
                while current_target == target.player do
                    if my_hum then my_hum.Jump = true end
                    task.wait(0.4) 
                end
            end)
        end
        
        -- O segredo pra n travar: MoveTo a cada 0.1s
        my_hum:MoveTo(target.hrp.Position)
        
    else
        -- CHEGOU NO ALVO, HORA DO HIT
        if current_target then
            current_target = nil
            stop_moving()
        end
        
        equip_melee()
        my_hrp.CFrame = CFrame.new(my_hrp.Position, target.hrp.Position)
        
        local tool = char:FindFirstChildWhichIsA("Tool")
        if tool then
            pcall(function() tool:Activate() end)
        end
        
        local r = ReplicatedStorage:FindFirstChild("CombatRemote", true) or ReplicatedStorage:FindFirstChild("Damage", true)
        if r then
            pcall(function() r:FireServer(target.player.Character) end)
        end
    end
end

task.spawn(function()
    while true do
        pcall(function() hunter_tick() end)
        task.wait(0.1)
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
                status.Text = "Indo atrás de: " .. t.player.Name
                status.TextColor3 = Color3.fromRGB(255, 100, 100)
            else
                status.Text = "Nenhum alvo no mapa"
                status.TextColor3 = Color3.fromRGB(150, 150, 150)
            end
        else
            status.Text = "Hunter Desligado"
            status.TextColor3 = Color3.fromRGB(150, 150, 150)
        end
    end
end)
