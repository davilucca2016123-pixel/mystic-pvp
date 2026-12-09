-- blox_pvp.lua
-- Target: Blox Fruits (Roblox) | Runtime: Lua 5.1
-- Version: 1.8.0 (Safe Zone Bypass Fix)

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

-- NOVA CHECAGEM DE SAFE ZONE (Bypass via Combate/Estado do Player)
local function is_safe(target_player)
    local char = target_player.Character
    if not char then return true end
    
    -- 1. Se o cara estiver com a tag de PvP desligada (CombatTag)
    -- No Blox Fruits, quando você está na safe zone, você não tem a tag de combate ativa.
    local combat_tag = char:FindFirstChild("CombatTag") or char:FindFirstChild("InCombat")
    if combat_tag then return false end -- Se tem a tag, pode matar!
    
    -- 2. Se o cara tiver alguma parte invisível que indica proteção (força/escudo)
    if char:FindFirstChild("Forcefield") or char:FindFirstChild("Protection") then return true end
    
    -- 3. Verifica se ele está em ilhas iniciais (Spawn) -- Geralmente Y alto e perto do centro
    local hrp = get_hrp(target_player)
    if hrp then
        -- Se o cara estiver muito perto do spawn padrão (0, 50, 0) em qualquer raio, ignora
        if (hrp.Position - Vector3.new(0, 50, 0)).Magnitude < 150 then
            return true
        end
    end
    
    -- Se passou por tudo, ele NÃO está seguro
    return false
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
                -- Só ataca se NÃO estiver seguro
                if not is_safe(plr) then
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
                status.Text = "Nenhum alvo fora da SafeZone"
                status.TextColor3 = Color3.fromRGB(150, 150, 150)
            end
        else
            status.Text = "Hunter Desligado"
            status.TextColor3 = Color3.fromRGB(150, 150, 150)
        end
    end
end)
