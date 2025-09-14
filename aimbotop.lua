local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

-- Giao diện người dùng
local playerGui = player:WaitForChild("PlayerGui")
local aimUI = playerGui:WaitForChild("AimUI")
local aimFrame = aimUI:WaitForChild("AimFrame")

-- Kiểm tra và chờ các thành phần UI
local toggleButton = aimFrame:WaitForChild("ToggleButton")
local distanceTextBox = aimFrame:WaitForChild("DistanceTextBox")
local keyTextBox = aimFrame:WaitForChild("KeyTextBox")
local headButton = aimFrame:WaitForChild("HeadButton")
local torsoButton = aimFrame:WaitForChild("TorsoButton")

-- Biến điều khiển bay
local isFlying = false
local flySpeed = 50
local boostSpeed = 100

-- Biến điều khiển Aim
local isAiming = false
local isEnabled = true
local maxDistance = 100
local aimKey = Enum.KeyCode.H
local aimPart = "Head"

-- Cập nhật trạng thái nút UI
local function updateAimButtonText()
    if isEnabled then
        toggleButton.Text = "Aim: ON"
    else
        toggleButton.Text = "Aim: OFF"
    end
end

-- Hàm cập nhật bộ phận nhắm mục tiêu
local function updateAimPart(partName)
    aimPart = partName
    headButton.BackgroundColor3 = Color3.new(0.5, 0.5, 0.5)
    torsoButton.BackgroundColor3 = Color3.new(0.5, 0.5, 0.5)
    if partName == "Head" then
        headButton.BackgroundColor3 = Color3.new(0.2, 0.8, 0.2)
    elseif partName == "Torso" then
        torsoButton.BackgroundColor3 = Color3.new(0.2, 0.8, 0.2)
    end
end

-- Hàm bay
local function startFlying()
    isFlying = true
    humanoid.PlatformStand = true
    humanoid.UseJumpPower = false
    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(1, 1, 1) * 40000
    bodyVelocity.P = 2000
    bodyVelocity.Parent = rootPart
end

-- Hàm dừng bay
local function stopFlying()
    isFlying = false
    humanoid.PlatformStand = false
    humanoid.UseJumpPower = true
    local bodyVelocity = rootPart:FindFirstChild("BodyVelocity")
    if bodyVelocity then
        bodyVelocity:Destroy()
    end
end

-- Tìm mục tiêu gần nhất
local function findTarget()
    local closestTarget = nil
    local closestDistance = maxDistance
    for _, otherPlayer in pairs(Players:GetPlayers()) do
        if otherPlayer ~= player and otherPlayer.Character and otherPlayer.Character.Humanoid.Health > 0 then
            local targetPart = otherPlayer.Character:FindFirstChild(aimPart)
            if targetPart then
                local distance = (rootPart.Position - targetPart.Position).Magnitude
                if distance < closestDistance then
                    closestDistance = distance
                    closestTarget = targetPart
                end
            end
        end
    end
    return closestTarget
end

-- Bắt đầu lắng nghe sự kiện
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    
    -- Bay
    if input.KeyCode == Enum.KeyCode.F then
        if not isFlying then
            startFlying()
        else
            stopFlying()
        end
    end
    
    -- Tăng tốc bay
    if isFlying and input.KeyCode == Enum.KeyCode.LeftShift then
        local bodyVelocity = rootPart:FindFirstChild("BodyVelocity")
        if bodyVelocity then
            bodyVelocity.Velocity = rootPart.CFrame.lookVector * boostSpeed
        end
    end

    -- Kích hoạt Aim
    if input.KeyCode == aimKey and isEnabled then
        isAiming = true
    end

    -- Ẩn/hiện UI
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and input.KeyCode == Enum.KeyCode.LeftControl then
        aimUI.Visible = not aimUI.Visible
    end
end)

UserInputService.InputEnded:Connect(function(input)
    -- Dừng tăng tốc bay
    if isFlying and input.KeyCode == Enum.KeyCode.LeftShift then
        local bodyVelocity = rootPart:FindFirstChild("BodyVelocity")
        if bodyVelocity then
            bodyVelocity.Velocity = rootPart.CFrame.lookVector * flySpeed
        end
    end
    
    -- Dừng Aim
    if input.KeyCode == aimKey then
        isAiming = false
    end
end)

-- UI Click Events
toggleButton.MouseButton1Click:Connect(function()
    isEnabled = not isEnabled
    updateAimButtonText()
end)

headButton.MouseButton1Click:Connect(function()
    updateAimPart("Head")
end)

torsoButton.MouseButton1Click:Connect(function()
    updateAimPart("Torso")
end)

-- Cập nhật mỗi khung hình
RunService.Heartbeat:Connect(function()
    -- Cập nhật tốc độ bay từ UI
    local success, newFlySpeed = pcall(tonumber, aimFrame.SpeedTextBox.Text)
    if success and newFlySpeed then
        flySpeed = newFlySpeed
    end

    -- Cập nhật phím và khoảng cách Aim
    local successDistance, newDistance = pcall(tonumber, distanceTextBox.Text)
    if successDistance and newDistance then
        maxDistance = newDistance
    end

    local keyName = keyTextBox.Text:upper()
    local keyEnum = Enum.KeyCode[keyName]
    if keyEnum then
        aimKey = keyEnum
    end
    
    -- Di chuyển khi bay
    if isFlying then
        local bodyVelocity = rootPart:FindFirstChild("BodyVelocity")
        if bodyVelocity then
            local moveVector = UserInputService:GetMoveVector()
            if moveVector.Magnitude > 0 then
                bodyVelocity.Velocity = rootPart.CFrame:VectorToWorldSpace(moveVector) * flySpeed
            else
                bodyVelocity.Velocity = Vector3.new()
            end
        end
    end

    -- Nhắm mục tiêu
    if isAiming and isEnabled then
        local currentTarget = findTarget()
        if currentTarget then
            local camera = Workspace.CurrentCamera
            if camera then
                local targetPosition = currentTarget.Position
                local newCFrame = CFrame.new(camera.CFrame.Position, targetPosition)
                camera.CFrame = camera.CFrame:Lerp(newCFrame, 0.5)
            end
        end
    end
end)

-- Khởi tạo ban đầu
updateAimButtonText()
updateAimPart(aimPart)