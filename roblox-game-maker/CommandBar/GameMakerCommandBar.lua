-- Ultimate Roblox Game Maker (URGM) - Command Bar Edition
-- Paste entire file into Roblox Studio Command Bar to define:
--   GameMaker(description :: string)
-- Then call, e.g.:
--   GameMaker("create an obby with 12 stages, coins, leaderstats for Coins and Wins, 3 spawns, grassy terrain, add sword")

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
    error("GameMaker: This script is intended for Roblox Studio only.")
end

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")

local function createFolder(parent: Instance, name: string): Folder
    local folder = Instance.new("Folder")
    folder.Name = name
    folder.Parent = parent
    return folder
end

local function ensureFolder(parent: Instance, name: string): Folder
    local existing = parent:FindFirstChild(name)
    if existing and existing:IsA("Folder") then
        return existing
    end
    return createFolder(parent, name)
end

local function findOrCreate(name: string, className: string, parent: Instance): Instance
    local existing = parent:FindFirstChild(name)
    if existing and existing.ClassName == className then
        return existing
    end
    local inst = Instance.new(className)
    inst.Name = name
    inst.Parent = parent
    return inst
end

local function printHeader(title: string)
    print("\n========== " .. title .. " ==========")
end

-- Safety guard: disallow explicit cloning/copying requests of existing games
local function violatesCopyright(prompt: string): boolean
    local lowered = string.lower(prompt)
    local blocked = {
        "copy ", "clone ", "replicate ", "rip ", "steal ", "recreate ", "remake ", "exactly like ", "1:1 ", "port of ", "a remake of "
    }
    for _, token in ipairs(blocked) do
        if string.find(lowered, token, 1, true) then
            return true
        end
    end
    return false
end

-- Utilities
local function withWaypoint(label: string, fn)
    ChangeHistoryService:SetWaypoint("Before " .. label)
    local ok, err = pcall(fn)
    if not ok then
        warn("GameMaker: " .. tostring(err))
        ChangeHistoryService:Undo()
        error("GameMaker failed: " .. tostring(err))
    end
    ChangeHistoryService:SetWaypoint("After " .. label)
end

local function toNumber(text: string?): number?
    if not text then return nil end
    local n = tonumber(text)
    return n
end

local function clamp(n: number, minN: number, maxN: number): number
    if n < minN then return minN end
    if n > maxN then return maxN end
    return n
end

-- Generators
local Generators = {}

function Generators.createObby(stages: number, startPosition: Vector3?)
    stages = clamp(stages or 10, 1, 200)
    local group = Instance.new("Folder")
    group.Name = "Obby"

    local x = 0
    local baseY = 10
    local spacing = 16
    local size = Vector3.new(12, 1, 12)

    local spawnFolder = Instance.new("Folder")
    spawnFolder.Name = "Checkpoints"
    spawnFolder.Parent = group

    for i = 1, stages do
        local platform = Instance.new("Part")
        platform.Size = size
        platform.Anchored = true
        platform.TopSurface = Enum.SurfaceType.Smooth
        platform.Color = Color3.fromHSV((i % 12) / 12, 0.7, 1)
        platform.Name = "Stage_" .. i
        platform.Position = Vector3.new(x, baseY + math.sin(i / 3) * 2, 0)
        platform.Parent = group

        if i % 4 == 0 then
            local killer = Instance.new("Part")
            killer.Size = Vector3.new(12, 1, 12)
            killer.Position = platform.Position + Vector3.new(0, 3, 0)
            killer.Anchored = true
            killer.Color = Color3.new(1, 0, 0)
            killer.Material = Enum.Material.Neon
            killer.Name = "KillBrick"
            killer.Parent = group
            killer.Touched:Connect(function(hit)
                local humanoid = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    humanoid.Health = 0
                end
            end)
        end

        if i % 5 == 0 then
            local spawn = Instance.new("SpawnLocation")
            spawn.Size = Vector3.new(6, 1, 6)
            spawn.Transparency = 0.2
            spawn.Anchored = true
            spawn.Position = platform.Position + Vector3.new(0, 2.5, 0)
            spawn.Name = "Checkpoint_" .. i
            spawn.Neutral = false
            spawn.Enabled = true
            spawn.Parent = spawnFolder
        end

        x += spacing
    end

    if startPosition then
        local offset = startPosition - group:GetExtentsSize() / 2
        for _, p in ipairs(group:GetChildren()) do
            if p:IsA("BasePart") or p:IsA("SpawnLocation") then
                p.Position += startPosition
            end
        end
    end

    return group
end

function Generators.addLeaderstats(statNames: {string})
    local scriptContainer = findOrCreate("Leaderstats", "Script", ServerScriptService)
    scriptContainer.Source = [[
local Players = game:GetService("Players")

local STAT_NAMES = {
]] .. table.concat((function()
        local lines = {}
        for _, name in ipairs(statNames) do
            table.insert(lines, string.format("    \"%s\",", name))
        end
        return lines
    end)(), "\n") .. [[
}

local function onPlayerAdded(player)
    local ls = Instance.new("Folder")
    ls.Name = "leaderstats"
    ls.Parent = player
    for _, statName in ipairs(STAT_NAMES) do
        local value = Instance.new("IntValue")
        value.Name = statName
        value.Value = 0
        value.Parent = ls
    end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
    onPlayerAdded(p)
end
]]
    return scriptContainer
end

function Generators.addCoins(count: number)
    count = clamp(count or 20, 1, 1000)
    local folder = Instance.new("Folder")
    folder.Name = "Coins"

    local radius = math.max(50, count * 2)
    for i = 1, count do
        local coin = Instance.new("Part")
        coin.Shape = Enum.PartType.Cylinder
        coin.Size = Vector3.new(2, 0.4, 2)
        coin.Orientation = Vector3.new(90, 0, 0)
        coin.Color = Color3.new(1, 0.85, 0.2)
        coin.Material = Enum.Material.Metal
        coin.Anchored = true
        coin.CanCollide = true
        coin.Name = "Coin"
        local angle = (i / count) * math.pi * 2
        coin.Position = Vector3.new(math.cos(angle) * radius, 6 + (i % 7), math.sin(angle) * radius)
        coin.Parent = folder

        local touchScript = Instance.new("Script")
        touchScript.Name = "CoinTouch"
        touchScript.Source = [[
local coin = script.Parent
local Debris = game:GetService("Debris")

local function onTouched(hit)
    local character = hit.Parent
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    local player = game.Players:GetPlayerFromCharacter(character)
    if not player then return end

    local ls = player:FindFirstChild("leaderstats")
    if not ls then return end
    local coins = ls:FindFirstChild("Coins") or ls:FindFirstChild("coins")
    if not coins then return end

    coins.Value += 1
    coin.Transparency = 1
    coin.CanTouch = false
    coin.CanCollide = false
    Debris:AddItem(coin, 0)
end

coin.Touched:Connect(onTouched)
]]
        touchScript.Parent = coin
    end

    return folder
end

function Generators.addSwordTool()
    local tool = Instance.new("Tool")
    tool.Name = "Sword"
    tool.RequiresHandle = true

    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.2, 4, 0.2)
    handle.Color = Color3.fromRGB(160, 160, 160)
    handle.Material = Enum.Material.Metal
    handle.CanCollide = false
    handle.Massless = true
    handle.Parent = tool

    local blade = Instance.new("Part")
    blade.Name = "Blade"
    blade.Size = Vector3.new(0.3, 5, 0.3)
    blade.Color = Color3.fromRGB(230, 230, 230)
    blade.Material = Enum.Material.Metal
    blade.CanCollide = false
    blade.Massless = true
    blade.CFrame = handle.CFrame * CFrame.new(0, 4.5, 0)
    blade.Parent = tool

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = handle
    weld.Part1 = blade
    weld.Parent = tool

    local serverScript = Instance.new("Script")
    serverScript.Name = "SwordServer"
    serverScript.Source = [[
local tool = script.Parent
local damage = 20
local swingCooldown = 0.6
local lastSwing = 0

local function onTouched(hit)
    local character = tool.Parent
    if not character then return end
    local player = game.Players:GetPlayerFromCharacter(character)
    if not player then return end

    local humanoid = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 and tick() - lastSwing < 1.5 then
        humanoid:TakeDamage(damage)
    end
end

local function onActivated()
    if tick() - lastSwing < swingCooldown then return end
    lastSwing = tick()
    local handle = tool:FindFirstChild("Handle")
    if handle then
        handle.Touched:Connect(onTouched)
        task.delay(0.25, function()
            -- small window where hits count
        end)
    end
end

tool.Activated:Connect(onActivated)
]]
    serverScript.Parent = tool

    return tool
end

function Generators.addSpawns(count: number)
    count = clamp(count or 4, 1, 50)
    local folder = Instance.new("Folder")
    folder.Name = "Spawns"

    local radius = math.max(16, count * 2)
    for i = 1, count do
        local sp = Instance.new("SpawnLocation")
        sp.Size = Vector3.new(6, 1, 6)
        sp.Color = Color3.fromRGB(120, 180, 255)
        sp.Transparency = 0.2
        sp.Anchored = true
        sp.Neutral = true
        sp.Enabled = true
        local angle = (i / count) * math.pi * 2
        sp.Position = Vector3.new(math.cos(angle) * radius, 5, math.sin(angle) * radius)
        sp.Name = "Spawn_" .. i
        sp.Parent = folder
    end

    return folder
end

function Generators.addTerrain(preset: string)
    preset = string.lower(preset or "grassy")
    local terrain = workspace.Terrain
    local baseSize = Vector3.new(256, 8, 256)
    local cframe = CFrame.new(0, 0, 0)

    terrain:Clear()

    local materialMap = {
        grassy = Enum.Material.Grass,
        grass = Enum.Material.Grass,
        desert = Enum.Material.Sand,
        sand = Enum.Material.Sand,
        snow = Enum.Material.Snow,
        lava = Enum.Material.Slate,
    }

    local mat = materialMap[preset] or Enum.Material.Grass
    terrain:FillBlock(cframe, baseSize, mat)

    if preset == "lava" then
        Lighting.Ambient = Color3.fromRGB(255, 120, 80)
        Lighting.OutdoorAmbient = Color3.fromRGB(120, 40, 20)
    end

    return terrain
end

function Generators.setLighting(timeOfDay: string)
    local lower = string.lower(timeOfDay or "day")
    if lower == "night" then
        Lighting.ClockTime = 22
        Lighting.Brightness = 1.5
        Lighting.Ambient = Color3.fromRGB(85, 85, 128)
        Lighting.OutdoorAmbient = Color3.fromRGB(55, 55, 85)
    else
        Lighting.ClockTime = 12
        Lighting.Brightness = 2.5
        Lighting.Ambient = Color3.fromRGB(180, 180, 180)
        Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
    end
end

function Generators.addDataStoreScaffold(statNames: {string})
    local s = findOrCreate("DataStoreScaffold", "Script", ServerScriptService)
    s.Source = [[
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local store = DataStoreService:GetDataStore("URGM_Stats_v1")
local STATS = {
]] .. table.concat((function()
        local lines = {}
        for _, name in ipairs(statNames) do
            table.insert(lines, string.format("    \"%s\",", name))
        end
        return lines
    end)(), "\n") .. [[
}

local function loadPlayer(player)
    local key = "player_" .. player.UserId
    local ok, data = pcall(function()
        return store:GetAsync(key)
    end)
    if ok and type(data) == "table" then
        local ls = player:FindFirstChild("leaderstats")
        if ls then
            for _, statName in ipairs(STATS) do
                local v = ls:FindFirstChild(statName)
                if v and type(data[statName]) == "number" then
                    v.Value = data[statName]
                end
            end
        end
    end
end

local function savePlayer(player)
    local key = "player_" .. player.UserId
    local ls = player:FindFirstChild("leaderstats")
    local data = {}
    if ls then
        for _, statName in ipairs(STATS) do
            local v = ls:FindFirstChild(statName)
            data[statName] = v and v.Value or 0
        end
    end
    pcall(function()
        store:SetAsync(key, data)
    end)
end

Players.PlayerAdded:Connect(loadPlayer)
Players.PlayerRemoving:Connect(savePlayer)
for _, p in ipairs(Players:GetPlayers()) do loadPlayer(p) end
]]
    return s
end

-- Interpreter: maps natural language to tasks
local function parsePrompt(prompt: string)
    local lower = string.lower(prompt)

    if violatesCopyright(lower) then
        error("Prompt appears to request copying/cloning an existing game. Please describe the features you want instead (e.g., 'obby with 20 stages, coins, sword').")
    end

    local plan = {
        obbyStages = nil,
        addCoins = false,
        coinCount = nil,
        leaderstats = {},
        spawns = nil,
        terrainPreset = nil,
        lighting = nil,
        addSword = false,
        addDataStore = false,
    }

    -- counts
    local num = lower:match("(%d+)%s*stages") or lower:match("(%d+)%s*stage") or lower:match("obby%s*with%s*(%d+)")
    plan.obbyStages = toNumber(num)

    local coinNum = lower:match("(%d+)%s*coins") or lower:match("coins%s*%((%d+)%)") or lower:match("coins:%s*(%d+)")
    plan.coinCount = toNumber(coinNum)

    local spawnsNum = lower:match("(%d+)%s*spawns?") or lower:match("spawns?%s*%((%d+)%)")
    plan.spawns = toNumber(spawnsNum)

    if lower:find("obby") or lower:find("parkour") then
        plan.obbyStages = plan.obbyStages or 10
    end

    if lower:find("coin") then
        plan.addCoins = true
        plan.coinCount = plan.coinCount or 20
    end

    if lower:find("leaderstats") then
        for name in lower:gmatch("leaderstats%s*for%s*([%w%s,]+)") do
            for stat in name:gmatch("[%w]+") do
                table.insert(plan.leaderstats, stat:sub(1, 1):upper() .. stat:sub(2))
            end
        end
        if #plan.leaderstats == 0 then
            plan.leaderstats = {"Coins"}
        end
    elseif lower:find("coins") or lower:find("wins") or lower:find("gems") then
        if lower:find("coins") then table.insert(plan.leaderstats, "Coins") end
        if lower:find("wins") then table.insert(plan.leaderstats, "Wins") end
        if lower:find("gems") then table.insert(plan.leaderstats, "Gems") end
    end

    if lower:find("sword") then
        plan.addSword = true
    end

    if lower:find("terrain") or lower:find("grassy") or lower:find("desert") or lower:find("snow") or lower:find("lava") then
        if lower:find("grassy") or lower:find("grass") then
            plan.terrainPreset = "grassy"
        elseif lower:find("desert") or lower:find("sand") then
            plan.terrainPreset = "desert"
        elseif lower:find("snow") then
            plan.terrainPreset = "snow"
        elseif lower:find("lava") then
            plan.terrainPreset = "lava"
        else
            plan.terrainPreset = "grassy"
        end
    end

    if lower:find("night") then
        plan.lighting = "night"
    elseif lower:find("day") then
        plan.lighting = "day"
    end

    if lower:find("datastore") or lower:find("save") then
        plan.addDataStore = true
        if #plan.leaderstats == 0 then
            plan.leaderstats = {"Coins"}
        end
    end

    return plan
end

local function applyPlan(plan)
    local created = {}

    -- Terrain first to avoid burying parts
    if plan.terrainPreset then
        withWaypoint("Terrain", function()
            Generators.addTerrain(plan.terrainPreset)
        end)
        table.insert(created, "Terrain: " .. plan.terrainPreset)
    end

    if plan.lighting then
        withWaypoint("Lighting", function()
            Generators.setLighting(plan.lighting)
        end)
        table.insert(created, "Lighting: " .. plan.lighting)
    end

    if plan.obbyStages then
        withWaypoint("Obby", function()
            local obby = Generators.createObby(plan.obbyStages)
            obby.Parent = workspace
        end)
        table.insert(created, string.format("Obby: %d stages", plan.obbyStages))
    end

    if plan.spawns then
        withWaypoint("Spawns", function()
            local spawns = Generators.addSpawns(plan.spawns)
            spawns.Parent = workspace
        end)
        table.insert(created, string.format("Spawns: %d", plan.spawns))
    end

    if plan.addCoins then
        withWaypoint("Coins", function()
            local coins = Generators.addCoins(plan.coinCount or 20)
            coins.Parent = workspace
        end)
        table.insert(created, string.format("Coins: %d", plan.coinCount or 20))
    end

    if #plan.leaderstats > 0 then
        withWaypoint("Leaderstats", function()
            Generators.addLeaderstats(plan.leaderstats)
        end)
        table.insert(created, "Leaderstats: " .. table.concat(plan.leaderstats, ", "))
    end

    if plan.addDataStore then
        withWaypoint("DataStore", function()
            Generators.addDataStoreScaffold(plan.leaderstats)
        end)
        table.insert(created, "DataStore scaffolding")
    end

    if plan.addSword then
        withWaypoint("Sword", function()
            local tool = Generators.addSwordTool()
            tool.Parent = game:GetService("StarterPack")
        end)
        table.insert(created, "Sword in StarterPack")
    end

    return created
end

_G.GameMaker = function(prompt: string)
    if typeof(prompt) ~= "string" or #prompt == 0 then
        warn("GameMaker: Please provide a non-empty description string.")
        return
    end

    printHeader("URGM: Planning")
    local plan = parsePrompt(prompt)
    print(plan.obbyStages and ("Obby stages: " .. tostring(plan.obbyStages)) or "No obby")
    print(plan.addCoins and ("Coins: " .. tostring(plan.coinCount or 20)) or "No coins")
    print(#plan.leaderstats > 0 and ("Leaderstats: " .. table.concat(plan.leaderstats, ", ")) or "No leaderstats")
    print(plan.spawns and ("Spawns: " .. tostring(plan.spawns)) or "No explicit spawns")
    print(plan.terrainPreset and ("Terrain: " .. plan.terrainPreset) or "No terrain preset")
    print(plan.lighting and ("Lighting: " .. plan.lighting) or "Default lighting")
    print(plan.addSword and "Sword: yes" or "Sword: no")
    print(plan.addDataStore and "DataStore: scaffold" or "DataStore: none")

    printHeader("URGM: Building")
    local summary = applyPlan(plan)

    printHeader("URGM: Summary")
    for _, s in ipairs(summary) do
        print("- " .. s)
    end
    print("Done. Use Ctrl+Z to undo steps if needed.")
end

print("GameMaker loaded. Call GameMaker(\"describe your game...\").")