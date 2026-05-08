-- Divine Hub v8 | Steal a Brainrot | discord.gg/db2MM7Abz
-- VERSÃO LEVE — Otimizada pra mobile

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local WS = game:GetService("Workspace")
local lp = Players.LocalPlayer
local cam = WS.CurrentCamera
local pg = lp:WaitForChild("PlayerGui")

local DC = "https://discord.gg/db2MM7Abz"
local SPD = 20

-- ════════ Helpers ════════
local function H()
    local c = lp.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function R()
    local c = lp.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

-- ════════ Estados ════════
local SpeedOn = false
local InfJumpOn = false
local AutoGrabOn = false
local PlatOn = false
local EspOn = false

-- ════════ HOOKS DE BYPASS ════════
local KICK_WORDS = {"ban","kick","detect","anticheat","punish","report"}
local function IsBad(s)
    local n = tostring(s):lower()
    for _, w in ipairs(KICK_WORDS) do
        if n:find(w, 1, true) then return true end
    end
    return false
end

-- Hook 1: namecall (anti-kick + anti-death)
pcall(function()
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        local m = getnamecallmethod()
        if m == "Kick" and (self == lp or self == lp.Character) then return end
        if m == "TakeDamage" then
            local h = H()
            if h and self == h then return end
        end
        if m == "FireServer" or m == "InvokeServer" then
            if IsBad(self.Name) then return end
        end
        if m == "ChangeState" then
            local h = H()
            local args = {...}
            if h and self == h and args[1] == Enum.HumanoidStateType.Dead then
                return
            end
        end
        return old(self, ...)
    end)
end)

-- Hook 2: newindex (anti-death + speed lock)
pcall(function()
    local old
    old = hookmetamethod(game, "__newindex", function(self, key, value)
        local k = tostring(key):lower()
        local h = H()
        if h and self == h then
            if k == "health" and type(value) == "number" and value <= 0 then
                return old(self, key, math.huge)
            end
            if k == "walkspeed" and SpeedOn and type(value) == "number" and value ~= SPD then
                return old(self, key, SPD)
            end
            if k == "platformstand" and value == true then return end
            if k == "sit" and value == true then return end
        end
        return old(self, key, value)
    end)
end)

-- Hook 3: kick na raiz do LP
pcall(function()
    local mt = getrawmetatable(lp)
    local oldKick = mt.Kick
    if oldKick then
        mt.Kick = function(self, ...)
            if self == lp then return end
            return oldKick(self, ...)
        end
    end
end)

-- ════════ ANTI-DEATH ════════
local function SetupAntiDeath(c)
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h then return end

    pcall(function() h.MaxHealth = math.huge end)
    pcall(function() h.Health = math.huge end)
    pcall(function() h.BreakJointsOnDeath = false end)

    pcall(function()
        h:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
        h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        h:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
    end)

    h:GetPropertyChangedSignal("Health"):Connect(function()
        if h.Health < 1000 then
            pcall(function() h.Health = math.huge end)
        end
    end)

    h.StateChanged:Connect(function(_, s)
        if s == Enum.HumanoidStateType.Dead then
            pcall(function() h.Health = math.huge end)
            pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end)
        end
    end)
end

lp.CharacterAdded:Connect(function(c)
    task.wait(0.4)
    SetupAntiDeath(c)
    if SpeedOn then
        task.wait(0.2)
        local h = c:FindFirstChildOfClass("Humanoid")
        if h then pcall(function() h.WalkSpeed = SPD end) end
    end
end)
if lp.Character then
    task.spawn(function() task.wait(0.2) SetupAntiDeath(lp.Character) end)
end

-- ════════ ANTI-AFK ════════
pcall(function()
    lp.Idled:Connect(function()
        local vu = game:GetService("VirtualUser")
        pcall(function()
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
end)

-- ════════ ANTI-ROLLBACK (super discreto) ════════
local lastSafe = nil
task.spawn(function()
    while task.wait(0.5) do
        local r = R()
        local h = H()
        if not r or not h then continue end
        local s = h:GetState()
        if s == Enum.HumanoidStateType.Running or s == Enum.HumanoidStateType.Landed then
            lastSafe = r.CFrame
        end
    end
end)

-- ════════ ANTI-KICK GUI ════════
pg.ChildAdded:Connect(function(g)
    if g:IsA("ScreenGui") then
        local n = g.Name:lower()
        if n:find("kick") or n:find("ban") or n:find("disconnect") then
            pcall(function() g:Destroy() end)
        end
    end
end)

-- ════════ INF JUMP ════════
local jumpCD = false
UIS.JumpRequest:Connect(function()
    if not InfJumpOn or jumpCD then return end
    local h = H()
    local r = R()
    if not h or not r then return end
    jumpCD = true
    task.delay(0.1, function() jumpCD = false end)
    local v = r.AssemblyLinearVelocity
    r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 0), v.Z)
    h:ChangeState(Enum.HumanoidStateType.Jumping)
end)

-- ════════ SPEED ════════
local function ApplySpeed()
    local h = H()
    if h then pcall(function() h.WalkSpeed = SPD end) end
end
local function ResetSpeed()
    local h = H()
    if h then pcall(function() h.WalkSpeed = 16 end) end
end

-- ════════ AUTO GRAB ════════
local prompts = {}
task.spawn(function()
    while task.wait(5) do
        if not AutoGrabOn then continue end
        local t = {}
        for _, o in ipairs(WS:GetDescendants()) do
            if o:IsA("ProximityPrompt") and (o.ObjectText == "Steal" or o.ActionText == "Steal") then
                pcall(function()
                    o.MaxActivationDistance = 40
                    o.HoldDuration = 0
                    o.RequiresLineOfSight = false
                end)
                table.insert(t, o)
            end
        end
        prompts = t
    end
end)

RunService.Heartbeat:Connect(function()
    if not AutoGrabOn then return end
    local r = R()
    if not r then return end
    local mp = r.Position
    local close, cd = nil, 40
    for i = 1, #prompts do
        local p = prompts[i]
        if p and p.Parent and p.Enabled then
            local part = p:FindFirstAncestorWhichIsA("BasePart")
            if part then
                local d = (mp - part.Position).Magnitude
                if d <= cd then cd = d close = p end
            end
        end
    end
    if close then
        if fireproximityprompt then
            pcall(function() fireproximityprompt(close) end)
        else
            pcall(function() close:InputHoldBegin() close:InputHoldEnd() end)
        end
    end
end)

-- ════════ 3RD FLOOR ════════
local plat, platConn = nil, nil
local function MkPlat()
    local r = R()
    if not r then return end
    if plat and plat.Parent then plat:Destroy() end
    plat = Instance.new("Part")
    plat.Size = Vector3.new(10,0.5,10)
    plat.BrickColor = BrickColor.new("Bright yellow")
    plat.Material = Enum.Material.Neon
    plat.Anchored = true
    plat.CanCollide = true
    plat.Parent = WS
    plat.CFrame = CFrame.new(r.Position - Vector3.new(0,3.5,0))

    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.new(0,12,0)
    bv.MaxForce = Vector3.new(0,math.huge,0)
    bv.Parent = r
    task.delay(3.5, function() if bv and bv.Parent then bv:Destroy() end end)

    if platConn then task.cancel(platConn) end
    platConn = task.spawn(function()
        while PlatOn and plat and plat.Parent do
            local rr = R()
            if rr then
                local p = rr.Position
                plat.CFrame = CFrame.new(p.X, p.Y - 3.5, p.Z)
            end
            task.wait(0.1)
        end
    end)
end
local function RmPlat()
    if platConn then pcall(function() task.cancel(platConn) end) platConn = nil end
    if plat and plat.Parent then plat:Destroy() plat = nil end
    local r = R()
    if r then
        for _, v in ipairs(r:GetChildren()) do
            if v:IsA("BodyVelocity") then v:Destroy() end
        end
    end
end

-- ════════ ESP BEST ════════
local C = Color3.fromRGB
local TIERS = {
    ["strawberry elephant"]={t=10,l="🔴 OG",c=C(255,30,30)},
    ["meowl"]={t=10,l="🔴 OG",c=C(255,30,30)},
    ["headless horseman"]={t=10,l="🔴 OG",c=C(255,30,30)},
    ["skibidi toilet"]={t=10,l="🔴 OG",c=C(255,30,30)},
    ["john pork"]={t=10,l="🔴 OG",c=C(255,30,30)},
    ["la vacca saturno"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["graipuss medussi"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["nuclearo dinossauro"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["pot hotspot"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["la grande combinasion"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["los tralaleritos"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["job job job"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["esok sekolah"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["chimpanzini spiderini"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["las vaquitas saturnitas"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["sammyini spiderini"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["las tralaleritas"]={t=9,l="🟣 SECRET",c=C(220,0,180)},
    ["cocofanto elefanto"]={t=8,l="🌟 B.GOD",c=C(255,165,0)},
    ["girafa celestre"]={t=8,l="🌟 B.GOD",c=C(255,165,0)},
    ["matteo"]={t=8,l="🌟 B.GOD",c=C(255,165,0)},
    ["odin din din dun"]={t=8,l="🌟 B.GOD",c=C(255,165,0)},
    ["tartaruga cisterna"]={t=8,l="🌟 B.GOD",c=C(255,165,0)},
    ["tralalita tralala"]={t=8,l="🌟 B.GOD",c=C(255,165,0)},
    ["tralalero tralala"]={t=7,l="⚡ MYTHIC",c=C(0,200,255)},
    ["bombardiro crocodilo"]={t=7,l="⚡ MYTHIC",c=C(0,200,255)},
    ["tung tung tung sahur"]={t=7,l="⚡ MYTHIC",c=C(0,200,255)},
    ["espresso signora"]={t=7,l="⚡ MYTHIC",c=C(0,200,255)},
    ["lirili larila"]={t=7,l="⚡ MYTHIC",c=C(0,200,255)},
    ["trippi troppi"]={t=7,l="⚡ MYTHIC",c=C(0,200,255)},
    ["bombombini gusini"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["frigo camelo"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["ballerina cappuccina"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["chimpanzini bananini"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["burbaloni loliloli"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["glorbo fruttodrillo"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["zibra zubra zibralini"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["pi pi watermelon"]={t=6,l="⭐ LEGENDARY",c=C(255,215,0)},
    ["cappuccino assassino"]={t=5,l="💜 EPIC",c=C(180,0,255)},
    ["brr brr patapim"]={t=5,l="💜 EPIC",c=C(180,0,255)},
    ["trulimero trulicina"]={t=5,l="💜 EPIC",c=C(180,0,255)},
    ["bambini crostini"]={t=5,l="💜 EPIC",c=C(180,0,255)},
    ["boneca ambalabu"]={t=5,l="💜 EPIC",c=C(180,0,255)},
    ["bandito bobritto"]={t=4,l="🔵 RARE",c=C(30,144,255)},
    ["cacto hipopotamo"]={t=4,l="🔵 RARE",c=C(30,144,255)},
    ["pipi avocado"]={t=4,l="🔵 RARE",c=C(30,144,255)},
    ["talpa di fero"]={t=3,l="🟢 UNCOMMON",c=C(0,210,80)},
    ["svinina bombardino"]={t=3,l="🟢 UNCOMMON",c=C(0,210,80)},
    ["pipi corni"]={t=3,l="🟢 UNCOMMON",c=C(0,210,80)},
    ["noobini pizzanini"]={t=1,l="⚪ COMMON",c=C(190,190,190)},
    ["tim cheese"]={t=1,l="⚪ COMMON",c=C(190,190,190)},
    ["fluriflura"]={t=1,l="⚪ COMMON",c=C(190,190,190)},
}

local function GetTier(name)
    local n = tostring(name):lower():gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if TIERS[n] then return TIERS[n] end
    local best, bestLen = nil, 0
    for k, v in pairs(TIERS) do
        if n:find(k, 1, true) and #k > bestLen then
            best = v
            bestLen = #k
        end
    end
    return best
end

local function IsConv(o)
    local cur = o.Parent
    for _ = 1, 5 do
        if not cur or cur == WS then break end
        local n = cur.Name:lower()
        if n:find("conveyor") or n:find("belt") or n:find("carpet") then return true end
        cur = cur.Parent
    end
    return false
end

local espBox, espGui, espAdr = nil, nil, nil
local function ClearESP()
    if espBox and espBox.Parent then pcall(function() espBox:Destroy() end) end
    if espGui and espGui.Parent then pcall(function() espGui:Destroy() end) end
    espBox, espGui, espAdr = nil, nil, nil
end

local function ScanBest()
    ClearESP()
    if not EspOn then return end
    local best, bestData, bestDist = nil, {t=-1}, math.huge
    local r = R()
    for _, o in ipairs(WS:GetDescendants()) do
        if o:IsA("Model") or o:IsA("BasePart") or o:IsA("MeshPart") then
            local data = GetTier(o.Name)
            if data then
                local skip = false
                for _, p in ipairs(Players:GetPlayers()) do
                    if p.Character and o:IsDescendantOf(p.Character) then
                        skip = true break
                    end
                end
                if not skip and not IsConv(o) then
                    local adr = o:IsA("Model")
                        and (o.PrimaryPart or o:FindFirstChildOfClass("BasePart")) or o
                    if adr then
                        local d = r and (r.Position - adr.Position).Magnitude or 0
                        if data.t > bestData.t or (data.t == bestData.t and d < bestDist) then
                            best = o bestData = data bestDist = d
                        end
                    end
                end
            end
        end
    end

    if best then
        local adr = best:IsA("Model")
            and (best.PrimaryPart or best:FindFirstChildOfClass("BasePart")) or best
        if adr then
            espAdr = adr
            espBox = Instance.new("SelectionBox")
            espBox.Color3 = bestData.c
            espBox.LineThickness = 0.1
            espBox.SurfaceTransparency = 0.78
            espBox.SurfaceColor3 = bestData.c
            espBox.Adornee = best
            espBox.Parent = cam

            espGui = Instance.new("BillboardGui")
            espGui.AlwaysOnTop = true
            espGui.Size = UDim2.new(0,210,0,60)
            espGui.StudsOffset = Vector3.new(0,7,0)
            espGui.Adornee = adr
            espGui.Parent = cam

            local bg = Instance.new("Frame", espGui)
            bg.Size = UDim2.new(1,0,1,0)
            bg.BackgroundColor3 = Color3.new(0,0,0)
            bg.BackgroundTransparency = 0.2
            bg.BorderSizePixel = 0
            Instance.new("UICorner", bg).CornerRadius = UDim.new(0,8)
            local sk = Instance.new("UIStroke", bg) sk.Color = bestData.c sk.Thickness = 2

            local function L(t,col,fnt,sz,y)
                local l = Instance.new("TextLabel", bg)
                l.Size = UDim2.new(1,-8,0,sz+2)
                l.Position = UDim2.new(0,4,0,y)
                l.BackgroundTransparency = 1
                l.Text = t l.TextColor3 = col l.Font = fnt l.TextSize = sz
                l.TextStrokeTransparency = 0 l.TextStrokeColor3 = Color3.new(0,0,0)
                l.TextXAlignment = Enum.TextXAlignment.Left
                return l
            end
            L("★ BEST DO SERVER ★", bestData.c, Enum.Font.GothamBold, 11, 2)
            L(bestData.l, bestData.c, Enum.Font.GothamBold, 14, 17)
            L(best.Name, Color3.new(1,1,1), Enum.Font.Gotham, 12, 33)
            local dL = L("📍 ...", C(200,200,200), Enum.Font.Gotham, 10, 48)
            dL.Name = "Dist"
        end
    end
end

task.spawn(function()
    while task.wait(0.5) do
        if EspOn and espGui and espGui.Parent and espAdr and espAdr.Parent then
            local r = R()
            if r then
                local d = math.floor((r.Position - espAdr.Position).Magnitude)
                local bg = espGui:FindFirstChildOfClass("Frame")
                if bg then
                    local lbl = bg:FindFirstChild("Dist")
                    if lbl then lbl.Text = "📍 " .. d .. "m" end
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(3) do
        if EspOn then ScanBest() end
    end
end)

-- ════════ AVISO BOAS-VINDAS ════════
task.spawn(function()
    local wG = Instance.new("ScreenGui", pg)
    wG.Name = "DivWel" wG.ResetOnSpawn = false wG.IgnoreGuiInset = true

    local back = Instance.new("Frame", wG)
    back.Size = UDim2.new(1,0,1,0) back.BackgroundColor3 = Color3.new(0,0,0)
    back.BackgroundTransparency = 0.5 back.BorderSizePixel = 0

    local card = Instance.new("Frame", back)
    card.Size = UDim2.new(0,310,0,330) card.Position = UDim2.new(0.5,-155,0.5,-165)
    card.BackgroundColor3 = C(10,0,22) card.BorderSizePixel = 0
    Instance.new("UICorner", card).CornerRadius = UDim.new(0,16)
    local cs = Instance.new("UIStroke", card) cs.Color = C(140,0,255) cs.Thickness = 3

    local hdr = Instance.new("Frame", card)
    hdr.Size = UDim2.new(1,0,0,55) hdr.BackgroundColor3 = C(100,0,210)
    Instance.new("UICorner", hdr).CornerRadius = UDim.new(0,16)

    local t = Instance.new("TextLabel", hdr)
    t.Size = UDim2.new(1,0,1,0) t.BackgroundTransparency = 1
    t.Text = "⚡ DIVINE HUB v8 ⚡"
    t.TextColor3 = Color3.new(1,1,1) t.Font = Enum.Font.GothamBlack t.TextSize = 20

    local m = Instance.new("TextLabel", card)
    m.Size = UDim2.new(1,-20,0,120) m.Position = UDim2.new(0,10,0,65)
    m.BackgroundTransparency = 1
    m.Text = "Salve, mano! 🔥\n\nObrigado por usar Divine Hub!\nO melhor script BR pra Steal a Brainrot.\n\nEntra no Discord!"
    m.TextColor3 = C(220,200,255) m.Font = Enum.Font.Gotham m.TextSize = 13 m.TextWrapped = true

    local btn = Instance.new("TextButton", card)
    btn.Size = UDim2.new(1,-40,0,42) btn.Position = UDim2.new(0,20,0,195)
    btn.BackgroundColor3 = C(88,101,242) btn.Text = "📋 COPIAR DISCORD"
    btn.TextColor3 = Color3.new(1,1,1) btn.Font = Enum.Font.GothamBold btn.TextSize = 13
    btn.BorderSizePixel = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0,10)

    btn.MouseButton1Click:Connect(function()
        local ok = false
        pcall(function()
            if setclipboard then setclipboard(DC) ok = true
            elseif toclipboard then toclipboard(DC) ok = true end
        end)
        btn.Text = ok and "✅ COPIADO!" or DC
        task.wait(2)
        btn.Text = "📋 COPIAR DISCORD"
    end)

    local lk = Instance.new("TextLabel", card)
    lk.Size = UDim2.new(1,-20,0,18) lk.Position = UDim2.new(0,10,0,242)
    lk.BackgroundTransparency = 1 lk.Text = DC
    lk.TextColor3 = C(150,180,255) lk.Font = Enum.Font.GothamSemibold lk.TextSize = 11

    local cont = Instance.new("TextButton", card)
    cont.Size = UDim2.new(1,-40,0,40) cont.Position = UDim2.new(0,20,0,272)
    cont.BackgroundColor3 = C(50,0,100) cont.Text = "USAR SCRIPT  →"
    cont.TextColor3 = Color3.new(1,1,1) cont.Font = Enum.Font.GothamBold cont.TextSize = 13
    cont.BorderSizePixel = 0
    Instance.new("UICorner", cont).CornerRadius = UDim.new(0,10)

    cont.MouseButton1Click:Connect(function()
        wG:Destroy()
    end)
end)

-- ════════ GUI PRINCIPAL ════════
task.spawn(function()
    task.wait(0.3)  -- pequena espera pra não competir com aviso

    local SG = Instance.new("ScreenGui", pg)
    SG.Name = "DivHub" SG.ResetOnSpawn = false

    local Main = Instance.new("Frame", SG)
    Main.Size = UDim2.new(0,275,0,365)
    Main.Position = UDim2.new(0.5,-137,0.5,-182)
    Main.BackgroundColor3 = C(8,0,18)
    Main.BorderSizePixel = 0
    Main.Active = true Main.Draggable = true
    Instance.new("UICorner", Main).CornerRadius = UDim.new(0,12)
    local mS = Instance.new("UIStroke", Main) mS.Color = C(130,0,255) mS.Thickness = 2

    local Hdr = Instance.new("Frame", Main)
    Hdr.Size = UDim2.new(1,0,0,44) Hdr.BackgroundColor3 = C(100,0,210)
    Instance.new("UICorner", Hdr).CornerRadius = UDim.new(0,12)

    local Tlb = Instance.new("TextLabel", Hdr)
    Tlb.Size = UDim2.new(1,-78,1,0) Tlb.Position = UDim2.new(0,10,0,0)
    Tlb.BackgroundTransparency = 1 Tlb.Text = "⚡ DIVINE HUB v8"
    Tlb.TextColor3 = Color3.new(1,1,1) Tlb.Font = Enum.Font.GothamBold Tlb.TextSize = 14
    Tlb.TextXAlignment = Enum.TextXAlignment.Left

    local DcB = Instance.new("TextButton", Hdr)
    DcB.Size = UDim2.new(0,30,0,28) DcB.Position = UDim2.new(1,-70,0.5,-14)
    DcB.BackgroundColor3 = C(88,101,242) DcB.Text = "DC"
    DcB.TextColor3 = Color3.new(1,1,1) DcB.Font = Enum.Font.GothamBold DcB.TextSize = 11
    DcB.BorderSizePixel = 0
    Instance.new("UICorner", DcB).CornerRadius = UDim.new(0,6)
    DcB.MouseButton1Click:Connect(function()
        local ok = false
        pcall(function()
            if setclipboard then setclipboard(DC) ok = true
            elseif toclipboard then toclipboard(DC) ok = true end
        end)
        DcB.Text = ok and "✅" or "DC"
        task.wait(1.5) DcB.Text = "DC"
    end)

    local Mn = Instance.new("TextButton", Hdr)
    Mn.Size = UDim2.new(0,28,0,28) Mn.Position = UDim2.new(1,-34,0.5,-14)
    Mn.BackgroundColor3 = C(50,0,100) Mn.Text = "−"
    Mn.TextColor3 = Color3.new(1,1,1) Mn.Font = Enum.Font.GothamBold Mn.TextSize = 18
    Mn.BorderSizePixel = 0
    Instance.new("UICorner", Mn).CornerRadius = UDim.new(0,6)
    local minif = false
    Mn.MouseButton1Click:Connect(function()
        minif = not minif
        Tween:Create(Main, TweenInfo.new(0.25), {
            Size = minif and UDim2.new(0,275,0,44) or UDim2.new(0,275,0,365)
        }):Play()
        Mn.Text = minif and "+" or "−"
    end)

    local function Tg(yOff, ic, lb, cb)
        local row = Instance.new("Frame", Main)
        row.Size = UDim2.new(1,-18,0,38) row.Position = UDim2.new(0,9,0,yOff)
        row.BackgroundColor3 = C(18,0,38)
        Instance.new("UICorner", row).CornerRadius = UDim.new(0,8)
        local rS = Instance.new("UIStroke", row) rS.Color = C(60,0,130)

        local l = Instance.new("TextLabel", row)
        l.Size = UDim2.new(1,-56,1,0) l.Position = UDim2.new(0,10,0,0)
        l.BackgroundTransparency = 1 l.Text = ic.."  "..lb
        l.TextColor3 = C(215,195,255) l.Font = Enum.Font.GothamSemibold l.TextSize = 12
        l.TextXAlignment = Enum.TextXAlignment.Left

        local b = Instance.new("TextButton", row)
        b.Size = UDim2.new(0,44,0,24) b.Position = UDim2.new(1,-50,0.5,-12)
        b.BackgroundColor3 = C(50,0,90) b.Text = "OFF"
        b.TextColor3 = C(180,80,255) b.Font = Enum.Font.GothamBold b.TextSize = 12
        b.BorderSizePixel = 0
        Instance.new("UICorner", b).CornerRadius = UDim.new(0,6)

        local on = false
        b.MouseButton1Click:Connect(function()
            on = not on
            b.Text = on and "ON" or "OFF"
            b.BackgroundColor3 = on and C(110,0,240) or C(50,0,90)
            b.TextColor3 = on and Color3.new(1,1,1) or C(180,80,255)
            rS.Color = on and C(140,0,255) or C(60,0,130)
            cb(on)
        end)
    end

    Tg(54, "🎯", "ESP Best Brainrot", function(s)
        EspOn = s
        if s then ScanBest() else ClearESP() end
    end)
    Tg(98, "🦘", "Infinite Jump", function(s) InfJumpOn = s end)
    Tg(142, "🚀", "Speed Boost (20)", function(s)
        SpeedOn = s
        if s then ApplySpeed() else ResetSpeed() end
    end)
    Tg(186, "🤖", "Auto Grab", function(s) AutoGrabOn = s end)
    Tg(230, "🟨", "3rd Floor", function(s)
        PlatOn = s
        if s then MkPlat() else RmPlat() end
    end)

    local sB = Instance.new("Frame", Main)
    sB.Size = UDim2.new(1,-18,0,38) sB.Position = UDim2.new(0,9,1,-82)
    sB.BackgroundColor3 = C(0,22,0)
    Instance.new("UICorner", sB).CornerRadius = UDim.new(0,8)
    Instance.new("UIStroke", sB).Color = C(0,180,60)
    local sL = Instance.new("TextLabel", sB)
    sL.Size = UDim2.new(1,-10,1,0) sL.Position = UDim2.new(0,5,0,0)
    sL.BackgroundTransparency = 1
    sL.Text = "✅ Anti-Kick • Anti-Death • Anti-AFK"
    sL.TextColor3 = C(80,230,110) sL.Font = Enum.Font.GothamBold sL.TextSize = 11

    local f = Instance.new("TextButton", Main)
    f.Size = UDim2.new(1,-18,0,30) f.Position = UDim2.new(0,9,1,-38)
    f.BackgroundColor3 = C(88,101,242)
    f.Text = "📋 " .. DC
    f.TextColor3 = Color3.new(1,1,1) f.Font = Enum.Font.GothamBold f.TextSize = 10
    Instance.new("UICorner", f).CornerRadius = UDim.new(0,8)
    f.MouseButton1Click:Connect(function()
        local ok = false
        pcall(function()
            if setclipboard then setclipboard(DC) ok = true
            elseif toclipboard then toclipboard(DC) ok = true end
        end)
        f.Text = ok and "✅ COPIADO!" or DC
        task.wait(2)
        f.Text = "📋 " .. DC
    end)
end)

print("[Divine Hub v8] Carregado!")
