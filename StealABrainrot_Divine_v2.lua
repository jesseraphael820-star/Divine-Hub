-- ██████╗ ██╗██╗   ██╗██╗███╗   ██╗███████╗    ██╗  ██╗██╗   ██╗██████╗
-- ██╔══██╗██║██║   ██║██║████╗  ██║██╔════╝    ██║  ██║██║   ██║██╔══██╗
-- ██║  ██║██║██║   ██║██║██╔██╗ ██║█████╗      ███████║██║   ██║██████╔╝
-- ██║  ██║██║╚██╗ ██╔╝██║██║╚██╗██║██╔══╝      ██╔══██║██║   ██║██╔══██╗
-- ██████╔╝██║ ╚████╔╝ ██║██║ ╚████║███████╗    ██║  ██║╚██████╔╝██████╔╝
-- ╚═════╝ ╚═╝  ╚═══╝  ╚═╝╚═╝  ╚═══╝╚══════╝    ╚═╝  ╚═╝ ╚═════╝ ╚═════╝
-- Steal a Brainrot v3 | Divine Hub — Bypasses Ultra Agressivos

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local Workspace        = game:GetService("Workspace")
local lp               = Players.LocalPlayer
local cam              = Workspace.CurrentCamera

-- ══════════════════════════════════════════════════════════════
--   BYPASS ULTRA — SEMPRE ATIVO
--   Camadas: namecall / index / newindex / Anti-Death / Anti-Rollback
-- ══════════════════════════════════════════════════════════════

-- Lista centralizada de palavras perigosas (usada em múltiplos hooks)
local DANGER_WORDS = {
    "ban","kick","report","cheat","detect","anticheat","anti_cheat",
    "flag","punish","sanction","exploit","hack","speed","fly","noclip",
    "teleport","warp","godmode","god_mode","suspicious","violation",
    "infraction","strike","warn","mute","timeout","remove","dismiss"
}
local function IsDangerous(name)
    local n = tostring(name):lower()
    for _, w in ipairs(DANGER_WORDS) do
        if n:find(w, 1, true) then return true end
    end
    return false
end

-- ── CAMADA 1 — Hook __namecall ────────────────────────────────
-- Intercepta TODOS os métodos chamados via : no jogo
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()

    -- Bloqueia :Kick() em qualquer objeto ligado ao LocalPlayer
    if method == "Kick" then
        if self == lp
        or self == lp.Character
        or (lp.Character and self:IsDescendantOf(lp.Character)) then
            return -- retorna nil silenciosamente
        end
    end

    -- Bloqueia FireServer / InvokeServer / FireClient de remotes perigosos
    if method == "FireServer" or method == "InvokeServer"
    or method == "FireClient" or method == "FireAllClients"
    or method == "InvokeClient" then
        if IsDangerous(self.Name) then return end
        -- Bloqueia também por path (ex: Remotes/AnticheatFolder/Detect)
        local path = self:GetFullName():lower()
        if IsDangerous(path) then return end
    end

    -- Bloqueia TakeDamage direto no humanoid local
    if method == "TakeDamage" then
        local char = lp.Character
        if char and self == char:FindFirstChildOfClass("Humanoid") then
            return
        end
    end

    -- Bloqueia BreakJoints (mata o char destruindo joints)
    if method == "BreakJoints" then
        local char = lp.Character
        if char and (self == char or self:IsDescendantOf(char)) then
            return
        end
    end

    -- Bloqueia Destroy no próprio character
    if method == "Destroy" then
        local char = lp.Character
        if char and (self == char or self == lp) then
            return
        end
    end

    return oldNamecall(self, ...)
end)

-- ── CAMADA 2 — Hook __index ────────────────────────────────────
-- Intercepta leitura de propriedades — retorna valores "seguros"
local oldIndex
oldIndex = hookmetamethod(game, "__index", function(self, key)
    local k = tostring(key):lower()

    -- Flags de punição → sempre false
    local falseFlags = {
        "banned","isbanned","cheating","flagged","hacking",
        "exploiting","detected","punished","sanctioned","warned"
    }
    for _, f in ipairs(falseFlags) do
        if k == f then return false end
    end

    -- Trava leitura de Health pra nunca retornar 0
    if k == "health" then
        local char = lp.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and self == hum then
                local v = oldIndex(self, key)
                if type(v) == "number" and v <= 0 then
                    return math.huge
                end
                return v
            end
        end
    end

    return oldIndex(self, key)
end)

-- ── CAMADA 3 — Hook __newindex ─────────────────────────────────
-- Intercepta escrita de propriedades — bloqueia valores perigosos
local oldNewIndex
oldNewIndex = hookmetamethod(game, "__newindex", function(self, key, value)
    local k = tostring(key):lower()
    local char = lp.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")

    -- Impede zerar Health do humanoid local
    if k == "health" and hum and self == hum then
        if type(value) == "number" and value <= 0 then
            return oldNewIndex(self, key, math.huge)
        end
    end

    -- Impede zerar MaxHealth
    if k == "maxhealth" and hum and self == hum then
        if type(value) == "number" and value < 100 then
            return -- ignora tentativa de reduzir MaxHealth
        end
    end

    -- Impede mudança de WalkSpeed pra 0 (freeze)
    if k == "walkspeed" and hum and self == hum then
        if type(value) == "number" and value <= 0 then
            return
        end
    end

    -- Impede setar Enabled = false no humanoid (paralisa char)
    if k == "enabled" and hum and self == hum then
        if value == false then return end
    end

    return oldNewIndex(self, key, value)
end)

-- ── CAMADA 4 — Anti-Death Ultra ────────────────────────────────
local function ApplyAntiDeath()
    local char = lp.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    -- Vida travada no infinito
    pcall(function() hum.MaxHealth = math.huge end)
    pcall(function() hum.Health    = math.huge end)

    -- Reage imediatamente a qualquer queda de health
    hum:GetPropertyChangedSignal("Health"):Connect(function()
        if hum.Health < 100 then
            task.defer(function()
                pcall(function() hum.Health = math.huge end)
            end)
        end
    end)

    -- Reage a mudança de estado mortal
    hum.StateChanged:Connect(function(_, new)
        if new == Enum.HumanoidStateType.Dead
        or new == Enum.HumanoidStateType.FallingDown then
            task.defer(function()
                pcall(function() hum.Health = math.huge end)
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            end)
        end
    end)

    -- Anti-ragdoll: desativa constraints físicas que causam ragdoll
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BallSocketConstraint") or d:IsA("HingeConstraint")
        or d:IsA("UniversalConstraint")  or d:IsA("RodConstraint") then
            pcall(function() d.Enabled = false end)
        end
    end

    -- Loop de segurança 0.08s (mais rápido que antes)
    task.spawn(function()
        while char and char.Parent do
            pcall(function()
                if hum and hum.Parent then
                    if hum.Health < 100
                    or hum:GetState() == Enum.HumanoidStateType.Dead then
                        hum.Health = math.huge
                        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
                    end
                end
            end)
            task.wait(0.08)
        end
    end)
end

lp.CharacterAdded:Connect(function()
    task.wait(0.25)
    ApplyAntiDeath()
end)
if lp.Character then
    task.spawn(function() task.wait(0.1) ApplyAntiDeath() end)
end

-- ── CAMADA 5 — Anti-Rollback ───────────────────────────────────
-- Detecta teleporte forçado pelo servidor e desfaz
local lastSafePos     = nil
local rollbackCooldown = false
local ROLLBACK_THRESHOLD = 30 -- studs: distância suspeita em 1 frame

RunService.Heartbeat:Connect(function()
    local char = lp.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local hum = char:FindFirstChildOfClass("Humanoid")

    -- Detecta teleporte brusco (rollback do servidor)
    if lastSafePos then
        local moved = (root.Position - lastSafePos.Position).Magnitude
        if moved > ROLLBACK_THRESHOLD and hum
        and hum:GetState() ~= Enum.HumanoidStateType.Jumping
        and hum:GetState() ~= Enum.HumanoidStateType.FreeFalling then
            -- Servidor tentou nos mover bruscamente → volta pra posição segura
            root.CFrame = lastSafePos
        end
    end

    -- Salva posição segura a cada 0.8s quando está no chão
    if not rollbackCooldown then
        if hum and (hum:GetState() == Enum.HumanoidStateType.Running
                 or hum:GetState() == Enum.HumanoidStateType.Landed) then
            lastSafePos = root.CFrame
        end
        rollbackCooldown = true
        task.delay(0.8, function() rollbackCooldown = false end)
    end
end)

-- ── CAMADA 6 — Anti-Kick via BindableEvent / Proteção extra ────
-- Sobrescreve o método Kick no namespace do LocalPlayer
pcall(function()
    local mt = getrawmetatable(lp)
    if mt then
        local oldKick = mt.Kick
        mt.Kick = function(self, ...)
            if self == lp then return end
            return oldKick(self, ...)
        end
    end
end)

-- ══════════════════════════════════════════════════════
--   INF JUMP (Toggle)
-- ══════════════════════════════════════════════════════

local infJumpEnabled = false

UserInputService.JumpRequest:Connect(function()
    if not infJumpEnabled then return end
    local char = lp.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- ══════════════════════════════════════════════════════
--   3RD FLOOR — Plataforma que SOBE O JOGADOR
--   (não teleporta, cria chão embaixo e empurra pra cima)
-- ══════════════════════════════════════════════════════

local platformEnabled = false
local platform        = nil
local liftVelocity    = nil
local platformConn    = nil

local function SpawnPlatform()
    local char = lp.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    -- Remove instâncias antigas
    if platform and platform.Parent then platform:Destroy() end
    if liftVelocity and liftVelocity.Parent then liftVelocity:Destroy() end

    -- Plataforma amarela ancorada ABAIXO do jogador (não move sozinha)
    platform = Instance.new("Part")
    platform.Name       = "DivinePlatform"
    platform.Size       = Vector3.new(10, 0.5, 10)
    platform.BrickColor = BrickColor.new("Bright yellow")
    platform.Material   = Enum.Material.Neon
    platform.Anchored   = true           -- ancorada: não cai
    platform.CanCollide = true
    platform.CastShadow = false
    platform.Parent     = Workspace

    -- Posiciona logo abaixo dos pés
    platform.CFrame = CFrame.new(root.Position - Vector3.new(0, 3.5, 0))

    -- BodyVelocity no root pra subir o jogador (não teleporta)
    liftVelocity = Instance.new("BodyVelocity")
    liftVelocity.Velocity  = Vector3.new(0, 12, 0)
    liftVelocity.MaxForce  = Vector3.new(0, math.huge, 0)
    liftVelocity.P         = 1e5
    liftVelocity.Parent    = root

    -- A plataforma segue o jogador em X/Z e fica sempre 3.5 abaixo
    if platformConn then platformConn:Disconnect() end
    platformConn = RunService.Heartbeat:Connect(function()
        if not platformEnabled then return end
        if not platform or not platform.Parent then return end
        if not root or not root.Parent then return end

        local rp = root.Position
        platform.CFrame = CFrame.new(rp.X, rp.Y - 3.5, rp.Z)
    end)

    -- Remove a velocidade de subida após 4s, mas a plataforma continua
    task.delay(4, function()
        if liftVelocity and liftVelocity.Parent then
            liftVelocity:Destroy()
            liftVelocity = nil
        end
    end)
end

local function DestroyPlatform()
    if platformConn then platformConn:Disconnect() platformConn = nil end
    if platform and platform.Parent then platform:Destroy() platform = nil end
    if liftVelocity and liftVelocity.Parent then liftVelocity:Destroy() liftVelocity = nil end

    -- Remove qualquer BodyVelocity residual no root
    local char = lp.Character
    if char then
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then
            for _, v in ipairs(root:GetChildren()) do
                if v:IsA("BodyVelocity") then v:Destroy() end
            end
        end
    end
end

-- ══════════════════════════════════════════════════════
--   ESP — TODOS OS BRAINROTS (⚪ COMUM → 🔴 OG)
--   Detecta qualquer objeto que pareça brainrot no workspace
--   Mostra: Raridade + Nome + Distância em cada um
-- ══════════════════════════════════════════════════════

local espEnabled = false
local espObjects = {}

-- ── Tabela de raridade com nomes REAIS do jogo (fonte: wiki + eldorado.gg) ──
-- Ordem: OG → Secret → Brainrot God → Mythic → Legendary → Epic → Rare → Common
-- Primeiro match vence — nomes mais específicos primeiro

local C = Color3.fromRGB
local RARITY_RULES = {

    -- 🔴 OG (os 5 únicos OGs do jogo)
    { match = "strawberry elephant",  label = "🔴 OG",          color = C(255, 30,  30) },
    { match = "meowl",                label = "🔴 OG",          color = C(255, 30,  30) },
    { match = "headless horseman",    label = "🔴 OG",          color = C(255, 30,  30) },
    { match = "skibidi toilet",       label = "🔴 OG",          color = C(255, 30,  30) },
    { match = "john pork",            label = "🔴 OG",          color = C(255, 30,  30) },

    -- 🟣 SECRET
    { match = "la vacca saturno",     label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "bisonte giuppitere",   label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "blackhole goat",       label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "agarrini la palini",   label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "karkerkar kurkur",     label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "sammyni",              label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "spyderini",            label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "la cucaracha",         label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "guerriro digitale",    label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "tortuginni",           label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "dragonfrutini",        label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "fragola la la la",     label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "dul dul dul",          label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "los tralaleritos",     label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "berryno",              label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "buho de volto",        label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "strawberrita",         label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "camera ramena",        label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "gym bros",             label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "los chillis",          label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "kalika bros",          label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "digi narwhal",         label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "griffin",              label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "dragon cannelloni",    label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "hydra bunny",          label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "cerberus",             label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "love love bear",       label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "futbolini skatini",    label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "john doe",             label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "money money bros",     label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "los hackers",          label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "duggy bros",           label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "jackorilla",           label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "dragon gingerini",     label = "🟣 SECRET",      color = C(220,  0, 180) },
    { match = "capitano moby",        label = "🟣 SECRET",      color = C(220,  0, 180) },

    -- 🌟 BRAINROT GOD
    { match = "cocofanto elefanto",   label = "🌟 B.GOD",       color = C(255, 165,   0) },
    { match = "dumborino miracello",  label = "🌟 B.GOD",       color = C(255, 165,   0) },
    { match = "karker sahur",         label = "🌟 B.GOD",       color = C(255, 165,   0) },

    -- ⚡ MYTHIC
    { match = "frigo camelo",         label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "berenjello angello",   label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "tralalero tralala",    label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "bombardiro crocodilo", label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "tung tung tung sahur", label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "bombombini gusini",    label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "ballerina cappuccino", label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "glorbo fruttodrillo",  label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "boykisser",            label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "los noobinis",         label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "tob tobi tobi",        label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "il treno giorgio",     label = "⚡ MYTHIC",      color = C(  0, 200, 255) },
    { match = "burbaloni loliloni",   label = "⚡ MYTHIC",      color = C(  0, 200, 255) },

    -- ⭐ LEGENDARY
    { match = "burbaloni loliloli",   label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "seraphino gruyero",    label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "trippi troppi troppa", label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "la vacca",             label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "pinguinetti",          label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "gattatino nyanino",    label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "chimpanzini bananini", label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "limonini",             label = "⭐ LEGENDARY",   color = C(255, 215,   0) },
    { match = "crocodilini",          label = "⭐ LEGENDARY",   color = C(255, 215,   0) },

    -- 💜 EPIC
    { match = "cappuccino assassino", label = "💜 EPIC",        color = C(180,   0, 255) },
    { match = "brr brr patapim",      label = "💜 EPIC",        color = C(180,   0, 255) },
    { match = "avocadini antilopini", label = "💜 EPIC",        color = C(180,   0, 255) },
    { match = "trulimero trulicina",  label = "💜 EPIC",        color = C(180,   0, 255) },
    { match = "bambini crostini",     label = "💜 EPIC",        color = C(180,   0, 255) },
    { match = "glorbo",               label = "💜 EPIC",        color = C(180,   0, 255) },
    { match = "paparelo",             label = "💜 EPIC",        color = C(180,   0, 255) },
    { match = "ananasinni",           label = "💜 EPIC",        color = C(180,   0, 255) },

    -- 🔵 RARE
    { match = "trippi troppi",        label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "gangster footera",     label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "bandito bobritto",     label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "boneca ambalabu",      label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "cacto hipopotamo",     label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "ta ta ta ta sahur",    label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "cupcake koala",        label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "tric trac baraboom",   label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "frogo elfo",           label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "pipi avocado",         label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "pengolino nuvoletto",  label = "🔵 RARE",        color = C( 30, 144, 255) },
    { match = "pinealotto fruttarino",label = "🔵 RARE",        color = C( 30, 144, 255) },

    -- ⚪ COMMON
    { match = "noobini pizzanini",    label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "lirili larila",        label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "liril",                label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "tim cheese",           label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "fluriflura",           label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "talpa di fero",        label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "noobini santanini",    label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "svinina bombardino",   label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "raccooni jandelini",   label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "pipi kiwi",            label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "tartaragno",           label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "pipi corni",           label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "holy arepa",           label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "noobini",              label = "⚪ COMMON",      color = C(190, 190, 190) },
    { match = "pipi",                 label = "⚪ COMMON",      color = C(190, 190, 190) },
}
-- Fallback: qualquer objeto com "brainrot" no nome → COMMON
local RARITY_DEFAULT = { label = "⚪ COMMON", color = C(190, 190, 190) }

local function GetRarity(name)
    local n = tostring(name):lower()
    for _, rule in ipairs(RARITY_RULES) do
        if n:find(rule.match, 1, true) then
            return rule
        end
    end
    return RARITY_DEFAULT
end

-- ── Detecta se objeto É um brainrot ─────────────────────────────
-- Usa TODOS os nomes reais como keywords de detecção
local DETECT_KEYWORDS = {
    -- Common
    "noobini","pizzanini","lirili","larila","liril","tim cheese","fluriflura",
    "talpa di fero","santanini","svinina","bombardino","raccooni","jandelini",
    "pipi kiwi","tartaragno","pipi corni","holy arepa",
    -- Rare
    "trippi troppi","gangster footera","bandito bobritto","boneca ambalabu",
    "cacto hipopotamo","ta ta ta","tric trac","baraboom","frogo elfo",
    "pipi avocado","pengolino","nuvoletto","pinealotto","fruttarino","cupcake koala",
    -- Epic
    "cappuccino assassino","brr brr","patapim","avocadini","antilopini",
    "trulimero","trulicina","bambini crostini","glorbo","paparelo","ananasinni",
    -- Legendary
    "burbaloni","loliloli","seraphino","gruyero","la vacca","pinguinetti",
    "gattatino","nyanino","chimpanzini","bananini","limonini","crocodilini",
    -- Mythic
    "frigo camelo","berenjello","angello","tralalero","tralala","bombardiro",
    "crocodilo","tung tung","bombombini","gusini","ballerina","cappuccino",
    "boykisser","los noobinis","tob tobi","il treno","giorgio",
    -- Brainrot God
    "cocofanto elefanto","dumborino miracello","karker sahur",
    -- Secret
    "la vacca saturno","bisonte","giuppitere","blackhole goat","agarrini",
    "karkerkar","sammyni","spyderini","la cucaracha","guerriro","tortuginni",
    "dragonfrutini","fragola","los tralaleritos","berryno","buho de volto",
    "strawberrita","camera ramena","gym bros","los chillis","kalika bros",
    "digi narwhal","griffin","dragon cannelloni","hydra bunny","cerberus",
    "love love bear","futbolini skatini","john doe","money money","los hackers",
    "duggy bros","jackorilla","dragon gingerini","capitano moby",
    -- OG
    "strawberry elephant","meowl","headless horseman","skibidi toilet","john pork",
    -- Genérico
    "brainrot",
}

local function IsBrainrot(obj)
    if not (obj:IsA("BasePart") or obj:IsA("Model") or obj:IsA("MeshPart")) then
        return false
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and obj:IsDescendantOf(p.Character) then return false end
    end
    if obj:IsDescendantOf(cam) then return false end
    if obj == Workspace.Terrain then return false end

    local name = obj.Name:lower()
    for _, kw in ipairs(DETECT_KEYWORDS) do
        if name:find(kw, 1, true) then return true end
    end
    return false
end

-- ── Cria ESP visual pra um objeto ───────────────────────────────
local function CreateESPEntry(obj)
    -- Pega o adornee (parte física pra ancorar o billboard)
    local adornee
    if obj:IsA("Model") then
        adornee = obj.PrimaryPart or obj:FindFirstChildOfClass("BasePart")
    else
        adornee = obj
    end
    if not adornee then return nil end

    local rarity = GetRarity(obj.Name)
    local color  = rarity.color

    -- SelectionBox com cor da raridade
    local box = Instance.new("SelectionBox")
    box.Color3              = color
    box.LineThickness       = 0.08
    box.SurfaceTransparency = 0.80
    box.SurfaceColor3       = color
    box.Adornee             = obj
    box.Parent              = cam

    -- BillboardGui flutuando acima do objeto
    local bb = Instance.new("BillboardGui")
    bb.AlwaysOnTop  = true
    bb.Size         = UDim2.new(0, 200, 0, 56)
    bb.StudsOffset  = Vector3.new(0, 5, 0)
    bb.Adornee      = adornee
    bb.Parent       = cam

    -- Fundo
    local bg = Instance.new("Frame", bb)
    bg.Size                   = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3       = Color3.fromRGB(0, 0, 0)
    bg.BackgroundTransparency = 0.3
    bg.BorderSizePixel        = 0
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 7)
    local bgS = Instance.new("UIStroke", bg)
    bgS.Color     = color
    bgS.Thickness = 1.8

    -- Label raridade
    local rLbl = Instance.new("TextLabel", bg)
    rLbl.Name                   = "RarityLabel"
    rLbl.Size                   = UDim2.new(1, -8, 0, 19)
    rLbl.Position               = UDim2.new(0, 4, 0, 4)
    rLbl.BackgroundTransparency = 1
    rLbl.Text                   = rarity.label
    rLbl.TextColor3             = color
    rLbl.Font                   = Enum.Font.GothamBold
    rLbl.TextSize               = 13
    rLbl.TextStrokeTransparency = 0
    rLbl.TextStrokeColor3       = Color3.new(0, 0, 0)
    rLbl.TextXAlignment         = Enum.TextXAlignment.Left

    -- Label nome
    local nLbl = Instance.new("TextLabel", bg)
    nLbl.Name                   = "NameLabel"
    nLbl.Size                   = UDim2.new(1, -8, 0, 17)
    nLbl.Position               = UDim2.new(0, 4, 0, 22)
    nLbl.BackgroundTransparency = 1
    nLbl.Text                   = obj.Name
    nLbl.TextColor3             = Color3.fromRGB(255, 255, 255)
    nLbl.Font                   = Enum.Font.Gotham
    nLbl.TextSize               = 12
    nLbl.TextStrokeTransparency = 0
    nLbl.TextStrokeColor3       = Color3.new(0, 0, 0)
    nLbl.TextXAlignment         = Enum.TextXAlignment.Left
    nLbl.TextTruncate           = Enum.TextTruncate.AtEnd

    -- Label distância
    local dLbl = Instance.new("TextLabel", bg)
    dLbl.Name                   = "DistLabel"
    dLbl.Size                   = UDim2.new(1, -8, 0, 14)
    dLbl.Position               = UDim2.new(0, 4, 0, 39)
    dLbl.BackgroundTransparency = 1
    dLbl.Text                   = "📍 ..."
    dLbl.TextColor3             = Color3.fromRGB(210, 210, 210)
    dLbl.Font                   = Enum.Font.Gotham
    dLbl.TextSize               = 10
    dLbl.TextStrokeTransparency = 0
    dLbl.TextStrokeColor3       = Color3.new(0, 0, 0)
    dLbl.TextXAlignment         = Enum.TextXAlignment.Left

    return { box = box, bb = bb, adornee = adornee }
end

local function ClearESP()
    for _, e in pairs(espObjects) do
        pcall(function()
            if e.box and e.box.Parent then e.box:Destroy() end
            if e.bb  and e.bb.Parent  then e.bb:Destroy()  end
        end)
    end
    espObjects = {}
end

-- Varre TODO o workspace — do ⚪ COMUM ao 🔴 OG
local function UpdateESP()
    ClearESP()
    if not espEnabled then return end

    local seen = {} -- evita duplicatas (model + filha)

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if not seen[obj] and IsBrainrot(obj) then
            seen[obj] = true
            -- Se for Model, marca filhas pra não criar ESP duplicado
            if obj:IsA("Model") then
                for _, child in ipairs(obj:GetDescendants()) do
                    seen[child] = true
                end
            end
            local entry = CreateESPEntry(obj)
            if entry then
                table.insert(espObjects, entry)
            end
        end
    end
end

-- Atualiza distância em tempo real + remove entradas de objetos destruídos
RunService.Heartbeat:Connect(function()
    if not espEnabled then return end
    local char = lp.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    for i = #espObjects, 1, -1 do
        local e = espObjects[i]
        if not e.adornee or not e.adornee.Parent then
            -- Objeto sumiu — limpa ESP dele
            pcall(function()
                if e.box and e.box.Parent then e.box:Destroy() end
                if e.bb  and e.bb.Parent  then e.bb:Destroy()  end
            end)
            table.remove(espObjects, i)
        else
            -- Atualiza distância
            local bg = e.bb:FindFirstChildOfClass("Frame")
            if bg then
                local dLbl = bg:FindFirstChild("DistLabel")
                if dLbl then
                    local dist = math.floor((root.Position - e.adornee.Position).Magnitude)
                    dLbl.Text = "📍 " .. dist .. "m"
                end
            end
        end
    end
end)

-- Re-varre a cada 2s pra pegar novos brainrots que spawnarem
task.spawn(function()
    while task.wait(2) do
        if espEnabled then UpdateESP() end
    end
end)

-- ══════════════════════════════════════════════════════
--                      GUI
-- ══════════════════════════════════════════════════════

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name         = "DivineHub_SAB"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent       = lp:WaitForChild("PlayerGui")

-- Frame principal
local Main = Instance.new("Frame")
Main.Name              = "Main"
Main.Size              = UDim2.new(0, 285, 0, 320)
Main.Position          = UDim2.new(0.5, -142, -1, 0)
Main.BackgroundColor3  = Color3.fromRGB(8, 0, 18)
Main.BorderSizePixel   = 0
Main.Active            = true
Main.Draggable         = true
Main.ClipsDescendants  = true
Main.Parent            = ScreenGui

Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local mainStroke = Instance.new("UIStroke", Main)
mainStroke.Color     = Color3.fromRGB(130, 0, 255)
mainStroke.Thickness = 2

local mainGrad = Instance.new("UIGradient", Main)
mainGrad.Color    = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 0, 32)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(4,  0, 14))
})
mainGrad.Rotation = 130

-- Header
local Header = Instance.new("Frame", Main)
Header.Size            = UDim2.new(1, 0, 0, 48)
Header.BackgroundColor3= Color3.fromRGB(90, 0, 190)
Header.BorderSizePixel = 0

Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 12)

local hGrad = Instance.new("UIGradient", Header)
hGrad.Color    = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(130, 0, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(55,  0, 140))
})
hGrad.Rotation = 90

local Title = Instance.new("TextLabel", Header)
Title.Size                 = UDim2.new(1, -40, 1, 0)
Title.Position             = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text                 = "⚡ DIVINE HUB  •  Steal a Brainrot"
Title.TextColor3           = Color3.fromRGB(255, 255, 255)
Title.Font                 = Enum.Font.GothamBold
Title.TextSize             = 13
Title.TextXAlignment       = Enum.TextXAlignment.Left

-- Botão minimizar no header
local MinBtn = Instance.new("TextButton", Header)
MinBtn.Size              = UDim2.new(0, 30, 0, 30)
MinBtn.Position          = UDim2.new(1, -36, 0.5, -15)
MinBtn.BackgroundColor3  = Color3.fromRGB(50, 0, 100)
MinBtn.Text              = "−"
MinBtn.TextColor3        = Color3.fromRGB(255,255,255)
MinBtn.Font              = Enum.Font.GothamBold
MinBtn.TextSize          = 18
MinBtn.BorderSizePixel   = 0
MinBtn.ZIndex            = 10
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

local minimized = false
MinBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    TweenService:Create(Main, TweenInfo.new(0.3, Enum.EasingStyle.Quart), {
        Size = minimized and UDim2.new(0, 285, 0, 48) or UDim2.new(0, 285, 0, 320)
    }):Play()
    MinBtn.Text = minimized and "+" or "−"
end)

-- ── Helper Toggle ─────────────────────────
local function MakeToggle(yOff, icon, label, onToggle)
    local row = Instance.new("Frame", Main)
    row.Size             = UDim2.new(1, -20, 0, 44)
    row.Position         = UDim2.new(0, 10, 0, yOff)
    row.BackgroundColor3 = Color3.fromRGB(18, 0, 38)
    row.BorderSizePixel  = 0
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local rowStroke = Instance.new("UIStroke", row)
    rowStroke.Color     = Color3.fromRGB(60, 0, 130)
    rowStroke.Thickness = 1

    local lbl = Instance.new("TextLabel", row)
    lbl.Size                 = UDim2.new(1, -60, 1, 0)
    lbl.Position             = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text                 = icon .. "  " .. label
    lbl.TextColor3           = Color3.fromRGB(215, 195, 255)
    lbl.Font                 = Enum.Font.GothamSemibold
    lbl.TextSize             = 13
    lbl.TextXAlignment       = Enum.TextXAlignment.Left

    local btn = Instance.new("TextButton", row)
    btn.Size             = UDim2.new(0, 46, 0, 26)
    btn.Position         = UDim2.new(1, -52, 0.5, -13)
    btn.BackgroundColor3 = Color3.fromRGB(50, 0, 90)
    btn.Text             = "OFF"
    btn.TextColor3       = Color3.fromRGB(180, 80, 255)
    btn.Font             = Enum.Font.GothamBold
    btn.TextSize         = 12
    btn.BorderSizePixel  = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local state = false
    btn.MouseButton1Click:Connect(function()
        state = not state
        if state then
            btn.Text             = "ON"
            btn.BackgroundColor3 = Color3.fromRGB(110, 0, 240)
            btn.TextColor3       = Color3.fromRGB(255, 255, 255)
            rowStroke.Color      = Color3.fromRGB(140, 0, 255)
            TweenService:Create(btn, TweenInfo.new(0.15), {
                BackgroundColor3 = Color3.fromRGB(110, 0, 240)
            }):Play()
        else
            btn.Text             = "OFF"
            btn.BackgroundColor3 = Color3.fromRGB(50, 0, 90)
            btn.TextColor3       = Color3.fromRGB(180, 80, 255)
            rowStroke.Color      = Color3.fromRGB(60, 0, 130)
        end
        onToggle(state)
    end)
end

-- ── Toggles (yOffset desde o topo do Main) ──
MakeToggle(56,  "🧠", "ESP Best Brainrot", function(s)
    espEnabled = s
    if s then UpdateESP() else ClearESP() end
end)

MakeToggle(108, "🦘", "Infinite Jump", function(s)
    infJumpEnabled = s
end)

MakeToggle(160, "🟨", "3rd Floor (Plataforma)", function(s)
    platformEnabled = s
    if s then SpawnPlatform() else DestroyPlatform() end
end)

-- ── Status bar (bypasses sempre ativos) ──────
local statusBg = Instance.new("Frame", Main)
statusBg.Size             = UDim2.new(1, -20, 0, 38)
statusBg.Position         = UDim2.new(0, 10, 1, -48)
statusBg.BackgroundColor3 = Color3.fromRGB(0, 30, 0)
statusBg.BorderSizePixel  = 0
Instance.new("UICorner", statusBg).CornerRadius = UDim.new(0, 8)

local statusStroke = Instance.new("UIStroke", statusBg)
statusStroke.Color     = Color3.fromRGB(0, 200, 80)
statusStroke.Thickness = 1

local statusLbl = Instance.new("TextLabel", statusBg)
statusLbl.Size                 = UDim2.new(1, 0, 1, 0)
statusLbl.BackgroundTransparency = 1
statusLbl.Text                 = "✅  Anti-Ban  •  Anti-Kick  •  Anti-Death  •  Anti-Rollback\n         [ BYPASSES SEMPRE ATIVOS ]"
statusLbl.TextColor3           = Color3.fromRGB(100, 255, 130)
statusLbl.Font                 = Enum.Font.Gotham
statusLbl.TextSize             = 10

-- ── Entrada animada ──────────────────────────
TweenService:Create(Main, TweenInfo.new(0.65, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
    Position = UDim2.new(0.5, -142, 0.5, -160)
}):Play()

-- ── Toast de carregamento ────────────────────
task.spawn(function()
    local tGui = Instance.new("ScreenGui")
    tGui.ResetOnSpawn = false
    tGui.Parent = lp.PlayerGui

    local tf = Instance.new("Frame", tGui)
    tf.Size             = UDim2.new(0, 290, 0, 52)
    tf.Position         = UDim2.new(0.5, -145, 1, 10)
    tf.BackgroundColor3 = Color3.fromRGB(8, 0, 18)
    tf.BorderSizePixel  = 0
    Instance.new("UICorner", tf).CornerRadius = UDim.new(0, 10)
    local ts = Instance.new("UIStroke", tf)
    ts.Color = Color3.fromRGB(120, 0, 255) ts.Thickness = 2

    local tl = Instance.new("TextLabel", tf)
    tl.Size                 = UDim2.new(1,0,1,0)
    tl.BackgroundTransparency = 1
    tl.Text                 = "⚡ Divine Hub v2 carregado!\nBypasses ativos — Steal a Brainrot"
    tl.TextColor3           = Color3.fromRGB(210, 170, 255)
    tl.Font                 = Enum.Font.GothamBold
    tl.TextSize             = 13

    TweenService:Create(tf, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
        Position = UDim2.new(0.5, -145, 1, -66)
    }):Play()
    task.wait(3.5)
    TweenService:Create(tf, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
        Position = UDim2.new(0.5, -145, 1, 10)
    }):Play()
    task.wait(0.4)
    tGui:Destroy()
end)

print("[Divine Hub v2] Steal a Brainrot — Carregado!")
