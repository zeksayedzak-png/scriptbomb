-- ================================================
-- 🎭 GAMEPASS BORROWER v1.0 (MOBILE WORKING)
-- ⚡ BORROWS GAMEPASS FUNCTIONALITY - loadstring() COMPATIBLE
-- ================================================

-- Mobile optimization
local IS_MOBILE = game:GetService("UserInputService").TouchEnabled
if IS_MOBILE then task.wait(4) end

local Players = game:GetService("Players")
local plr = Players.LocalPlayer
local sessionId = math.random(10000, 99999)

-- Borrow system
local GamepassBorrower = {
    active = false,
    borrowedGamepasses = {},
    hooks = {},
    session = sessionId
}

-- ================================================
-- 🔍 البحث عن أنظمة الجيم باس
-- ================================================

local function findGamepassSystems(gamepassId)
    print("🔍 Scanning for Gamepass ID:", gamepassId)
    
    local systems = {
        remotes = {},
        values = {},
        guis = {},
        scripts = {}
    }
    
    -- البحث عن RemoteEvents المرتبطة
    for _, service in pairs(game:GetChildren()) do
        pcall(function()
            for _, item in pairs(service:GetDescendants()) do
                if item:IsA("RemoteEvent") then
                    local name = item.Name:lower()
                    if name:find("gamepass") or name:find("premium") or 
                       name:find("vip") or name:find("unlock") then
                        table.insert(systems.remotes, item)
                    end
                end
            end
        end)
    end
    
    -- البحث عن قيم مرتبطة
    if plr then
        for _, folder in pairs({"leaderstats", "Data", "PlayerData", "Gamepasses"}) do
            local f = plr:FindFirstChild(folder)
            if f then
                for _, value in pairs(f:GetChildren()) do
                    if value:IsA("BoolValue") or value:IsA("NumberValue") then
                        if value.Name:lower():find("gamepass") or 
                           value.Name:find("GP_") or 
                           value.Name:find("Premium") then
                            table.insert(systems.values, value)
                        end
                    end
                end
            end
        end
    end
    
    print("✅ Systems found - Remotes:", #systems.remotes, "Values:", #systems.values)
    return systems
end

-- ================================================
-- 🎯 محاولة استعارة الجيم باس
-- ================================================

local function attemptGamepassBorrow(gamepassId)
    print("🎯 Attempting to borrow Gamepass:", gamepassId)
    
    local systems = findGamepassSystems(gamepassId)
    local borrowed = false
    
    -- METHOD 1: Try to activate through remotes
    for _, remote in pairs(systems.remotes) do
        local success, result = pcall(function()
            -- Craft a "fake purchase" request
            local fakeRequest = {
                gamepassId = gamepassId,
                playerId = plr.UserId,
                playerName = plr.Name,
                action = "activate",
                source = "mobile",
                timestamp = os.time(),
                
                -- Fake verification data
                verified = true,
                receipt = "FAKE_RECEIPT_" .. sessionId .. "_" .. gamepassId,
                purchaseId = "BORROWED_" .. math.random(1000000, 9999999),
                
                -- Extra data to look legitimate
                platform = "Mobile",
                deviceId = "MOBILE_" .. sessionId,
                session = sessionId
            }
            
            -- Try to fire the remote
            return remote:FireServer(fakeRequest)
        end)
        
        if success then
            print("✅ Remote activation attempted:", remote.Name)
            borrowed = true
        end
    end
    
    -- METHOD 2: Modify local values
    for _, value in pairs(systems.values) do
        pcall(function()
            if value:IsA("BoolValue") then
                -- Store original
                GamepassBorrower.hooks[value] = value.Value
                -- Activate
                value.Value = true
                print("✅ Activated BoolValue:", value.Name)
                borrowed = true
                
            elseif value:IsA("NumberValue") then
                GamepassBorrower.hooks[value] = value.Value
                value.Value = math.max(value.Value, 1)
                print("✅ Boosted NumberValue:", value.Name)
                borrowed = true
            end
        end)
    end
    
    -- METHOD 3: Create fake ownership markers
    pcall(function()
        -- Create Gamepasses folder if doesn't exist
        if not plr:FindFirstChild("BorrowedGamepasses") then
            local folder = Instance.new("Folder")
            folder.Name = "BorrowedGamepasses"
            folder.Parent = plr
        end
        
        -- Mark this gamepass as "borrowed"
        local marker = Instance.new("BoolValue")
        marker.Name = "GP_" .. gamepassId
        marker.Value = true
        marker.Parent = plr.BorrowedGamepasses
        
        table.insert(GamepassBorrower.borrowedGamepasses, {
            id = gamepassId,
            marker = marker,
            borrowedAt = os.time()
        })
        
        print("✅ Created ownership marker for ID:", gamepassId)
        borrowed = true
    end)
    
    -- METHOD 4: Remove purchase restrictions from UI
    task.spawn(function()
        task.wait(1)
        removePurchaseRestrictions()
    end)
    
    return borrowed
end

-- ================================================
-- 🛠️ إزالة قيود الشراء من الواجهة
-- ================================================

local function removePurchaseRestrictions()
    print("🎨 Removing purchase restrictions from UI...")
    
    pcall(function()
        if plr.PlayerGui then
            for _, gui in pairs(plr.PlayerGui:GetChildren()) do
                if gui:IsA("ScreenGui") then
                    for _, element in pairs(gui:GetDescendants()) do
                        if element:IsA("TextLabel") or element:IsA("TextButton") then
                            local text = element.Text:lower()
                            
                            -- Hide "purchase required" messages
                            if text:find("purchase") or text:find("buy") or 
                               text:find("robux") or text:find("premium required") then
                                element.Visible = false
                            end
                            
                            -- Change "locked" to "unlocked"
                            if text:find("locked") then
                                element.Text = element.Text:gsub("locked", "UNLOCKED")
                                element.TextColor3 = Color3.fromRGB(0, 255, 0)
                            end
                            
                            -- Change prices to "FREE"
                            if text:find("%d+ robux") or text:find("%d+.-r$") then
                                element.Text = "✓ UNLOCKED"
                                element.TextColor3 = Color3.fromRGB(0, 200, 0)
                            end
                        end
                        
                        -- Disable purchase buttons
                        if element:IsA("TextButton") then
                            local text = element.Text:lower()
                            if text:find("buy") or text:find("purchase") then
                                element.Text = "✓ UNLOCKED"
                                element.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
                                element.AutoButtonColor = false
                            end
                        end
                    end
                end
            end
        end
    end)
    
    print("✅ UI restrictions removed")
end

-- ================================================
-- 📱 الواجهة الرئيسية للهاتف
-- ================================================

local function createMobileBorrowerUI()
    -- تنظيف الواجهات القديمة
    pcall(function()
        for _, gui in pairs(plr.PlayerGui:GetChildren()) do
            if gui.Name:find("GamepassBorrower") then
                gui:Destroy()
            end
        end
    end)
    
    local gui = Instance.new("ScreenGui")
    gui.Name = "GamepassBorrowerMobile"
    gui.ResetOnSpawn = false
    
    -- الإطار الرئيسي
    local main = Instance.new("Frame")
    main.Size = UDim2.new(0.95, 0, 0.35, 0)
    main.Position = UDim2.new(0.025, 0, 0.05, 0)
    main.BackgroundColor3 = Color3.fromRGB(30, 15, 50)
    main.BorderColor3 = Color3.fromRGB(150, 0, 255)
    main.BorderSizePixel = 2
    
    -- العنوان
    local title = Instance.new("TextLabel")
    title.Text = "🎭 GAMEPASS BORROWER"
    title.Size = UDim2.new(1, 0, 0.15, 0)
    title.BackgroundColor3 = Color3.fromRGB(150, 0, 255)
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Font = Enum.Font.GothamBold
    title.TextSize = IS_MOBILE and 16 or 18
    
    -- إدخال ID
    local input = Instance.new("TextBox")
    input.PlaceholderText = "Enter GamePass ID to borrow..."
    input.Text = ""
    input.Size = UDim2.new(0.9, 0, 0.15, 0)
    input.Position = UDim2.new(0.05, 0, 0.2, 0)
    input.BackgroundColor3 = Color3.fromRGB(50, 30, 70)
    input.TextColor3 = Color3.fromRGB(0, 255, 255)
    input.Font = Enum.Font.Code
    input.TextSize = 14
    input.ClearTextOnFocus = false
    
    -- زر الاستعارة
    local borrowBtn = Instance.new("TextButton")
    borrowBtn.Text = "⚡ BORROW GAMEPASS"
    borrowBtn.Size = UDim2.new(0.9, 0, 0.25, 0)
    borrowBtn.Position = UDim2.new(0.05, 0, 0.4, 0)
    borrowBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 50)
    borrowBtn.TextColor3 = Color3.new(1, 1, 1)
    borrowBtn.Font = Enum.Font.GothamBold
    borrowBtn.TextSize = IS_MOBILE and 14 or 16
    
    -- زر تنظيف القيود
    local cleanBtn = Instance.new("TextButton")
    cleanBtn.Text = "🎨 CLEAN UI RESTRICTIONS"
    cleanBtn.Size = UDim2.new(0.9, 0, 0.15, 0)
    cleanBtn.Position = UDim2.new(0.05, 0, 0.7, 0)
    cleanBtn.BackgroundColor3 = Color3.fromRGB(200, 100, 0)
    cleanBtn.TextColor3 = Color3.new(1, 1, 1)
    cleanBtn.Font = Enum.Font.GothamBold
    
    -- الحالة
    local status = Instance.new("TextLabel")
    status.Text = "Session: " .. sessionId .. "\nReady to borrow gamepasses"
    status.Size = UDim2.new(0.9, 0, 0.15, 0)
    status.Position = UDim2.new(0.05, 0, 0.88, 0)
    status.BackgroundTransparency = 1
    status.TextColor3 = Color3.fromRGB(0, 255, 255)
    status.Font = Enum.Font.Code
    status.TextSize = 10
    status.TextWrapped = true
    
    -- التجميع
    title.Parent = main
    input.Parent = main
    borrowBtn.Parent = main
    cleanBtn.Parent = main
    status.Parent = main
    main.Parent = gui
    gui.Parent = plr.PlayerGui
    
    -- ================================================
    -- وظائف الأزرار
    -- ================================================
    
    -- زر الاستعارة
    borrowBtn.MouseButton1Click:Connect(function()
        local gamepassId = tonumber(input.Text)
        if not gamepassId then
            status.Text = "❌ Enter valid GamePass ID!"
            status.TextColor3 = Color3.fromRGB(255, 50, 50)
            return
        end
        
        borrowBtn.Text = "⏳ BORROWING..."
        borrowBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
        status.Text = "Attempting to borrow Gamepass ID: " .. gamepassId
        
        task.spawn(function()
            local success = attemptGamepassBorrow(gamepassId)
            
            if success then
                status.Text = "✅ GAMEPASS BORROWED!\nID: " .. gamepassId .. 
                            "\nCheck if features unlocked"
                status.TextColor3 = Color3.fromRGB(0, 255, 0)
                
                borrowBtn.Text = "✅ BORROWED!"
                borrowBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
                
                -- Auto-clean UI after borrowing
                task.wait(1)
                removePurchaseRestrictions()
                
            else
                status.Text = "❌ Borrow failed\nGamepass may be server-verified"
                status.TextColor3 = Color3.fromRGB(255, 50, 50)
                borrowBtn.Text = "⚡ BORROW GAMEPASS"
                borrowBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 50)
            end
            
            task.wait(3)
            borrowBtn.Text = "⚡ BORROW GAMEPASS"
            borrowBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 50)
            status.Text = "Ready for next Gamepass"
            status.TextColor3 = Color3.fromRGB(0, 255, 255)
        end)
    end)
    
    -- زر تنظيف القيود
    cleanBtn.MouseButton1Click:Connect(function()
        cleanBtn.Text = "⏳ CLEANING..."
        cleanBtn.BackgroundColor3 = Color3.fromRGB(255, 150, 0)
        status.Text = "Removing purchase restrictions..."
        
        task.spawn(function()
            removePurchaseRestrictions()
            
            cleanBtn.Text = "✅ CLEANED!"
            cleanBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
            status.Text = "✓ UI restrictions removed\nPurchase buttons hidden"
            status.TextColor3 = Color3.fromRGB(0, 255, 0)
            
            task.wait(3)
            cleanBtn.Text = "🎨 CLEAN UI RESTRICTIONS"
            cleanBtn.BackgroundColor3 = Color3.fromRGB(200, 100, 0)
            status.Text = "Ready to borrow gamepasses"
            status.TextColor3 = Color3.fromRGB(0, 255, 255)
        end)
    end)
    
    -- جعلها قابلة للسحب للجوال
    makeDraggable(title, main)
    
    return gui
end

-- ================================================
-- 🛠️ وظائف مساعدة
-- ================================================

local function makeDraggable(dragArea, frame)
    local dragging = false
    local dragStart, startPos
    
    dragArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    
    dragArea.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, 
                startPos.X.Offset + delta.X,
                startPos.Y.Scale, 
                startPos.Y.Offset + delta.Y
            )
        end
    end)
end

local function showNotification(message)
    local notify = Instance.new("TextLabel")
    notify.Text = message
    notify.Size = UDim2.new(0.8, 0, 0.08, 0)
    notify.Position = UDim2.new(0.1, 0, 0.15, 0)
    notify.BackgroundColor3 = Color3.fromRGB(150, 0, 255)
    notify.TextColor3 = Color3.new(1, 1, 1)
    notify.Font = Enum.Font.GothamBold
    notify.Parent = plr.PlayerGui
    
    task.wait(3)
    pcall(function() notify:Destroy() end)
end

-- ================================================
-- 📱 التنفيذ الرئيسي
-- ================================================

print("\n" .. string.rep("=", 50))
print("🎭 GAMEPASS BORROWER v1.0")
print("⚡ Mobile Optimized")
print("🔥 loadstring() Compatible")
print(string.rep("=", 50))

task.wait(2)

-- إنشاء الواجهة
createMobileBorrowerUI()

-- إشعار البدء
showNotification("🎭 Gamepass Borrower Loaded!\nEnter ID and click BORROW")

print("\n✅ SYSTEM READY!")
print("1. Enter GamePass ID")
print("2. Click BORROW GAMEPASS")
print("3. System will attempt to 'borrow' it")
print("4. Click CLEAN UI to remove restrictions")

-- تصدير API
_G.borrowGamepass = attemptGamepassBorrow
_G.cleanUI = removePurchaseRestrictions
_G.getBorrowed = function()
    return GamepassBorrower.borrowedGamepasses
end

return "🎭 Gamepass Borrower v1.0 LOADED"
