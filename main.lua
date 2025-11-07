-- 🎯 Roblox Auto Gift Trade PRO v7.4 — by Phakaphop (Log Startup Dynamic Fix)
-- 🚀 แก้ไขให้ Log เริ่มต้นแสดงชื่อ TargetName ที่ถูกต้องตามที่กำหนดใน _G.TargetName
-- 💡 วนซ้ำตลอดไปจนกว่าไอเทมจะหมด

--------------------------------------------------------
-- ⚙️ CONFIG START --------------------------------------
-- --------------------------------------------------------

-- ⚠️ ค่าเริ่มต้น (ถ้าไม่มีการกำหนดผ่าน _G. หรือสำหรับใช้รันโดยตรง)
if not _G.GiftConfig then
    _G.GiftConfig = {
        TargetName = "rip_abcd1005", -- 🧍‍♂️ ผู้รับ (ชื่อเริ่มต้น)
        Fruits = { 
            "Durian", "CandyCorn", "Frankenkiwi", "Pumpkin" 
        }, -- 🍎 ผลไม้ที่จะส่ง
        Eggs = { 
            "GodzillaEgg", "GeneralKongEgg", "UnicornProEgg", 
            "HalloweenEgg", "MetroGiraffeEgg", "BiteForceSharkEgg" 
        }, -- 🥚 ไข่ที่จะส่ง
        BuffFilter = { 
            "Halloween", "Snow" 
        }, -- ⚡ บัพ/สถานะที่อนุญาต
        
        Delay = 2,              -- ⏱️ หน่วงเวลาแต่ละรอบ
        Repeat = true,          -- 🔁 ส่งซ้ำหรือไม่
        ShowLogs = true,        -- 🧾 แสดง Log/ข้อความสถานะหรือไม่
        WarpBeforeSend = true,  -- 🧭 วาร์ปไปหาผู้รับก่อนเริ่ม
    }
end

-- 🧩 รวมค่าจาก _G เข้าสู่ _G.GiftConfig หากมีการกำหนดไว้ภายนอก
_G.GiftConfig.TargetName = _G.TargetName or _G.GiftConfig.TargetName
_G.GiftConfig.Fruits = _G.Fruits or _G.GiftConfig.Fruits
_G.GiftConfig.Eggs = _G.Eggs or _G.GiftConfig.Eggs
_G.GiftConfig.BuffFilter = _G.BuffFilter or _G.GiftConfig.BuffFilter
-- ⚙️ CONFIG END ----------------------------------------------------------

--------------------------------------------------------
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RemoteFolder = ReplicatedStorage:WaitForChild("Remote")
local GiftRE = RemoteFolder:WaitForChild("GiftRE")
local CharacterRE = RemoteFolder:WaitForChild("CharacterRE") 

local RARITY_ICONS = {
	Normal = "⚪", Golden = "✨", Diamond = "💎", Electric = "⚡",
	Fire = "🔥", Jurassic = "🦖", Snow = "❄️", Halloween = "🎃"
}
local SCRIPT_AUTHOR = "made by phakaphop"
local CURRENT_TARGET = _G.GiftConfig.TargetName -- ⬅️ ดึงชื่อผู้รับที่ถูกกำหนดล่าสุด

--------------------------------------------------------
-- 🧠 ฟังก์ชันค้นหา Data Folder
--------------------------------------------------------
local function getDataFolder()
	return LocalPlayer:FindFirstChild("Data")
		or LocalPlayer:FindFirstChild("PlayerData")
		or LocalPlayer:FindFirstChild("Stats")
		or LocalPlayer:FindFirstChild("Inventory")
		or (LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("Data"))
end

--------------------------------------------------------
-- 🧩 หาผู้รับ & วาร์ป
--------------------------------------------------------
local function getTargetPlayer()
    local targetName = _G.GiftConfig.TargetName
    local target = Players:FindFirstChild(targetName)
    if not target then
        if _G.GiftConfig.ShowLogs then
            warn(string.format("❌ [ผู้รับ] ไม่พบผู้เล่นชื่อ '%s' %s", targetName, SCRIPT_AUTHOR))
        end
    end
    return target
end

local function warpToTarget(target)
    if not _G.GiftConfig.WarpBeforeSend or not target then return end
    
    if target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = target.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3) 
            if _G.GiftConfig.ShowLogs then
                print("🧭 วาร์ปไปหาผู้รับเรียบร้อย:", target.Name)
            end
        end
    end
end

--------------------------------------------------------
-- 🧺 ค้นหาและกรองไอเทมที่ต้องการส่ง
--------------------------------------------------------
local function getItemsToSend()
    local itemsToSend = {}
    
    local dataFolder = getDataFolder()
    if not dataFolder then
        if _G.GiftConfig.ShowLogs then
            warn(string.format("❌ [Inventory] ไม่พบ Data Folder ของผู้เล่น %s", SCRIPT_AUTHOR))
        end
        return itemsToSend
    end

    local assetFolder = dataFolder:FindFirstChild("Asset") 
    local eggFolder = dataFolder:FindFirstChild("Egg")    

    if _G.GiftConfig.ShowLogs then
        print(string.format("🔎 [ค้นหา] เริ่มค้นหาไอเทมใน Data Folder: %s", dataFolder.Name))
    end
    
    -- 🍎 กรองผลไม้ (ใช้ _G.GiftConfig.Fruits)
    if assetFolder then
        for name, count in pairs(assetFolder:GetAttributes()) do
            if table.find(_G.GiftConfig.Fruits, name) and type(count) == "number" and count > 0 then
                for i = 1, count do
                    table.insert(itemsToSend, { Type = "Fruit", Name = name }) 
                end
                if _G.GiftConfig.ShowLogs then
                    print(string.format("✅ [Item] กรองพบ Fruit: %s × %d", name, count))
                end
            end
        end
    end

    -- 🥚 กรองไข่ (ใช้ _G.GiftConfig.Eggs)
    if eggFolder then
        for _, e in ipairs(eggFolder:GetChildren()) do
            if e:IsA("Configuration") and not e:GetAttribute("D") then
                local eggName = e:GetAttribute("T")
                local status = e:GetAttribute("M") or e:GetAttribute("Status") or "Normal"
                
                local buffAllowed = #_G.GiftConfig.BuffFilter == 0 or table.find(_G.GiftConfig.BuffFilter, status)

                if table.find(_G.GiftConfig.Eggs, eggName) and buffAllowed then
                    table.insert(itemsToSend, { Type = "Egg", Name = eggName, Status = status, Instance = e }) 
                    if _G.GiftConfig.ShowLogs then
                        local icon = RARITY_ICONS[status] or "⚪"
                        print(string.format("✅ [Item] กรองพบ Egg: %s (%s %s)", eggName, icon, status))
                    end
                end
            end
        end
    end

    return itemsToSend
end

--------------------------------------------------------
-- 🧤 ฟังก์ชัน: ถือของ (Equip)
--------------------------------------------------------
local function equipItem(itemName)
    if not itemName then return false end
    
    local ok, err = pcall(function()
        CharacterRE:FireServer("Focus", itemName)
    end)

    if ok then
        if _G.GiftConfig.ShowLogs then
            print(string.format("🧤 [Equip] สั่ง CharacterRE('Focus', '%s') เพื่อถือของ", itemName))
        end
        task.wait(0.5) 
        return true
    else
        warn("❌ [Equip] ส่งคำสั่ง CharacterRE ไม่สำเร็จ:", err)
        return false
    end
end

--------------------------------------------------------
-- 🎁 ส่งของจริง (Fire GiftRE)
--------------------------------------------------------
local function fireGift(target, itemName)
    if not target then return false end

    if _G.GiftConfig.ShowLogs then
        print(string.format("⏳ [Trade] กำลังพยายามส่ง '%s' ให้ %s...", itemName, target.Name))
    end
    
    local ok, err = pcall(function()
        GiftRE:FireServer(target)
    end)

    if ok then
        if _G.GiftConfig.ShowLogs then
            print(string.format("🎉 [ACCEPT] ส่ง '%s' ให้ %s เรียบร้อยแล้ว %s", itemName, target.Name, SCRIPT_AUTHOR))
        end
        return true
    else
        warn(string.format("❌ [Trade] ส่ง '%s' ไม่สำเร็จ:", itemName), err)
        return false
    end
end

--------------------------------------------------------
-- 🔁 ลูปหลัก: วนลูปส่งทีละไอเทม (Unlimited)
--------------------------------------------------------
task.spawn(function()
    local globalLoopCount = 0
    
    repeat
        globalLoopCount += 1
        if _G.GiftConfig.ShowLogs then
            print(string.format("\n--- 🔁 เริ่มรอบ Global ที่ %d (ส่งจนกว่าจะหมด) ---", globalLoopCount))
        end

        local target = getTargetPlayer()
        if not target then 
            task.wait(_G.GiftConfig.Delay * 2) 
        else
            warpToTarget(target)
            
            local itemsToSend = getItemsToSend()
            
            if #itemsToSend == 0 then
                if _G.GiftConfig.ShowLogs then
                    print("⚠️ [Inventory] ไม่พบไอเทมที่ตรงตามเงื่อนไขที่จะส่งในรอบนี้")
                end
                task.wait(_G.GiftConfig.Delay * 2) 
            else
                local itemsSentCount = 0
                
                for _, item in ipairs(itemsToSend) do
                    local itemName = item.Name
                    
                    local equipped = equipItem(itemName)
                    if not equipped then
                        warn(string.format("❌ [Equip] ข้ามการส่งไอเทม '%s' เพราะถือของไม่สำเร็จ", itemName))
                        continue
                    end
                    
                    local sent = fireGift(target, itemName)
                    if sent then
                        itemsSentCount += 1
                    end

                    task.wait(_G.GiftConfig.Delay)
                end
                
                if _G.GiftConfig.ShowLogs then
                     print(string.format("✅ [สรุป] จบรอบ: ส่งไอเทมสำเร็จไป %d ชิ้น", itemsSentCount))
                end
            end
        end

    until not _G.GiftConfig.Repeat

    print("\n🏁 การทำงานสิ้นสุดลงแล้ว (Repeat ถูกตั้งค่าเป็น false)")
end)

print(string.format("✅ Auto Gift Trade PRO v7.4 เริ่มทำงานแล้ว (Target: %s) %s", CURRENT_TARGET, SCRIPT_AUTHOR))