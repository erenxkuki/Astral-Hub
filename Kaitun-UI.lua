--[[
   Lcs thanks for inspiring
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

local Player = Players.LocalPlayer
local replicated = ReplicatedStorage

--// World Detection (Fixed & Made Robust)
local function DetectWorld()
    local placeId = game.PlaceId
    if placeId == 2753915549 then return 1 end
    if placeId == 4442274628 then return 2 end
    if placeId == 7449423635 then return 3 end
    
    -- Fallback if PlaceId is modified (e.g., custom server/copy)
    local map = Workspace:FindFirstChild("Map")
    if map then
        if map:FindFirstChild("Dressrosa") or map:FindFirstChild("Cafe") then return 2 end
        if map:FindFirstChild("PortTown") or map:FindFirstChild("Mansion") then return 3 end
    end
    return 1
end

local currentWorld = DetectWorld()
local World1 = currentWorld == 1
local World2 = currentWorld == 2
local World3 = currentWorld == 3

--// UI Setup (Remastered)
if CoreGui:FindFirstChild("AstralFarmUI") then
    CoreGui.AstralFarmUI:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AstralFarmUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 320, 0, 110)
MainFrame.Position = UDim2.new(0.5, -160, 0, 20)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = MainFrame

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(0, 200, 255)
UIStroke.Thickness = 2
UIStroke.Parent = MainFrame

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, 0, 0, 30)
TitleLabel.Position = UDim2.new(0, 0, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "ASTRAL ARCHITECT V2"
TitleLabel.TextColor3 = Color3.fromRGB(0, 200, 255)
TitleLabel.Font = Enum.Font.GothamBlack
TitleLabel.TextSize = 16
TitleLabel.Parent = MainFrame

local Divider = Instance.new("Frame")
Divider.Size = UDim2.new(0.9, 0, 0, 2)
Divider.Position = UDim2.new(0.05, 0, 0, 30)
Divider.BackgroundColor3 = Color3.fromRGB(0, 200, 255)
Divider.BorderSizePixel = 0
Divider.Parent = MainFrame

local LevelLabel = Instance.new("TextLabel")
LevelLabel.Size = UDim2.new(0.9, 0, 0, 25)
LevelLabel.Position = UDim2.new(0.05, 0, 0, 40)
LevelLabel.BackgroundTransparency = 1
LevelLabel.Text = "Level: Loading..."
LevelLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
LevelLabel.Font = Enum.Font.GothamBold
LevelLabel.TextSize = 14
LevelLabel.TextXAlignment = Enum.TextXAlignment.Left
LevelLabel.Parent = MainFrame

local TargetLabel = Instance.new("TextLabel")
TargetLabel.Size = UDim2.new(0.9, 0, 0, 25)
TargetLabel.Position = UDim2.new(0.05, 0, 0, 70)
TargetLabel.BackgroundTransparency = 1
TargetLabel.Text = "Target: Loading..."
TargetLabel.TextColor3 = Color3.fromRGB(150, 255, 150)
TargetLabel.Font = Enum.Font.GothamSemibold
TargetLabel.TextSize = 14
TargetLabel.TextXAlignment = Enum.TextXAlignment.Left
TargetLabel.Parent = MainFrame

local ErrorLabel = Instance.new("TextLabel")
ErrorLabel.Size = UDim2.new(0, 400, 0, 50)
ErrorLabel.Position = UDim2.new(0.5, -200, 0.9, 0)
ErrorLabel.BackgroundColor3 = Color3.fromRGB(40, 10, 10)
ErrorLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
ErrorLabel.Text = ""
ErrorLabel.TextScaled = true
ErrorLabel.Font = Enum.Font.GothamBold
ErrorLabel.Visible = false
ErrorLabel.Parent = ScreenGui

local ErrorCorner = Instance.new("UICorner")
ErrorCorner.CornerRadius = UDim.new(0, 8)
ErrorCorner.Parent = ErrorLabel

local function ShowError(err: string)
    ErrorLabel.Text = "ERROR: " .. tostring(err)
    ErrorLabel.Visible = true
    task.delay(5, function()
        ErrorLabel.Visible = false
    end)
end

--// Fast Attack System
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Net = Modules:WaitForChild("Net")
local RegisterAttack = Net:WaitForChild("RE/RegisterAttack")
local RegisterHit = Net:WaitForChild("RE/RegisterHit")
local ShootGunEvent = Net:WaitForChild("RE/ShootGunEvent")
local GunValidator = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Validator2")
local AttackConfig = {
    AttackDistance = 65,
    AttackMobs = true,
    AttackPlayers = false,
    AttackCooldown = 0.05,
    ComboResetTime = 0.05,
    MaxCombo = 2,
    HitboxLimbs = {"RightLowerArm", "RightUpperArm", "LeftLowerArm", "LeftUpperArm", "RightHand", "LeftHand"},
    AutoClickEnabled = true
}

local SUCCESS_FLAGS, COMBAT_REMOTE_THREAD = pcall(function()
    return require(Modules.Flags).COMBAT_REMOTE_THREAD or false
end)
local SUCCESS_HIT, HIT_FUNCTION = pcall(function()
    return (getmenv or getsenv)(Net)._G.SendHitsToServer
end)

local FastAttack = {}
FastAttack.__index = FastAttack
function FastAttack.new()
    local self = setmetatable({
        Debounce = 0,
        ComboDebounce = 0,
        ShootDebounce = 0,
        M1Combo = 0,
        EnemyRootPart = nil,
        Connections = {},
        Overheat = {Dragonstorm = {MaxOverheat = 3, Cooldown = 0, TotalOverheat = 0, Distance = 350, Shooting = false}},
        ShootsPerTarget = {["Dual Flintlock"] = 2},
        SpecialShoots = {["Skull Guitar"] = "TAP", ["Bazooka"] = "Position", ["Cannon"] = "Position", ["Dragonstorm"] = "Overheat"}
    }, FastAttack)    
    pcall(function()
        self.CombatFlags = require(Modules.Flags).COMBAT_REMOTE_THREAD
        self.ShootFunction = getupvalue(require(ReplicatedStorage.Controllers.CombatController).Attack, 9)
    end)    
    return self
end
function FastAttack:IsEntityAlive(entity)
    local humanoid = entity and entity:FindFirstChild("Humanoid")
    return humanoid and humanoid.Health > 0
end
function FastAttack:CheckStun(Character, Humanoid, ToolTip)
    local Stun = Character:FindFirstChild("Stun")
    local Busy = Character:FindFirstChild("Busy")
    if Humanoid.Sit and (ToolTip == "Sword" or ToolTip == "Melee" or ToolTip == "Blox Fruit") then
        return false
    elseif Stun and Stun.Value > 0 or Busy and Busy.Value then
        return false
    end
    return true
end
function FastAttack:GetBladeHits(Character, Distance)
    local Position = Character:GetPivot().Position
    local BladeHits = {}
    Distance = Distance or AttackConfig.AttackDistance    
    local function ProcessTargets(Folder, CanAttack)
        for _, Enemy in ipairs(Folder:GetChildren()) do
            pcall(function()
                if Enemy ~= Character and self:IsEntityAlive(Enemy) then
                    local BasePart = Enemy:FindFirstChild(AttackConfig.HitboxLimbs[math.random(#AttackConfig.HitboxLimbs)]) or Enemy:FindFirstChild("HumanoidRootPart")
                    if BasePart and (Position - BasePart.Position).Magnitude <= Distance then
                        if not self.EnemyRootPart then
                            self.EnemyRootPart = BasePart
                        else
                            table.insert(BladeHits, {Enemy, BasePart})
                        end
                    end
                end
            end)
        end
    end    
    if AttackConfig.AttackMobs then pcall(ProcessTargets, Workspace.Enemies) end
    if AttackConfig.AttackPlayers then pcall(ProcessTargets, Workspace.Characters, true) end    
    return BladeHits
end
function FastAttack:GetClosestEnemy(Character, Distance)
    local BladeHits = self:GetBladeHits(Character, Distance)
    local Closest, MinDistance = nil, math.huge 
    for _, Hit in ipairs(BladeHits) do
        local Magnitude = (Character:GetPivot().Position - Hit[2].Position).Magnitude
        if Magnitude < MinDistance then
            MinDistance = Magnitude
            Closest = Hit[2]
        end
    end
    return Closest
end
function FastAttack:GetCombo()
    local Combo = (tick() - self.ComboDebounce) <= AttackConfig.ComboResetTime and self.M1Combo or 0
    Combo = Combo >= AttackConfig.MaxCombo and 1 or Combo + 1
    self.ComboDebounce = tick()
    self.M1Combo = Combo
    return Combo
end
function FastAttack:ShootInTarget(TargetPosition)
    local Character = Player.Character
    if not self:IsEntityAlive(Character) then return end
    
    local Equipped = Character:FindFirstChildOfClass("Tool")
    if not Equipped or Equipped.ToolTip ~= "Gun" then return end    
    local Cooldown = Equipped:FindFirstChild("Cooldown") and Equipped.Cooldown.Value or 0.3
    if (tick() - self.ShootDebounce) < Cooldown then return end    
    local ShootType = self.SpecialShoots[Equipped.Name] or "Normal"
    if ShootType == "Position" or (ShootType == "TAP" and Equipped:FindFirstChild("RemoteEvent")) then
        Equipped:SetAttribute("LocalTotalShots", (Equipped:GetAttribute("LocalTotalShots") or 0) + 1)
        GunValidator:FireServer(self:GetValidator2())        
        if ShootType == "TAP" then
            Equipped.RemoteEvent:FireServer("TAP", TargetPosition)
        else
            ShootGunEvent:FireServer(TargetPosition)
        end
        self.ShootDebounce = tick()
    else
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
        task.wait(0.05)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
        self.ShootDebounce = tick()
    end
end
function FastAttack:GetValidator2()
    if not self.ShootFunction then return 0, 0 end
    local success, v1 = pcall(getupvalue, self.ShootFunction, 15)
    if not success then return 0, 0 end
    local v2 = getupvalue(self.ShootFunction, 13)
    local v3 = getupvalue(self.ShootFunction, 16)
    local v4 = getupvalue(self.ShootFunction, 17)
    local v5 = getupvalue(self.ShootFunction, 14)
    local v6 = getupvalue(self.ShootFunction, 12)
    local v7 = getupvalue(self.ShootFunction, 18)
    
    local v8 = v6 * v2
    local v9 = (v5 * v2 + v6 * v1) % v3
    v9 = (v9 * v3 + v8) % v4
    v5 = math.floor(v9 / v3)
    v6 = v9 - v5 * v3
    v7 = v7 + 1    
    setupvalue(self.ShootFunction, 15, v1)
    setupvalue(self.ShootFunction, 13, v2)
    setupvalue(self.ShootFunction, 16, v3)
    setupvalue(self.ShootFunction, 17, v4)
    setupvalue(self.ShootFunction, 14, v5)
    setupvalue(self.ShootFunction, 12, v6)
    setupvalue(self.ShootFunction, 18, v7)
    
    return math.floor(v9 / v4 * 16777215), v7
end
function FastAttack:UseNormalClick(Character, Humanoid, Cooldown)
    self.EnemyRootPart = nil
    local BladeHits = self:GetBladeHits(Character)
    
    if self.EnemyRootPart then
        RegisterAttack:FireServer(Cooldown)
        if COMBAT_REMOTE_THREAD and HIT_FUNCTION then
            HIT_FUNCTION(self.EnemyRootPart, BladeHits)
        else
            RegisterHit:FireServer(self.EnemyRootPart, BladeHits)
        end
    end
end
function FastAttack:UseFruitM1(Character, Equipped, Combo)
    local Targets = self:GetBladeHits(Character)
    if not Targets[1] then return end
    
    local Direction = (Targets[1][2].Position - Character:GetPivot().Position).Unit
    Equipped.LeftClickRemote:FireServer(Direction, Combo)
end
function FastAttack:Attack()
    if not AttackConfig.AutoClickEnabled or (tick() - self.Debounce) < AttackConfig.AttackCooldown then return end
    local Character = Player.Character
    if not Character or not self:IsEntityAlive(Character) then return end
    
    local Humanoid = Character.Humanoid
    local Equipped = Character:FindFirstChildOfClass("Tool")
    if not Equipped then return end
    
    local ToolTip = Equipped.ToolTip
    if not table.find({"Melee", "Blox Fruit", "Sword", "Gun"}, ToolTip) then return end
    
    local Cooldown = Equipped:FindFirstChild("Cooldown") and Equipped.Cooldown.Value or AttackConfig.AttackCooldown
    if not self:CheckStun(Character, Humanoid, ToolTip) then return end
    
    local Combo = self:GetCombo()
    Cooldown = Cooldown + (Combo >= AttackConfig.MaxCombo and 0.05 or 0)
    self.Debounce = Combo >= AttackConfig.MaxCombo and ToolTip ~= "Gun" and (tick() + 0.05) or tick()
    
    if ToolTip == "Blox Fruit" and Equipped:FindFirstChild("LeftClickRemote") then
        self:UseFruitM1(Character, Equipped, Combo)
    elseif ToolTip == "Gun" then
        local Target = self:GetClosestEnemy(Character, 120)
        if Target then
            self:ShootInTarget(Target.Position)
        end
    else
        self:UseNormalClick(Character, Humanoid, Cooldown)
    end
end

local AttackInstance = FastAttack.new()
table.insert(AttackInstance.Connections, RunService.Stepped:Connect(function()
    AttackInstance:Attack()
end))

--// Quest Data System (Fully Fixed & Updated)
local function GetQuestData()
    local levelObj = Player:WaitForChild("Data"):WaitForChild("Level")
    local Level = levelObj.Value
    local TeamSelf = Player.Team and Player.Team.Name or "Pirates"
    
    local Mon, Qname, Qdata, NameMon, PosQ, PosM, Entrance

    if World1 then
        if Level < 10 then
            if TeamSelf == "Marines" then
                Mon, Qname, Qdata, NameMon = "Trainee", "MarineQuest", 1, "Trainee"
                PosQ = CFrame.new(-2864, 41, 2200)
            else
                Mon, Qname, Qdata, NameMon = "Bandit", "BanditQuest1", 1, "Bandit"
                PosQ = CFrame.new(1038, 41, 1576)
            end
        elseif Level >= 10 and Level < 15 then
            Mon, Qname, Qdata, NameMon = "Monkey", "JungleQuest", 1, "Monkey"
            PosQ = CFrame.new(-1448, 50, 63)
        elseif Level >= 15 and Level < 30 then
            Mon, Qname, Qdata, NameMon = "Gorilla", "JungleQuest", 2, "Gorilla"
            PosQ = CFrame.new(-1142, 40, -515)
        elseif Level >= 30 and Level < 40 then
            Mon, Qname, Qdata, NameMon = "Pirate", "BuggyQuest1", 1, "Pirate"
            PosQ = CFrame.new(-1201, 40, 3857)
        elseif Level >= 40 and Level < 60 then
            Mon, Qname, Qdata, NameMon = "Brute", "BuggyQuest1", 2, "Brute"
            PosQ = CFrame.new(-1387, 24, 4100)
        elseif Level >= 60 and Level < 75 then
            Mon, Qname, Qdata, NameMon = "Desert Bandit", "DesertQuest", 1, "Desert Bandit"
            PosQ = CFrame.new(984, 16, 4417)
        elseif Level >= 75 and Level < 90 then
            Mon, Qname, Qdata, NameMon = "Desert Officer", "DesertQuest", 2, "Desert Officer"
            PosQ = CFrame.new(1547, 14, 4381)
        elseif Level >= 90 and Level < 100 then
            Mon, Qname, Qdata, NameMon = "Snow Bandit", "SnowQuest", 1, "Snow Bandit"
            PosQ = CFrame.new(1356, 105, -1328)
        elseif Level >= 100 and Level < 120 then
            Mon, Qname, Qdata, NameMon = "Snowman", "SnowQuest", 2, "Snowman"
            PosQ = CFrame.new(1218, 138, -1488)
        elseif Level >= 120 and Level < 150 then
            Mon, Qname, Qdata, NameMon = "Chief Petty Officer", "MarineQuest2", 1, "Chief Petty Officer"
            PosQ = CFrame.new(-4931, 65, 4121)
        elseif Level >= 150 and Level < 175 then
            Mon, Qname, Qdata, NameMon = "Sky Bandit", "SkyQuest", 1, "Sky Bandit"
            PosQ = CFrame.new(-4955, 365, -2908)
        elseif Level >= 175 and Level < 190 then
            Mon, Qname, Qdata, NameMon = "Dark Master", "SkyQuest", 2, "Dark Master"
            PosQ = CFrame.new(-5148, 439, -2332)
        elseif Level >= 190 and Level < 210 then
            Mon, Qname, Qdata, NameMon = "Prisoner", "PrisonerQuest", 1, "Prisoner"
            PosQ = CFrame.new(4937, 0, 649)
        elseif Level >= 210 and Level < 250 then
            Mon, Qname, Qdata, NameMon = "Dangerous Prisoner", "PrisonerQuest", 2, "Dangerous Prisoner"
            PosQ = CFrame.new(5099, 0, 1055)
        elseif Level >= 250 and Level < 275 then
            Mon, Qname, Qdata, NameMon = "Toga Warrior", "ColosseumQuest", 1, "Toga Warrior"
            PosQ = CFrame.new(-1872, 49, -2913)
        elseif Level >= 275 and Level < 300 then
            Mon, Qname, Qdata, NameMon = "Gladiator", "ColosseumQuest", 2, "Gladiator"
            PosQ = CFrame.new(-1521, 81, -3066)
        elseif Level >= 300 and Level < 325 then
            Mon, Qname, Qdata, NameMon = "Military Soldier", "MagmaQuest", 1, "Military Soldier"
            PosQ = CFrame.new(-5369, 61, 8556)
        elseif Level >= 325 and Level < 375 then
            Mon, Qname, Qdata, NameMon = "Military Spy", "MagmaQuest", 2, "Military Spy"
            PosQ = CFrame.new(-5787, 75, 8651)
        elseif Level >= 375 and Level < 400 then
            Mon, Qname, Qdata, NameMon = "Fishman Warrior", "FishmanQuest", 1, "Fishman Warrior"
            PosQ = CFrame.new(60844, 98, 1298)
        elseif Level >= 400 and Level < 450 then
            Mon, Qname, Qdata, NameMon = "Fishman Commando", "FishmanQuest", 2, "Fishman Commando"
            PosQ = CFrame.new(61738, 64, 1433)
        elseif Level >= 450 and Level < 475 then
            Mon, Qname, Qdata, NameMon = "God's Guard", "SkyExp1Quest", 1, "God's Guard"
            PosQ = CFrame.new(-4628, 866, -1931)
        elseif Level >= 475 and Level < 525 then
            Mon, Qname, Qdata, NameMon = "Shanda", "SkyExp1Quest", 2, "Shanda"
            PosQ = CFrame.new(-7685, 5601, -441)
        elseif Level >= 525 and Level < 550 then
            Mon, Qname, Qdata, NameMon = "Royal Squad", "SkyExp2Quest", 1, "Royal Squad"
            PosQ = CFrame.new(-7654, 5637, -1407)
        elseif Level >= 550 and Level < 625 then
            Mon, Qname, Qdata, NameMon = "Royal Soldier", "SkyExp2Quest", 2, "Royal Soldier"
            PosQ = CFrame.new(-7760, 5679, -1884)
        elseif Level >= 625 and Level < 650 then
            Mon, Qname, Qdata, NameMon = "Galley Pirate", "FountainQuest", 1, "Galley Pirate"
            PosQ = CFrame.new(5557, 152, 3998)
        elseif Level >= 650 then
            Mon, Qname, Qdata, NameMon = "Galley Captain", "FountainQuest", 2, "Galley Captain"
            PosQ = CFrame.new(5677, 92, 4966)
        end
    elseif World2 then
        if Level < 725 then
            Mon, Qname, Qdata, NameMon = "Raider", "Area1Quest", 1, "Raider"
            PosQ = CFrame.new(68, 93, 2429)
        elseif Level >= 725 and Level < 775 then
            Mon, Qname, Qdata, NameMon = "Mercenary", "Area1Quest", 2, "Mercenary"
            PosQ = CFrame.new(-864, 122, 1453)
        elseif Level >= 775 and Level < 800 then
            Mon, Qname, Qdata, NameMon = "Swan Pirate", "Area2Quest", 1, "Swan Pirate"
            PosQ = CFrame.new(1065, 137, 1324)
        elseif Level >= 800 and Level < 875 then
            Mon, Qname, Qdata, NameMon = "Factory Staff", "Area2Quest", 2, "Factory Staff"
            PosQ = CFrame.new(533, 128, 355)
        elseif Level >= 875 and Level < 900 then
            Mon, Qname, Qdata, NameMon = "Marine Lieutenant", "MarineQuest3", 1, "Marine Lieutenant"
            PosQ = CFrame.new(-2489, 84, -3151)
        elseif Level >= 900 and Level < 950 then
            Mon, Qname, Qdata, NameMon = "Marine Captain", "MarineQuest3", 2, "Marine Captain"
            PosQ = CFrame.new(-2335, 79, -3245)
        elseif Level >= 950 and Level < 975 then
            Mon, Qname, Qdata, NameMon = "Zombie", "ZombieQuest", 1, "Zombie"
            PosQ = CFrame.new(-5536, 101, -835)
        elseif Level >= 975 and Level < 1000 then
            Mon, Qname, Qdata, NameMon = "Vampire", "ZombieQuest", 2, "Vampire"
            PosQ = CFrame.new(-5806, 16, -1164)
        elseif Level >= 1000 and Level < 1050 then
            Mon, Qname, Qdata, NameMon = "Snow Trooper", "SnowMountainQuest", 1, "Snow Trooper"
            PosQ = CFrame.new(535, 432, -5484)
        elseif Level >= 1050 and Level < 1100 then
            Mon, Qname, Qdata, NameMon = "Winter Warrior", "SnowMountainQuest", 2, "Winter Warrior"
            PosQ = CFrame.new(1234, 456, -5174)
        elseif Level >= 1100 and Level < 1125 then
            Mon, Qname, Qdata, NameMon = "Lab Subordinate", "IceSideQuest", 1, "Lab Subordinate"
            PosQ = CFrame.new(-5720, 63, -4784)
        elseif Level >= 1125 and Level < 1175 then
            Mon, Qname, Qdata, NameMon = "Horned Warrior", "IceSideQuest", 2, "Horned Warrior"
            PosQ = CFrame.new(-6292, 91, -5502)
        elseif Level >= 1175 and Level < 1200 then
            Mon, Qname, Qdata, NameMon = "Magma Ninja", "FireSideQuest", 1, "Magma Ninja"
            PosQ = CFrame.new(-5461, 130, -5836)
        elseif Level >= 1200 and Level < 1250 then
            Mon, Qname, Qdata, NameMon = "Lava Pirate", "FireSideQuest", 2, "Lava Pirate"
            PosQ = CFrame.new(-5251, 55, -4774)
        elseif Level >= 1250 and Level < 1275 then
            Mon, Qname, Qdata, NameMon = "Ship Deckhand", "ShipQuest1", 1, "Ship Deckhand"
            PosQ = CFrame.new(921, 125, 33088)
            Entrance = Vector3.new(923.21252441406, 126.9760055542, 32852.83203125)
        elseif Level >= 1275 and Level < 1300 then
            Mon, Qname, Qdata, NameMon = "Ship Engineer", "ShipQuest1", 2, "Ship Engineer"
            PosQ = CFrame.new(886, 40, 32800)
            Entrance = Vector3.new(923.21252441406, 126.9760055542, 32852.83203125)
        elseif Level >= 1300 and Level < 1325 then
            Mon, Qname, Qdata, NameMon = "Ship Steward", "ShipQuest2", 1, "Ship Steward"
            PosQ = CFrame.new(943, 129, 33444)
            Entrance = Vector3.new(923.21252441406, 126.9760055542, 32852.83203125)
        elseif Level >= 1325 and Level < 1350 then
            Mon, Qname, Qdata, NameMon = "Ship Officer", "ShipQuest2", 2, "Ship Officer"
            PosQ = CFrame.new(955, 181, 33331)
            Entrance = Vector3.new(923.21252441406, 126.9760055542, 32852.83203125)
        elseif Level >= 1350 and Level < 1375 then
            Mon, Qname, Qdata, NameMon = "Arctic Warrior", "FrostQuest", 1, "Arctic Warrior"
            PosQ = CFrame.new(5935, 77, -6472)
        elseif Level >= 1375 and Level < 1425 then
            Mon, Qname, Qdata, NameMon = "Snow Lurker", "FrostQuest", 2, "Snow Lurker"
            PosQ = CFrame.new(5628, 57, -6618)
        elseif Level >= 1425 and Level < 1450 then
            Mon, Qname, Qdata, NameMon = "Sea Soldier", "ForgottenQuest", 1, "Sea Soldier"
            PosQ = CFrame.new(-3185, 58, -9663)
        elseif Level >= 1450 then
            Mon, Qname, Qdata, NameMon = "Water Fighter", "ForgottenQuest", 2, "Water Fighter"
            PosQ = CFrame.new(-3262, 298, -10552)
        end
    elseif World3 then
        if Level < 1525 then
            Mon, Qname, Qdata, NameMon = "Pirate Millionaire", "PiratePortQuest", 1, "Pirate Millionaire"
            PosQ = CFrame.new(-193, 56, 5755)
        elseif Level >= 1525 and Level < 1575 then
            Mon, Qname, Qdata, NameMon = "Pistol Billionaire", "PiratePortQuest", 2, "Pistol Billionaire"
            PosQ = CFrame.new(-188, 84, 6337)
        elseif Level >= 1575 and Level < 1600 then
            Mon, Qname, Qdata, NameMon = "Dragon Crew Warrior", "DragonCrewQuest", 1, "Dragon Crew Warrior"
            PosQ = CFrame.new(6615, 50, -978)
        elseif Level >= 1600 and Level < 1625 then
            Mon, Qname, Qdata, NameMon = "Dragon Crew Archer", "DragonCrewQuest", 2, "Dragon Crew Archer"
            PosQ = CFrame.new(6818, 483, 512)
        elseif Level >= 1625 and Level < 1650 then
            Mon, Qname, Qdata, NameMon = "Hydra Enforcer", "VenomCrewQuest", 1, "Hydra Enforcer"
            PosQ = CFrame.new(4547, 1001, 334)
        elseif Level >= 1650 and Level < 1700 then
            Mon, Qname, Qdata, NameMon = "Venomous Assailant", "VenomCrewQuest", 2, "Venomous Assailant"
            PosQ = CFrame.new(4637, 1077, 882)
        elseif Level >= 1700 and Level < 1725 then
            Mon, Qname, Qdata, NameMon = "Marine Commodore", "MarineTreeIsland", 1, "Marine Commodore"
            PosQ = CFrame.new(2198, 128, -7109)
        elseif Level >= 1725 and Level < 1775 then
            Mon, Qname, Qdata, NameMon = "Marine Rear Admiral", "MarineTreeIsland", 2, "Marine Rear Admiral"
            PosQ = CFrame.new(3294, 385, -7048)
        elseif Level >= 1775 and Level < 1800 then
            Mon, Qname, Qdata, NameMon = "Fishman Raider", "DeepForestIsland3", 1, "Fishman Raider"
            PosQ = CFrame.new(-10553, 521, -8176)
        elseif Level >= 1800 and Level < 1825 then
            Mon, Qname, Qdata, NameMon = "Fishman Captain", "DeepForestIsland3", 2, "Fishman Captain"
            PosQ = CFrame.new(-10789, 427, -9131)
        elseif Level >= 1825 and Level < 1850 then
            Mon, Qname, Qdata, NameMon = "Forest Pirate", "DeepForestIsland", 1, "Forest Pirate"
            PosQ = CFrame.new(-13489, 400, -7770)
        elseif Level >= 1850 and Level < 1900 then
            Mon, Qname, Qdata, NameMon = "Mythological Pirate", "DeepForestIsland", 2, "Mythological Pirate"
            PosQ = CFrame.new(-13508, 582, -6985)
        elseif Level >= 1900 and Level < 1925 then
            Mon, Qname, Qdata, NameMon = "Jungle Pirate", "DeepForestIsland2", 1, "Jungle Pirate"
            PosQ = CFrame.new(-12267, 459, -10277)
        elseif Level >= 1925 and Level < 1975 then
            Mon, Qname, Qdata, NameMon = "Musketeer Pirate", "DeepForestIsland2", 2, "Musketeer Pirate"
            PosQ = CFrame.new(-13291, 520, -9904)
        elseif Level >= 1975 and Level < 2000 then
            Mon, Qname, Qdata, NameMon = "Reborn Skeleton", "HauntedQuest1", 1, "Reborn Skeleton"
            PosQ = CFrame.new(-8761, 183, 6168)
        elseif Level >= 2000 and Level < 2025 then
            Mon, Qname, Qdata, NameMon = "Living Zombie", "HauntedQuest1", 2, "Living Zombie"
            PosQ = CFrame.new(-10103, 238, 6179)
        elseif Level >= 2025 and Level < 2050 then
            Mon, Qname, Qdata, NameMon = "Demonic Soul", "HauntedQuest2", 1, "Demonic Soul"
            PosQ = CFrame.new(-9712, 204, 6193)
        elseif Level >= 2050 and Level < 2075 then
            Mon, Qname, Qdata, NameMon = "Posessed Mummy", "HauntedQuest2", 2, "Posessed Mummy"
            PosQ = CFrame.new(-9545, 69, 6339)
        elseif Level >= 2075 and Level < 2100 then
            Mon, Qname, Qdata, NameMon = "Peanut Scout", "NutsIslandQuest", 1, "Peanut Scout"
            PosQ = CFrame.new(-2150, 122, -10358)
        elseif Level >= 2100 and Level < 2125 then
            Mon, Qname, Qdata, NameMon = "Peanut President", "NutsIslandQuest", 2, "Peanut President"
            PosQ = CFrame.new(-2150, 122, -10358)
        elseif Level >= 2125 and Level < 2150 then
            Mon, Qname, Qdata, NameMon = "Ice Cream Chef", "IceCreamIslandQuest", 1, "Ice Cream Chef"
            PosQ = CFrame.new(-789, 209, -11009)
        elseif Level >= 2150 and Level < 2200 then
            Mon, Qname, Qdata, NameMon = "Ice Cream Commander", "IceCreamIslandQuest", 2, "Ice Cream Commander"
            PosQ = CFrame.new(-789, 209, -11009)
        elseif Level >= 2200 and Level < 2225 then
            Mon, Qname, Qdata, NameMon = "Cookie Crafter", "CakeQuest1", 1, "Cookie Crafter"
            PosQ = CFrame.new(-2321, 36, -12216)
        elseif Level >= 2225 and Level < 2250 then
            Mon, Qname, Qdata, NameMon = "Cake Guard", "CakeQuest1", 2, "Cake Guard"
            PosQ = CFrame.new(-1418, 36, -12255)
        elseif Level >= 2250 and Level < 2275 then
            Mon, Qname, Qdata, NameMon = "Baking Staff", "CakeQuest2", 1, "Baking Staff"
            PosQ = CFrame.new(-1980, 36, -12983)
        elseif Level >= 2275 and Level < 2300 then
            Mon, Qname, Qdata, NameMon = "Head Baker", "CakeQuest2", 2, "Head Baker"
            PosQ = CFrame.new(-2251, 52, -13033)
        elseif Level >= 2300 and Level < 2325 then
            Mon, Qname, Qdata, NameMon = "Cocoa Warrior", "ChocQuest1", 1, "Cocoa Warrior"
            PosQ = CFrame.new(167, 26, -12238)
        elseif Level >= 2325 and Level < 2350 then
            Mon, Qname, Qdata, NameMon = "Chocolate Bar Battler", "ChocQuest1", 2, "Chocolate Bar Battler"
            PosQ = CFrame.new(701, 25, -12708)
        elseif Level >= 2350 and Level < 2375 then
            Mon, Qname, Qdata, NameMon = "Sweet Thief", "ChocQuest2", 1, "Sweet Thief"
            PosQ = CFrame.new(-140, 25, -12652)
        elseif Level >= 2375 and Level < 2401 then
            Mon, Qname, Qdata, NameMon = "Candy Rebel", "ChocQuest2", 2, "Candy Rebel"
            PosQ = CFrame.new(47, 25, -13029)
        elseif Level >= 2401 and Level < 2425 then
            Mon, Qname, Qdata, NameMon = "Candy Pirate", "CandyQuest1", 1, "Candy Pirate"
            PosQ = CFrame.new(-1437, 17, -14385)
        elseif Level >= 2425 and Level < 2450 then
            Mon, Qname, Qdata, NameMon = "Snow Demon", "CandyQuest1", 2, "Snow Demon"
            PosQ = CFrame.new(-916, 17, -14638)
        elseif Level >= 2450 and Level < 2475 then
            Mon, Qname, Qdata, NameMon = "Isle Outlaw", "TikiQuest1", 1, "Isle Outlaw"
            PosQ = CFrame.new(-16162, 11, -96)
        elseif Level >= 2475 and Level < 2500 then
            Mon, Qname, Qdata, NameMon = "Island Boy", "TikiQuest1", 2, "Island Boy"
            PosQ = CFrame.new(-16357, 20, 1005)
        elseif Level >= 2500 and Level < 2525 then
            Mon, Qname, Qdata, NameMon = "Sun-kissed Warrior", "TikiQuest2", 1, "Sun-kissed Warrior"
            PosQ = CFrame.new(-16357, 20, 1005)
        elseif Level >= 2525 and Level < 2550 then
            Mon, Qname, Qdata, NameMon = "Isle Champion", "TikiQuest2", 2, "Isle Champion"
            PosQ = CFrame.new(-16848, 21, 1041)
        elseif Level >= 2550 and Level < 2575 then
            Mon, Qname, Qdata, NameMon = "Serpent Hunter", "TikiQuest3", 1, "Serpent Hunter"
            PosQ = CFrame.new(-16621, 121, 1290)
        elseif Level >= 2575 and Level < 2600 then
            Mon, Qname, Qdata, NameMon = "Skull Slayer", "TikiQuest3", 2, "Skull Slayer"
            PosQ = CFrame.new(-16811, 84, 1542)
        elseif Level >= 2600 and Level < 2625 then
            Mon, Qname, Qdata, NameMon = "Reef Bandit", "SubmergedQuest1", 1, "Reef Bandit"
            PosQ = CFrame.new(10951, -2159, 9150)
        elseif Level >= 2625 and Level < 2650 then
            Mon, Qname, Qdata, NameMon = "Coral Pirate", "SubmergedQuest1", 2, "Coral Pirate"
            PosQ = CFrame.new(10744, -2087, 9343)
        elseif Level >= 2650 and Level < 2675 then
            Mon, Qname, Qdata, NameMon = "Sea Chanter", "SubmergedQuest2", 1, "Sea Chanter"
            PosQ = CFrame.new(10661, -2087, 10088)
        elseif Level >= 2675 and Level < 2700 then
            Mon, Qname, Qdata, NameMon = "Ocean Prophet", "SubmergedQuest2", 2, "Ocean Prophet"
            PosQ = CFrame.new(11050, -2001, 10142)
        elseif Level >= 2700 then
            Mon, Qname, Qdata, NameMon = "Grand Devotee", "SubmergedQuest3", 2, "Grand Devotee"
            PosQ = CFrame.new(9568, -1993, 9857)
        end
    end

    if PosQ then
        PosM = PosQ
    end

    return {
        Mon = Mon,
        Qname = Qname,
        Qdata = Qdata,
        NameMon = NameMon,
        PosQ = PosQ,
        PosM = PosM,
        Entrance = Entrance
    }
end

--// Movement & Noclip System
local AutoFarm = true
local AutoBuso = true
local AutoEquipMelee = true
local TweenSpeed = 200
local CurrentTween = nil
local CurrentTargetCFrame = nil
local Bypassing = false

local function BypassTeleport(targetCFrame)
    if Bypassing then return end
    Bypassing = true
    
    local lockt = 9
    local dietime = 1
    local Running = true

    task.spawn(function()
        local start = tick()
        while Running and tick() - start < lockt do
            pcall(function()
                if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
                    Player.Character.HumanoidRootPart.CFrame = targetCFrame
                end
            end)
            task.wait()
        end
    end)

    task.spawn(function()
        task.wait(dietime)
        pcall(function()
            if Player.Character then
                Player.Character:BreakJoints()
            end
        end)
    end)

    task.delay(lockt, function()
        Running = false
        Bypassing = false
    end)
end

local function TweenTo(targetCFrame: CFrame)
    if Bypassing then return end
    
    local char = Player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    local hrp = char.HumanoidRootPart
    
    local dist = (hrp.Position - targetCFrame.Position).Magnitude
    
    -- 1800 studs perfectly separates "same island" from "new island"
    -- Same-island NPCs are always < 1600 studs apart.
    -- Different islands are always > 2000 studs apart.
    if dist > 1800 then
        if CurrentTween then
            CurrentTween:Cancel()
            CurrentTween = nil
            CurrentTargetCFrame = nil
        end
        BypassTeleport(targetCFrame)
        return
    end
    
    if dist < 5 then
        if CurrentTween then
            CurrentTween:Cancel()
            CurrentTween = nil
            CurrentTargetCFrame = nil
        end
        hrp.CFrame = targetCFrame
        return
    end
    
    if CurrentTween and CurrentTargetCFrame then
        local targetDist = (CurrentTargetCFrame.Position - targetCFrame.Position).Magnitude
        if targetDist < 5 then
            return
        end
    end
    
    local tweenInfo = TweenInfo.new(dist / TweenSpeed, Enum.EasingStyle.Linear)
    local tween = TweenService:Create(hrp, tweenInfo, {CFrame = targetCFrame})
    
    if CurrentTween then
        CurrentTween:Cancel()
    end
    
    CurrentTargetCFrame = targetCFrame
    CurrentTween = tween
    tween:Play()
end

RunService.Stepped:Connect(function()
    if AutoFarm and Player.Character then
        for _, v in ipairs(Player.Character:GetDescendants()) do
            if v:IsA("BasePart") and v.CanCollide then
                v.CanCollide = false
            end
        end
        
        local hrp = Player.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local bv = hrp:FindFirstChild("FarmVelocity")
            if not bv then
                bv = Instance.new("BodyVelocity")
                bv.Name = "FarmVelocity"
                bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                bv.Velocity = Vector3.zero
                bv.Parent = hrp
            end
        end
    end
end)

--// Helper Functions
local function HasQuest(monName: string)
    local playerGui = Player:FindFirstChild("PlayerGui")
    if playerGui and playerGui:FindFirstChild("Main") and playerGui.Main:FindFirstChild("Quest") then
        if playerGui.Main.Quest.Visible then
            local container = playerGui.Main.Quest:FindFirstChild("Container")
            if container then
                local questTitle = container:FindFirstChild("QuestTitle")
                if questTitle then
                    local title = questTitle:FindFirstChild("Title")
                    if title then
                        if string.find(title.Text, monName) then
                            return true
                        else
                            replicated.Remotes.CommF_:InvokeServer("AbandonQuest")
                            return false
                        end
                    end
                end
            end
            return true
        end
    end
    return false
end

local function GetAliveMonster(monsterName: string)
    for _, v in ipairs(Workspace.Enemies:GetChildren()) do
        if v.Name == monsterName and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 and v:FindFirstChild("HumanoidRootPart") then
            return v
        end
    end
    for _, v in ipairs(Workspace.Enemies:GetChildren()) do
        if string.find(v.Name, monsterName) and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 and v:FindFirstChild("HumanoidRootPart") then
            return v
        end
    end
    return nil
end

--// Auto Buso (Aura) System
task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if AutoBuso and Player.Character then
                if not Player.Character:FindFirstChild("HasBuso") then
                    replicated.Remotes.CommF_:InvokeServer("Buso")
                end
            end
        end)
    end
end)

--// Auto Buy Skills (Geppo, Soru, Buso)
task.spawn(function()
    while task.wait(5) do
        pcall(function()
            local data = Player:FindFirstChild("Data")
            if data and data:FindFirstChild("Level") and data.Level.Value >= 60 then
                replicated.Remotes.CommF_:InvokeServer("BuyHaki", "Geppo")
                replicated.Remotes.CommF_:InvokeServer("BuyHaki", "Soru")
                replicated.Remotes.CommF_:InvokeServer("BuyHaki", "Buso")
            end
        end)
    end
end)

--// Auto Equip Melee System
task.spawn(function()
    while task.wait(0.5) do
        pcall(function()
            if AutoEquipMelee and Player.Character then
                local humanoid = Player.Character:FindFirstChild("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    local equipped = Player.Character:FindFirstChildOfClass("Tool")
                    if not equipped or equipped.ToolTip ~= "Melee" then
                        for _, tool in ipairs(Player.Backpack:GetChildren()) do
                            if tool:IsA("Tool") and tool.ToolTip == "Melee" then
                                humanoid:EquipTool(tool)
                                break
                            end
                        end
                    end
                end
            end
        end)
    end
end)

--// Bring Mob System
task.spawn(function()
    while task.wait(0.2) do
        pcall(function()
            if not AutoFarm then return end
            local char = Player.Character
            if not char then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            
            local questData = GetQuestData()
            if not questData or not questData.NameMon then return end
            
            local targetMon = GetAliveMonster(questData.NameMon)
            if targetMon and targetMon:FindFirstChild("HumanoidRootPart") then
                local targetPos = targetMon.HumanoidRootPart.Position
                if (root.Position - targetPos).Magnitude < 60 then
                    for _, v in ipairs(Workspace.Enemies:GetChildren()) do
                        if (v.Name == questData.NameMon or string.find(v.Name, questData.NameMon)) and v ~= targetMon then
                            local hrp = v:FindFirstChild("HumanoidRootPart")
                            local hum = v:FindFirstChild("Humanoid")
                            if hrp and hum and hum.Health > 0 then
                                local dist = (hrp.Position - targetPos).Magnitude
                                if dist < 300 then
                                    hrp.CFrame = targetMon.HumanoidRootPart.CFrame
                                    hrp.Velocity = Vector3.zero
                                    hrp.CanCollide = false
                                    if v:FindFirstChild("Head") then v.Head.CanCollide = false end
                                    if v:FindFirstChild("UpperTorso") then v.UpperTorso.CanCollide = false end
                                    if v:FindFirstChild("LowerTorso") then v.LowerTorso.CanCollide = false end
                                end
                            end
                        end
                    end
                end
            end
        end)
    end
end)

--// Main Auto Farm Logic
task.spawn(function()
    while task.wait() do
        local success, err = pcall(function()
            if not AutoFarm then return end
            
            local char = Player.Character
            if not char or not char:FindFirstChild("HumanoidRootPart") or not char:FindFirstChild("Humanoid") or char.Humanoid.Health <= 0 then
                return
            end
            
            local data = Player:FindFirstChild("Data")
            if not data then return end
            local levelObj = data:FindFirstChild("Level")
            if not levelObj then return end
            
            -- Level 700 Dressrosa / Sea 2 Travel Logic
            if World1 and levelObj.Value >= 700 then
                LevelLabel.Text = "Level: " .. tostring(levelObj.Value)
                TargetLabel.Text = "Target: Traveling to Sea 2"
                
                local iceMap = Workspace.Map:FindFirstChild("Ice")
                local iceDoor = iceMap and iceMap:FindFirstChild("Door")
                
                if iceDoor then
                    if iceDoor.CanCollide == true and iceDoor.Transparency == 0 then
                        replicated.Remotes.CommF_:InvokeServer("DressrosaQuestProgress", "Detective")
                        local key = Player.Backpack:FindFirstChild("Key") or char:FindFirstChild("Key")
                        if key and key.Parent == Player.Backpack then
                            char.Humanoid:EquipTool(key)
                        end
                        TweenTo(CFrame.new(1347.7124, 37.3751602, -1325.6488))
                    elseif iceDoor.CanCollide == false and iceDoor.Transparency == 1 then
                        local iceAdmiral = Workspace.Enemies:FindFirstChild("Ice Admiral")
                        if iceAdmiral and iceAdmiral:FindFirstChild("Humanoid") and iceAdmiral.Humanoid.Health > 0 and iceAdmiral:FindFirstChild("HumanoidRootPart") then
                            local targetPos = iceAdmiral.HumanoidRootPart.Position + Vector3.new(0, 14, 0)
                            TweenTo(CFrame.new(targetPos, iceAdmiral.HumanoidRootPart.Position))
                        else
                            TweenTo(CFrame.new(1347.7124, 37.3751602, -1325.6488))
                            if (char.HumanoidRootPart.Position - Vector3.new(1347.7124, 37.3751602, -1325.6488)).Magnitude < 15 then
                                replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
                            end
                        end
                    else
                        replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
                    end
                else
                    replicated.Remotes.CommF_:InvokeServer("TravelDressrosa")
                end
                return
            end
            
            -- Level 1500 Zou / Sea 3 Travel Logic
            if World2 and levelObj.Value >= 1500 then
                LevelLabel.Text = "Level: " .. tostring(levelObj.Value)
                TargetLabel.Text = "Target: Traveling to Sea 3"
                
                replicated.Remotes.CommF_:InvokeServer("TravelZou")
                task.wait(1)
                return
            end
            
            local questData = GetQuestData()
            
            if not questData or not questData.PosM then 
                LevelLabel.Text = "Level: Max/Unknown"
                TargetLabel.Text = "Target: None"
                return 
            end
            
            LevelLabel.Text = "Level: " .. tostring(levelObj.Value)
            TargetLabel.Text = "Target: " .. tostring(questData.NameMon)
            
            -- Handle Special Entrances (e.g., Cursed Ship)
            if questData.Entrance then
                if (char.HumanoidRootPart.Position - questData.PosQ.Position).Magnitude > 500 then
                    replicated.Remotes.CommF_:InvokeServer("requestEntrance", questData.Entrance)
                end
            end
            
            if questData.Qname and not HasQuest(questData.NameMon) then
                TweenTo(questData.PosQ)
                if (char.HumanoidRootPart.Position - questData.PosQ.Position).Magnitude < 15 then
                    replicated.Remotes.CommF_:InvokeServer("StartQuest", questData.Qname, questData.Qdata)
                    task.wait(0.5)
                end
            else
                local targetMon = GetAliveMonster(questData.NameMon)
                if targetMon then
                    local monPos = targetMon.HumanoidRootPart.Position
                    local farmPos = monPos + Vector3.new(0, 14, 0)
                    
                    local targetCFrame = CFrame.new(farmPos, farmPos + targetMon.HumanoidRootPart.CFrame.LookVector)
                    
                    TweenTo(targetCFrame)
                else
                    TweenTo(questData.PosM)
                end
            end
        end)
        
        if not success then
            ShowError(err)
        end
    end
end)
