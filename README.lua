-- =======================================================
-- 👑 SCRIPT STORAGE HUNTER || DHM COMMUNITY (ABSOLUTE COORDS)
-- 💻 UI LIBRARY: RAYFIELD
-- 🚗 FEATURES: PERFECT TELEPORT, V1, V2, THRESHOLD, AUTO COLLECT
-- =======================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- [ 1. LOAD PREMIUM UI LIBRARY ]
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
   Name = "Storage Hunter || DHM COMMUNITY",
   LoadingTitle = "DHM Premium Script",
   LoadingSubtitle = "Loading Hub...",
   ConfigurationSaving = { Enabled = false },
   Discord = { Enabled = false },
   KeySystem = false,
})

-- [ 2. MEMBUAT TAB MENU ]
local FarmTab = Window:CreateTab("🚜 Auto Farm", 4483362458)
local ShopTab = Window:CreateTab("🛒 Shop & Sell", 4483362458)
local MiscTab = Window:CreateTab("⚙️ Misc Settings", 4483362458)

-- [ 3. VARIABEL & KOORDINAT ABSOLUT ]
local isAutoFarmingV1 = false
local isAutoFarmingV2 = false
local farmAreaTarget = "Select Area"
local minBidThreshold = 0
local ignoredGarages = {}

-- KOORDINAT PASTI (DIKUNCI)
local ExactAreaCoords = {
    ["Junk Yard"] = Vector3.new(37.92, 1723.73, -37.33),
    ["Back Alley"] = Vector3.new(-526.69, 1723.00, -454.68),
    ["Farmyard"] = Vector3.new(-111.33, 1723.06, -1079.52),
    ["Jurassic"] = Vector3.new(-245.70, 1726.15, -798.18),
    ["Beach"] = Vector3.new(-419.43, 1700.19, -1767.10)
}

local VehicleCapacities = {
    ["Zippy"] = 95, ["Rusty Truck"] = 100, ["Duster"] = 150, ["Kei Truck"] = 250,
    ["P-682"] = 425, ["Vanguard"] = 550, ["Stallion"] = 550, ["Phantom"] = 650,
    ["Heavyweight"] = 750, ["Mini Flatbed"] = 1500, ["Flatbed"] = 2200
}

-- [ 4. FUNGSI CORE ]
local function getAreaPos(areaName)
    if ExactAreaCoords[areaName] then return ExactAreaCoords[areaName] end
    local areasFolder = workspace:FindFirstChild("Areas")
    if areasFolder and areasFolder:FindFirstChild(areaName) then
        local dest = areasFolder[areaName]:FindFirstChild("AreaBoundary") or areasFolder[areaName]:FindFirstChildWhichIsA("BasePart")
        if dest then return dest.Position end
    end
    return nil
end

local function teleportToPos(targetPos)
    if not targetPos then return false end
    local char = Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then
        hrp.CFrame = CFrame.new(targetPos + Vector3.new(0, 4, 0))
        return true
    end
    return false
end

local function getAuctionData()
    local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return false, 0 end
    for _, gui in pairs(pg:GetDescendants()) do
        if gui:IsA("TextLabel") and gui.Visible then
            local text = string.upper(gui.Text)
            local match = string.match(text, "CURRENT%s*%$?([%d%,]+)")
            if match then
                local cleanNum = string.gsub(match, ",", "")
                return true, tonumber(cleanNum) or 0
            end
        end
    end
    return false, 0
end

local function getMyCar()
    local p = Players.LocalPlayer
    for _, v in pairs(workspace:GetChildren()) do
        if v:IsA("Model") and v:GetAttribute("OwnerUserId") == p.UserId and v:FindFirstChild("DriveSeat") then
            return v
        end
    end return nil
end

local function autoEnterCar()
    local player = Players.LocalPlayer
    local myCar = getMyCar()
    
    if not myCar then
        local getOwnedEvent = ReplicatedStorage:FindFirstChild("Events") and ReplicatedStorage.Events.Vehicles:FindFirstChild("GetOwnedVehicles")
        local requestModel = ReplicatedStorage:FindFirstChild("RequestModel")
        
        if getOwnedEvent and requestModel then
            local success, ownedData = pcall(function() return getOwnedEvent:InvokeServer() end)
            if success and ownedData and ownedData.vehicles then
                local bestCar = nil; local highestCap = -1
                for _, carInfo in pairs(ownedData.vehicles) do
                    local cap = VehicleCapacities[carInfo.Name] or 0
                    if cap > highestCap then highestCap = cap; bestCar = carInfo.Name end
                end
                if bestCar then
                    Rayfield:Notify({Title = "Auto-Spawn", Content = "Spawning " .. bestCar .. "...", Duration = 3})
                    pcall(function() requestModel:InvokeServer("Vehicle", bestCar) end)
                    task.wait(2.5); myCar = getMyCar()
                end
            end
        end
    end
    
    if myCar and myCar:FindFirstChild("DriveSeat") then
        local driveSeat = myCar.DriveSeat
        local char = player.Character or player.CharacterAdded:Wait()
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local humanoid = char:FindFirstChild("Humanoid")
        if hrp and humanoid then 
            hrp.CFrame = driveSeat.CFrame + Vector3.new(0, 3, 0)
            task.wait(0.5); driveSeat:Sit(humanoid) 
        end
    end
end

-- [ 5. KONTEN UI & MENU TABS ]
FarmTab:CreateSection("📌 Target Settings")

FarmTab:CreateDropdown({
    Name = "Select Farming Area",
    Options = {"Select Area", "Back Alley", "Beach", "Farmyard", "Junk Yard", "Jurassic", "Shipyard", "Shopping Mall"},
    CurrentOption = {"Select Area"},
    MultipleOptions = false,
    Flag = "AreaDropdown",
    Callback = function(Option) farmAreaTarget = Option[1] end,
})

FarmTab:CreateInput({
    Name = "Min Bid ($)",
    PlaceholderText = "Minimum Price (e.g. 100)",
    RemoveTextAfterFocusLost = false,
    Callback = function(Text)
        local num = tonumber(Text)
        if num then
            minBidThreshold = num
            Rayfield:Notify({Title = "Threshold Set", Content = "Ignoring bids below $"..num, Duration = 3})
        else
            minBidThreshold = 0
            Rayfield:Notify({Title = "Threshold Off", Content = "Will bid on all garages", Duration = 3})
        end
    end,
})

-- ==========================================
-- AUTO BID V1 (CLASSIC CHAR ONLY)
-- ==========================================
FarmTab:CreateSection("⚙️ Auto Bid V1 (Classic)")
FarmTab:CreateToggle({
    Name = "Start Auto Bid V1",
    CurrentValue = false,
    Flag = "AutoFarmV1",
    Callback = function(Value)
        isAutoFarmingV1 = Value
        if isAutoFarmingV1 then
            Rayfield:Notify({Title = "V1 Started", Content = "Running Auto Farm V1", Duration = 3})
            task.spawn(function()
                while isAutoFarmingV1 do
                    if farmAreaTarget == "Select Area" then task.wait(1); continue end
                    
                    local targetAreaPos = getAreaPos(farmAreaTarget)
                    if not targetAreaPos then task.wait(2); continue end
                    
                    local validGarages = {}
                    local debris = workspace:FindFirstChild("_Debris")
                    
                    for gar, t in pairs(ignoredGarages) do if tick() > t then ignoredGarages[gar] = nil end end
                    
                    if debris and debris:FindFirstChild("Garages") then
                        for _, garage in pairs(debris.Garages:GetChildren()) do
                            local entry = garage:FindFirstChild("EntrySquare")
                            if entry and not ignoredGarages[entry] then
                                local prompt = entry:FindFirstChildWhichIsA("ProximityPrompt", true)
                                if prompt and prompt.Enabled then
                                    local entryPos = entry:IsA("Model") and entry:GetPivot().Position or entry.Position
                                    
                                    -- KUNCI PERBAIKAN: Radius maksimal hanya 300 stud dari titik koordinat area
                                    local distFromArea = (entryPos - targetAreaPos).Magnitude
                                    if distFromArea < 300 then
                                        table.insert(validGarages, {garage = entry, prompt = prompt, dist = distFromArea})
                                    end
                                end
                            end
                        end
                    end
                    
                    local closestGarage, closestPrompt = nil, nil
                    if #validGarages > 0 then
                        -- Pilih garasi yang jaraknya paling dekat dengan TITIK AREA TARGET (bukan posisi pemain)
                        table.sort(validGarages, function(a, b) return a.dist < b.dist end)
                        closestGarage = validGarages[1].garage
                        closestPrompt = validGarages[1].prompt
                    end
                    
                    if closestGarage and closestPrompt then
                        local garagePos = closestGarage:IsA("Model") and closestGarage:GetPivot().Position or closestGarage.Position
                        teleportToPos(garagePos)
                        task.wait(1.5)
                        
                        closestPrompt.RequiresLineOfSight = false
                        closestPrompt.MaxActivationDistance = 50
                        fireproximityprompt(closestPrompt)
                        
                        local waitStart = tick(); local isAuction, startPrice = false, 0
                        while tick() - waitStart < 8 do
                            task.wait(0.2)
                            isAuction, startPrice = getAuctionData()
                            if isAuction then break end
                        end
                        
                        if isAuction then
                            if minBidThreshold > 0 and startPrice > 0 and startPrice < minBidThreshold then
                                Rayfield:Notify({Title = "Threshold Skip", Content = "Bid $"..startPrice.." is below $"..minBidThreshold, Duration = 3})
                                ignoredGarages[closestGarage] = tick() + 60
                                local hrp = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                                if hrp then hrp.CFrame = hrp.CFrame + Vector3.new(0, 1000, 0) end 
                                task.wait(3)
                                continue
                            end
                        end
                        
                        if not isAutoFarmingV1 then break end
                        
                        local bidTimer = 0
                        while isAutoFarmingV1 do
                            pcall(function() ReplicatedStorage.Events.Auction.Bid:FireServer() end)
                            task.wait(0.2); bidTimer = bidTimer + 0.2
                            local hasItems = false
                            local carryables = workspace:FindFirstChild("_Carryables")
                            if carryables then
                                for _, item in pairs(carryables:GetChildren()) do
                                    local itemPos = item:IsA("Model") and item:GetPivot().Position or item.Position
                                    if (itemPos - garagePos).Magnitude < 100 then hasItems = true break end
                                end
                            end
                            if hasItems or bidTimer > 60 then break end
                        end
                        
                        for collectPass = 1, 5 do
                            if not isAutoFarmingV1 then break end
                            local carryables = workspace:FindFirstChild("_Carryables")
                            if carryables then
                                for _, item in pairs(carryables:GetChildren()) do
                                    local itemPos = item:IsA("Model") and item:GetPivot().Position or item.Position
                                    if (itemPos - garagePos).Magnitude < 100 then
                                        local itemPrompt = item:FindFirstChildWhichIsA("ProximityPrompt", true)
                                        if itemPrompt then 
                                            teleportToPos(itemPos); task.wait(0.3)
                                            itemPrompt.RequiresLineOfSight = false
                                            fireproximityprompt(itemPrompt); task.wait(0.2) 
                                        end
                                    end
                                end
                            end
                            task.wait(0.5)
                        end
                        task.wait(2)
                    else
                        teleportToPos(targetAreaPos)
                        task.wait(2)
                    end
                end
            end)
        end
    end,
})

-- ==========================================
-- AUTO BID V2 (SMART CAR FOLLOW)
-- ==========================================
FarmTab:CreateSection("🚀 Auto Bid V2 (Car Follows You)")
FarmTab:CreateToggle({
    Name = "Start Auto Bid V2",
    CurrentValue = false,
    Flag = "AutoFarmV2",
    Callback = function(Value)
        isAutoFarmingV2 = Value
        if isAutoFarmingV2 then
            Rayfield:Notify({Title = "V2 Started", Content = "Auto Farm V2 Active!", Duration = 3})
            task.spawn(function()
                while isAutoFarmingV2 do
                    if farmAreaTarget == "Select Area" then task.wait(1); continue end
                    
                    local targetAreaPos = getAreaPos(farmAreaTarget)
                    if not targetAreaPos then task.wait(2); continue end

                    local validGarages = {}
                    local debris = workspace:FindFirstChild("_Debris")
                    
                    for gar, t in pairs(ignoredGarages) do if tick() > t then ignoredGarages[gar] = nil end end
                    
                    if debris and debris:FindFirstChild("Garages") then
                        for _, garage in pairs(debris.Garages:GetChildren()) do
                            local entry = garage:FindFirstChild("EntrySquare")
                            if entry and not ignoredGarages[entry] then
                                local prompt = entry:FindFirstChildWhichIsA("ProximityPrompt", true)
                                if prompt and prompt.Enabled then
                                    local entryPos = entry:IsA("Model") and entry:GetPivot().Position or entry.Position
                                    
                                    -- KUNCI PERBAIKAN: Radius maksimal hanya 300 stud dari titik koordinat area
                                    local distFromArea = (entryPos - targetAreaPos).Magnitude
                                    if distFromArea < 300 then
                                        table.insert(validGarages, {garage = entry, prompt = prompt, dist = distFromArea})
                                    end
                                end
                            end
                        end
                    end
                    
                    local closestGarage, closestPrompt = nil, nil
                    if #validGarages > 0 then
                        -- Pilih garasi yang jaraknya paling dekat dengan TITIK AREA TARGET (bukan posisi pemain)
                        table.sort(validGarages, function(a, b) return a.dist < b.dist end)
                        closestGarage = validGarages[1].garage
                        closestPrompt = validGarages[1].prompt
                    end
                    
                    if closestGarage and closestPrompt then
                        local garagePos = closestGarage:IsA("Model") and closestGarage:GetPivot().Position or closestGarage.Position
                        
                        -- Masuk & Bawa Mobil ke Garasi
                        autoEnterCar()
                        task.wait(1.5)
                        local myCar = getMyCar()
                        if myCar then myCar:PivotTo(CFrame.new(garagePos) * CFrame.new(0, 5, 40)) end 
                        task.wait(1)
                        
                        -- Turun dari mobil
                        local char = Players.LocalPlayer.Character
                        if char and char:FindFirstChild("Humanoid") then char.Humanoid.Sit = false end
                        task.wait(1)
                        teleportToPos(garagePos)
                        task.wait(1.5)
                        
                        closestPrompt.RequiresLineOfSight = false
                        closestPrompt.MaxActivationDistance = 50
                        fireproximityprompt(closestPrompt)
                        
                        local waitStart = tick(); local isAuction, startPrice = false, 0
                        while tick() - waitStart < 8 do
                            task.wait(0.2)
                            isAuction, startPrice = getAuctionData()
                            if isAuction then break end
                        end
                        
                        if isAuction then
                            if minBidThreshold > 0 and startPrice > 0 and startPrice < minBidThreshold then
                                Rayfield:Notify({Title = "Threshold Skip", Content = "Bid $"..startPrice.." is below $"..minBidThreshold, Duration = 3})
                                ignoredGarages[closestGarage] = tick() + 60 
                                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                                if hrp then hrp.CFrame = hrp.CFrame + Vector3.new(0, 1000, 0) end 
                                task.wait(3)
                                continue 
                            end
                        end
                        
                        if not isAutoFarmingV2 then break end
                        
                        local bidTimer = 0
                        while isAutoFarmingV2 do
                            pcall(function() ReplicatedStorage.Events.Auction.Bid:FireServer() end)
                            task.wait(0.2); bidTimer = bidTimer + 0.2
                            
                            local hasItems = false
                            local carryables = workspace:FindFirstChild("_Carryables")
                            if carryables then
                                for _, item in pairs(carryables:GetChildren()) do
                                    local itemPos = item:IsA("Model") and item:GetPivot().Position or item.Position
                                    if (itemPos - garagePos).Magnitude < 100 then hasItems = true break end
                                end
                            end
                            if hasItems or bidTimer > 60 then break end
                        end
                        
                        for collectPass = 1, 5 do
                            if not isAutoFarmingV2 then break end
                            local carryables = workspace:FindFirstChild("_Carryables")
                            if carryables then
                                for _, item in pairs(carryables:GetChildren()) do
                                    local itemPos = item:IsA("Model") and item:GetPivot().Position or item.Position
                                    if (itemPos - garagePos).Magnitude < 100 then
                                        local itemPrompt = item:FindFirstChildWhichIsA("ProximityPrompt", true)
                                        if itemPrompt then 
                                            teleportToPos(itemPos); task.wait(0.3)
                                            itemPrompt.RequiresLineOfSight = false
                                            fireproximityprompt(itemPrompt); task.wait(0.2) 
                                        end
                                    end
                                end
                            end
                            task.wait(0.5)
                        end
                        task.wait(2)
                    else
                        autoEnterCar()
                        task.wait(1.5)
                        local myCar = getMyCar()
                        if myCar then
                            myCar:PivotTo(CFrame.new(targetAreaPos) * CFrame.new(0, 10, 0))
                        end
                        task.wait(2)
                    end
                end
            end)
        else
            Rayfield:Notify({Title = "V2 Stopped", Content = "Auto Farm V2 stopped.", Duration = 3})
        end
    end,
})

-- ==========================================
-- UNPACK & LOAD SYSTEM (MANUAL RETURN)
-- ==========================================
FarmTab:CreateSection("📦 Unpack & Load System")
FarmTab:CreateButton({
    Name = "Return & Unpack Items (Load)",
    Callback = function()
        Rayfield:Notify({Title = "Loading Items...", Content = "Going to Unpack Zone!", Duration = 3})
        task.spawn(function()
            autoEnterCar()
            task.wait(3.5)
            local myCar = getMyCar()
            local unpackZone = workspace:FindFirstChild("UnpackZone")
            
            if myCar and unpackZone and unpackZone:FindFirstChild("Pad") then 
                local padPos = unpackZone.Pad:IsA("Model") and unpackZone.Pad:GetPivot().Position or unpackZone.Pad.Position
                myCar:PivotTo(CFrame.new(padPos) * CFrame.new(0, 5, 0))
                task.wait(1)
                local char = Players.LocalPlayer.Character
                if char and char:FindFirstChild("Humanoid") then char.Humanoid.Sit = false end
            end
        end)
    end,
})

-- TAB EXTRA
ShopTab:CreateSection("Auto Selling")
ShopTab:CreateToggle({Name = "Auto Sell Everything", CurrentValue = false, Flag = "AutoSell", Callback = function() end})

MiscTab:CreateSection("Client Adjustments")
MiscTab:CreateToggle({Name = "Anti AFK", CurrentValue = true, Flag = "AntiAFK", Callback = function() end})
MiscTab:CreateButton({ Name = "Destroy UI", Callback = function() Rayfield:Destroy() end })
