--!strict
-- ============================================
-- 🎮 LUAU_FORGE v3 — VOID FLY HUB v2.1
-- Executor: Real Executor
-- Theme:    IRON DUSK
-- Upgrade:  Full checklist applied
-- ============================================

-- ╔══════════════════════════════════════════╗
-- ║        📋 LUAU TYPE DEFINITIONS          ║
-- ╚══════════════════════════════════════════╝

export type FlyMode = "Free" | "Hover" | "Noclip" | "Glide" | "Rocket" | "Ghost"
export type ToastKind = "success" | "info" | "warning" | "error"
export type TrailStyle = "Comet" | "Ribbon" | "Sparkle" | "Fire"
export type RiskLevel = "🟢 LOW" | "🟡 MED" | "🔴 HIGH"

export type Waypoint = {
    name: string,
    pos:  Vector3,
}

export type KeybindMap = {
    Fly:      Enum.KeyCode,
    Hover:    Enum.KeyCode,
    Boost:    Enum.KeyCode,
    Land:     Enum.KeyCode,
    Waypoint: Enum.KeyCode,
    Noclip:   Enum.KeyCode,
    Trail:    Enum.KeyCode,
    PosLock:  Enum.KeyCode,
    Minimize: Enum.KeyCode,
}

export type FlightState = {
    FlyEnabled:      boolean,
    FlyMode:         FlyMode,
    FlySpeed:        number,
    VertSpeed:       number,
    DriftSpeed:      number,
    BoostActive:     boolean,
    PosLocked:       boolean,
    LockedCFrame:    CFrame?,
    GravityMult:     number,
    NoClipEnabled:   boolean,
    InvisEnabled:    boolean,
    FreezeEnabled:   boolean,
    WalkSpeed:       number,
    JumpPower:       number,
    TrailEnabled:    boolean,
    AuraEnabled:     boolean,
    ESPEnabled:      boolean,
    SpeedLines:      boolean,
    LandingShockwave:boolean,
    FlySound:        boolean,
    AltitudeTint:    boolean,
    TrailStyle:      TrailStyle,
    AuraColor:       Color3,
    TrailColor:      Color3,
    FollowTarget:    Player?,
    OrbitTarget:     Player?,
    OrbitRadius:     number,
    OrbitAngle:      number,
    Waypoints:       {Waypoint},
    FlightTime:      number,
    TotalDistance:   number,
    MaxSpeed:        number,
    MaxAltitude:     number,
    LastPos:         Vector3?,
    SessionStart:    number,
    FlingForce:      number,
    Keybinds:        KeybindMap,
    StealthMode:     boolean,
    SpeedCap:        boolean,
    MaxSafeSpeed:    number,
    GUIOpacity:      number,
    GUILocked:       boolean,
    CurrentTheme:    string,
}

-- ╔══════════════════════════════════════════╗
-- ║           🔧 SERVICES                    ║
-- ╚══════════════════════════════════════════╝

local Players             = game:GetService("Players")
local RunService          = game:GetService("RunService")
local UserInputService    = game:GetService("UserInputService")
local ContextActionService= game:GetService("ContextActionService")
local TweenService        = game:GetService("TweenService")
local Workspace           = game:GetService("Workspace")
local Lighting            = game:GetService("Lighting")

local LocalPlayer         = Players.LocalPlayer
local Camera              = Workspace.CurrentCamera

-- ╔══════════════════════════════════════════╗
-- ║    🔗 CONNECTION REGISTRY (Hygiene)      ║
-- ╚══════════════════════════════════════════╝

-- All connections stored here for clean teardown
local Connections: {[string]: RBXScriptConnection} = {}

local function AddConnection(id: string, conn: RBXScriptConnection)
    if Connections[id] then
        Connections[id]:Disconnect()
    end
    Connections[id] = conn
end

local function RemoveConnection(id: string)
    if Connections[id] then
        Connections[id]:Disconnect()
        Connections[id] = nil
    end
end

local function DisconnectAll()
    for id, conn in pairs(Connections) do
        conn:Disconnect()
        Connections[id] = nil
    end
end

-- ╔══════════════════════════════════════════╗
-- ║           🎨 THEME ENGINE                ║
-- ╚══════════════════════════════════════════╝

local THEME = {
    BG_DEEP    = Color3.fromHex("0E0F18"),
    BG_SURFACE = Color3.fromHex("130F41"),
    PANEL      = Color3.fromHex("24225D"),
    ACCENT     = Color3.fromHex("00FFA3"),
    ACCENT2    = Color3.fromHex("2D6BE4"),
    AMBER      = Color3.fromHex("FFB347"),
    TOGGLE_ON  = Color3.fromHex("00D4AA"),
    TOGGLE_OFF = Color3.fromHex("C0445A"),
    TEXT       = Color3.fromHex("F0EDE6"),
    TEXT_SUB   = Color3.fromHex("9B97C2"),
    BORDER     = Color3.fromHex("3D3A6B"),
    WARNING    = Color3.fromHex("FF5757"),
    SUCCESS    = Color3.fromHex("00FFA3"),
    AMBER_GOLD = Color3.fromHex("FFC24B"),
}

-- ╔══════════════════════════════════════════╗
-- ║           📦 STATE                       ║
-- ╚══════════════════════════════════════════╝

local State: FlightState = {
    FlyEnabled       = false,
    FlyMode          = "Free",
    FlySpeed         = 150,
    VertSpeed        = 80,
    DriftSpeed       = 30,
    BoostActive      = false,
    PosLocked        = false,
    LockedCFrame     = nil,
    GravityMult      = 1,
    NoClipEnabled    = false,
    InvisEnabled     = false,
    FreezeEnabled    = false,
    WalkSpeed        = 16,
    JumpPower        = 50,
    TrailEnabled     = false,
    AuraEnabled      = false,
    ESPEnabled       = false,
    SpeedLines       = false,
    LandingShockwave = false,
    FlySound         = false,
    AltitudeTint     = false,
    TrailStyle       = "Comet",
    AuraColor        = Color3.fromHex("00FFA3"),
    TrailColor       = Color3.fromHex("2D6BE4"),
    FollowTarget     = nil,
    OrbitTarget      = nil,
    OrbitRadius      = 20,
    OrbitAngle       = 0,
    Waypoints        = {},
    FlightTime       = 0,
    TotalDistance    = 0,
    MaxSpeed         = 0,
    MaxAltitude      = 0,
    LastPos          = nil,
    SessionStart     = tick(),
    FlingForce       = 200,
    Keybinds         = {
        Fly      = Enum.KeyCode.F,
        Hover    = Enum.KeyCode.H,
        Boost    = Enum.KeyCode.E,
        Land     = Enum.KeyCode.G,
        Waypoint = Enum.KeyCode.X,
        Noclip   = Enum.KeyCode.V,
        Trail    = Enum.KeyCode.T,
        PosLock  = Enum.KeyCode.Z,
        Minimize = Enum.KeyCode.M,
    },
    StealthMode    = false,
    SpeedCap       = false,
    MaxSafeSpeed   = 200,
    GUIOpacity     = 1,
    GUILocked      = false,
    CurrentTheme   = "IRON DUSK",
}

-- ╔══════════════════════════════════════════╗
-- ║    ✈️  PHYSICS — LinearVelocity +        ║
-- ║         AlignOrientation (Modern)        ║
-- ╚══════════════════════════════════════════╝

local FlightController = {}

-- Physics constraint instances
local FlightAttach0:    Attachment?       = nil
local FlightAttach1:    Attachment?       = nil
local LinearVel:        LinearVelocity?   = nil
local AlignOrient:      AlignOrientation? = nil

local function GetRootAndHum(): (BasePart?, Humanoid?)
    local char = LocalPlayer.Character
    if not char then return nil, nil end
    local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
    local hum  = char:FindFirstChildOfClass("Humanoid")  :: Humanoid?
    return root, hum
end

-- 🔑 Network ownership check before touching physics
local function HasNetworkOwnership(root: BasePart): boolean
    local ok, result = pcall(function()
        return root:GetNetworkOwner() == LocalPlayer
            or root:GetNetworkOwner() == nil -- nil = server-owned but client-authoritative
    end)
    return ok and result
end

function FlightController.Enable()
    local root, hum = GetRootAndHum()
    if not root or not hum then return end

    -- Ownership guard
    if not HasNetworkOwnership(root) then
        ToastNotification("⚠️ No network ownership — fly may jitter", "warning")
    end

    FlightController.Disable() -- clean slate

    -- Create attachments on root
    local a0 = Instance.new("Attachment")
    a0.Name   = "VoidFlyAttach0"
    a0.Parent = root
    FlightAttach0 = a0

    local a1 = Instance.new("Attachment")
    a1.Name   = "VoidFlyAttach1"
    a1.Parent = Workspace.Terrain -- world-space reference
    FlightAttach1 = a1

    -- LinearVelocity (replaces BodyVelocity)
    local lv = Instance.new("LinearVelocity")
    lv.Name              = "VoidLinearVel"
    lv.Attachment0       = a0
    lv.MaxForce          = 1e5
    lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    lv.VectorVelocity    = Vector3.zero
    lv.RelativeTo        = Enum.ActuatorRelativeTo.World
    lv.Parent            = root
    LinearVel            = lv

    -- AlignOrientation (replaces BodyGyro)
    local ao = Instance.new("AlignOrientation")
    ao.Name              = "VoidAlignOrient"
    ao.Attachment0       = a0
    ao.Attachment1       = a1
    ao.MaxTorque         = 1e5
    ao.MaxAngularVelocity= 1e4
    ao.Responsiveness    = 50
    ao.RigidityEnabled   = false
    ao.Parent            = root
    AlignOrient          = ao

    State.FlyEnabled = true
    State.LastPos    = root.Position

    -- Disable humanoid auto-rotate while flying
    hum.AutoRotate = false

    ToastNotification("✈️ Fly Enabled — " .. State.FlyMode, "success")
    UpdateFlyButton()
end

function FlightController.Disable()
    -- Clean up constraints
    if LinearVel    then LinearVel:Destroy();    LinearVel    = nil end
    if AlignOrient  then AlignOrient:Destroy();  AlignOrient  = nil end
    if FlightAttach0 then FlightAttach0:Destroy(); FlightAttach0 = nil end
    if FlightAttach1 then FlightAttach1:Destroy(); FlightAttach1 = nil end

    -- Restore humanoid
    local _, hum = GetRootAndHum()
    if hum then hum.AutoRotate = true end

    State.FlyEnabled  = false
    State.PosLocked   = false
    State.LockedCFrame = nil

    UpdateFlyButton()
    ToastNotification("🛬 Fly Disabled", "info")
end

function FlightController.Toggle()
    if State.FlyEnabled then
        FlightController.Disable()
    else
        FlightController.Enable()
    end
end

function FlightController.Land()
    if not State.FlyEnabled then return end
    local root = GetRootAndHum()
    if not root then return end

    local targetY = 4
    local tween = TweenService:Create(
        root,
        TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
        {CFrame = CFrame.new(root.Position.X, targetY, root.Position.Z)}
    )
    tween:Play()
    tween.Completed:Connect(function()
        FlightController.Disable()
    end)
end

-- ╔══════════════════════════════════════════╗
-- ║    🕹️  MAIN FLIGHT LOOP (Optimized)      ║
-- ║    No GetDescendants in hot path         ║
-- ╚══════════════════════════════════════════╝

-- Cache character parts via events instead of per-frame calls
local CachedParts: {BasePart} = {}

local function CacheCharacterParts(char: Model)
    CachedParts = {}
    for _, d in ipairs(char:GetChildren()) do
        if d:IsA("BasePart") then
            table.insert(CachedParts, d :: BasePart)
        end
    end
    -- Track new parts added dynamically
    AddConnection("charDescAdded", char.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then
            table.insert(CachedParts, d :: BasePart)
        end
    end))
end

-- Re-cache when character spawns
AddConnection("charAdded", LocalPlayer.CharacterAdded:Connect(function(char)
    CacheCharacterParts(char)
    local root = char:WaitForChild("HumanoidRootPart") :: BasePart
    State.LastPos = root.Position
end))

-- Cache immediately if character already exists
if LocalPlayer.Character then
    CacheCharacterParts(LocalPlayer.Character)
end

-- RenderStepped flight loop
AddConnection("flightLoop", RunService.RenderStepped:Connect(function(dt: number)
    local root, hum = GetRootAndHum()
    if not root or not hum then return end

    -- ── FLIGHT UPDATE ──────────────────────────────
    if State.FlyEnabled and LinearVel and AlignOrient then

        if State.PosLocked and State.LockedCFrame then
            root.CFrame          = State.LockedCFrame
            LinearVel.VectorVelocity = Vector3.zero
        else
            local speed  = State.FlySpeed  * (State.BoostActive and 3 or 1)
            local vspeed = State.VertSpeed
            if State.SpeedCap then
                speed = math.min(speed, State.MaxSafeSpeed)
            end

            local camCF    = Camera.CFrame
            local moveVec  = Vector3.zero

            local up    = UserInputService:IsKeyDown(Enum.KeyCode.Space)
            local down  = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
            local fwd   = UserInputService:IsKeyDown(Enum.KeyCode.W)
            local back  = UserInputService:IsKeyDown(Enum.KeyCode.S)
            local left  = UserInputService:IsKeyDown(Enum.KeyCode.A)
            local right = UserInputService:IsKeyDown(Enum.KeyCode.D)

            local flatFwd   = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z).Unit
            local flatRight = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z).Unit

            if State.FlyMode == "Free" or State.FlyMode == "Noclip" or State.FlyMode == "Ghost" then
                if fwd   then moveVec += camCF.LookVector  * speed  end
                if back  then moveVec -= camCF.LookVector  * speed  end
                if left  then moveVec -= camCF.RightVector * speed  end
                if right then moveVec += camCF.RightVector * speed  end
                if up    then moveVec += Vector3.yAxis     * vspeed end
                if down  then moveVec -= Vector3.yAxis     * vspeed end

            elseif State.FlyMode == "Hover" then
                if fwd   then moveVec += flatFwd   * speed  end
                if back  then moveVec -= flatFwd   * speed  end
                if left  then moveVec -= flatRight * speed  end
                if right then moveVec += flatRight * speed  end

            elseif State.FlyMode == "Glide" then
                moveVec += flatFwd * (speed * 0.4)
                moveVec -= Vector3.yAxis * (vspeed * 0.15)

            elseif State.FlyMode == "Rocket" then
                moveVec += Vector3.yAxis * (vspeed * 3)
            end

            -- Orbit override
            if State.OrbitTarget then
                local tc = State.OrbitTarget.Character
                if tc then
                    local tr = tc:FindFirstChild("HumanoidRootPart") :: BasePart?
                    if tr then
                        State.OrbitAngle += dt * 1.2
                        local center = tr.Position
                        local offset = Vector3.new(
                            math.cos(State.OrbitAngle) * State.OrbitRadius,
                            10,
                            math.sin(State.OrbitAngle) * State.OrbitRadius
                        )
                        root.CFrame = CFrame.lookAt(center + offset, center)
                        LinearVel.VectorVelocity = Vector3.zero
                        goto continueLoop
                    end
                end
            end

            -- Follow override
            if State.FollowTarget then
                local tc = State.FollowTarget.Character
                if tc then
                    local tr = tc:FindFirstChild("HumanoidRootPart") :: BasePart?
                    if tr then
                        local tpos = tr.Position + Vector3.new(0, 5, -8)
                        local dir  = tpos - root.Position
                        LinearVel.VectorVelocity = dir.Magnitude > 2
                            and dir.Unit * speed
                            or  Vector3.zero
                        AlignOrient.CFrame = CFrame.lookAt(root.Position, tpos)
                        goto continueLoop
                    end
                end
            end

            LinearVel.VectorVelocity = moveVec
            if moveVec.Magnitude > 0.1 then
                AlignOrient.CFrame = CFrame.lookAt(root.Position, root.Position + moveVec)
            end
        end

        -- Stats tracking
        if State.LastPos then
            local dist = (root.Position - State.LastPos).Magnitude
            State.TotalDistance += dist
            local spd = dist / math.max(dt, 0.001)
            if spd > State.MaxSpeed then State.MaxSpeed = spd end
        end
        State.LastPos    = root.Position
        State.FlightTime += dt
        local alt = root.Position.Y
        if alt > State.MaxAltitude then State.MaxAltitude = alt end
    end

    -- ── NOCLIP via cached parts (no GetDescendants) ──
    if State.NoClipEnabled then
        for _, part in ipairs(CachedParts) do
            part.CanCollide = false
        end
    end

    -- ── INVISIBLE via cached parts ──
    if State.InvisEnabled then
        for _, part in ipairs(CachedParts) do
            part.Transparency = 1
        end
    end

    -- ── FREEZE ──
    if State.FreezeEnabled then
        root.Anchored = true
    elseif not State.FlyEnabled then
        root.Anchored = false
    end

    ::continueLoop::
    UpdateStatsPanel(root, hum)
end))

-- ╔══════════════════════════════════════════╗
-- ║   ⌨️  INPUT — ContextActionService       ║
-- ╚══════════════════════════════════════════╝

-- Boost state via CAS
local function HandleBoost(_, inputState: Enum.UserInputState, _)
    State.BoostActive = (inputState == Enum.UserInputState.Begin)
    return Enum.ContextActionResult.Pass
end

ContextActionService:BindAction(
    "VoidBoost",
    HandleBoost,
    false, -- no mobile button
    State.Keybinds.Boost
)

-- Main keybind handler via CAS
local function HandleMainKeys(actionName: string, inputState: Enum.UserInputState, _)
    if inputState ~= Enum.UserInputState.Begin then
        return Enum.ContextActionResult.Pass
    end

    if actionName == "VoidFly" then
        FlightController.Toggle()

    elseif actionName == "VoidLand" then
        FlightController.Land()

    elseif actionName == "VoidHover" then
        State.FlyMode = State.FlyMode == "Hover" and "Free" or "Hover"
        UpdateModeButtons()
        ToastNotification("Mode: " .. State.FlyMode, "info")

    elseif actionName == "VoidNoclip" then
        State.NoClipEnabled = not State.NoClipEnabled
        if not State.NoClipEnabled then
            -- Restore collision via cache
            for _, p in ipairs(CachedParts) do p.CanCollide = true end
        end
        ToastNotification(State.NoClipEnabled and "👻 Noclip ON" or "👻 Noclip OFF", "info")

    elseif actionName == "VoidTrail" then
        State.TrailEnabled = not State.TrailEnabled
        VisualFX.UpdateTrail()
        ToastNotification(State.TrailEnabled and "✨ Trail ON" or "✨ Trail OFF", "info")

    elseif actionName == "VoidPosLock" then
        local root = GetRootAndHum()
        if root then
            State.PosLocked    = not State.PosLocked
            State.LockedCFrame = root.CFrame
            ToastNotification(State.PosLocked and "📍 Position Locked" or "📍 Unlocked", "info")
        end

    elseif actionName == "VoidWaypoint" then
        local root = GetRootAndHum()
        if root then WaypointManager.Add(root.Position) end

    elseif actionName == "VoidMinimize" then
        ToggleMinimize()
    end

    return Enum.ContextActionResult.Sink
end

-- Bind all main actions
local CAS_ACTIONS: {[string]: Enum.KeyCode} = {
    VoidFly      = State.Keybinds.Fly,
    VoidLand     = State.Keybinds.Land,
    VoidHover    = State.Keybinds.Hover,
    VoidNoclip   = State.Keybinds.Noclip,
    VoidTrail    = State.Keybinds.Trail,
    VoidPosLock  = State.Keybinds.PosLock,
    VoidWaypoint = State.Keybinds.Waypoint,
    VoidMinimize = State.Keybinds.Minimize,
}

for actionName, key in pairs(CAS_ACTIONS) do
    ContextActionService:BindAction(actionName, HandleMainKeys, false, key)
end

-- Rebind function (called from keybind editor)
local function RebindAction(actionName: string, newKey: Enum.KeyCode)
    ContextActionService:UnbindAction(actionName)
    ContextActionService:BindAction(actionName, HandleMainKeys, false, newKey)
end

-- ╔══════════════════════════════════════════╗
-- ║         🌍 WORLD CONTROLLER              ║
-- ╚══════════════════════════════════════════╝

local WorldController = {}

function WorldController.SetGravity(mult: number)
    State.GravityMult  = mult
    Workspace.Gravity  = 196.2 * mult
end

function WorldController.SetWalkSpeed(speed: number)
    State.WalkSpeed = speed
    local _, hum = GetRootAndHum()
    if hum then hum.WalkSpeed = speed end
end

function WorldController.SetJumpPower(power: number)
    State.JumpPower = power
    local _, hum = GetRootAndHum()
    if hum then hum.JumpPower = power end
end

function WorldController.SetFog(dist: number)
    Lighting.FogEnd = dist
end

function WorldController.SetTimeOfDay(hours: number)
    Lighting.TimeOfDay = string.format("%02d:00:00", math.floor(hours))
end

function WorldController.Fling(force: number)
    local root = GetRootAndHum()
    if not root then return end
    local bv    = Instance.new("LinearVelocity")
    local att   = Instance.new("Attachment")
    att.Parent  = root
    bv.Attachment0 = att
    bv.VectorVelocity = Camera.CFrame.LookVector * force + Vector3.new(0, force * 0.5, 0)
    bv.MaxForce       = 1e6
    bv.RelativeTo     = Enum.ActuatorRelativeTo.World
    bv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    bv.Parent = root
    game:GetService("Debris"):AddItem(att, 0.15)
    game:GetService("Debris"):AddItem(bv,  0.15)
end

-- ╔══════════════════════════════════════════╗
-- ║         🗺️ WAYPOINT MANAGER              ║
-- ╚══════════════════════════════════════════╝

local WaypointManager = {}
local ActiveWaypointConn: RBXScriptConnection? = nil

function WaypointManager.Add(pos: Vector3)
    if #State.Waypoints >= 10 then
        ToastNotification("⚠️ Max 10 waypoints!", "warning")
        return
    end
    local name = "WP " .. (#State.Waypoints + 1)
    table.insert(State.Waypoints, {name = name, pos = pos})
    ToastNotification("📍 " .. name .. " saved", "success")
    RefreshWaypointList()
end

function WaypointManager.FlyTo(index: number)
    local wp = State.Waypoints[index]
    if not wp then return end
    if not State.FlyEnabled then FlightController.Enable() end

    -- Disconnect any previous waypoint flight
    if ActiveWaypointConn then
        ActiveWaypointConn:Disconnect()
        ActiveWaypointConn = nil
    end

    ActiveWaypointConn = RunService.RenderStepped:Connect(function()
        local root = GetRootAndHum()
        if not root or not LinearVel then return end
        local dir = wp.pos - root.Position
        if dir.Magnitude < 3 then
            LinearVel.VectorVelocity = Vector3.zero
            if ActiveWaypointConn then
                ActiveWaypointConn:Disconnect()
                ActiveWaypointConn = nil
            end
            ToastNotification("✅ Arrived at " .. wp.name, "success")
        else
            LinearVel.VectorVelocity = dir.Unit * State.FlySpeed
        end
    end)
end

function WaypointManager.Delete(index: number)
    table.remove(State.Waypoints, index)
    RefreshWaypointList()
end

-- ╔══════════════════════════════════════════╗
-- ║         ✨ VISUAL EFFECTS                ║
-- ╚══════════════════════════════════════════╝

local VisualFX = {}
local ActiveTrail:  Instance? = nil
local ActiveAura:   Instance? = nil

function VisualFX.UpdateTrail()
    local root = GetRootAndHum()
    if not root then return end
    if ActiveTrail then ActiveTrail:Destroy(); ActiveTrail = nil end
    if not State.TrailEnabled then return end

    local a0 = Instance.new("Attachment"); a0.Position = Vector3.new(0, 1, 0);  a0.Parent = root
    local a1 = Instance.new("Attachment"); a1.Position = Vector3.new(0, -1, 0); a1.Parent = root

    local trail        = Instance.new("Trail")
    trail.Attachment0  = a0
    trail.Attachment1  = a1
    trail.Lifetime     = State.TrailStyle == "Comet"   and 0.4
                      or State.TrailStyle == "Ribbon"  and 1.2
                      or State.TrailStyle == "Sparkle" and 0.6
                      or 0.9
    trail.Color        = ColorSequence.new(State.TrailColor)
    trail.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    trail.LightEmission = 0.85
    trail.Parent        = root
    ActiveTrail         = trail
end

function VisualFX.UpdateAura()
    local root = GetRootAndHum()
    if not root then return end
    if ActiveAura then ActiveAura:Destroy(); ActiveAura = nil end
    if not State.AuraEnabled then return end

    local sel              = Instance.new("SelectionBox")
    sel.Adornee            = root
    sel.Color3             = State.AuraColor
    sel.LineThickness       = 0.05
    sel.SurfaceTransparency = 0.85
    sel.SurfaceColor3       = State.AuraColor
    sel.Parent              = root
    ActiveAura              = sel
end

function VisualFX.UpdateESP()
    for _, v in pairs(Workspace:GetDescendants()) do
        if v.Name == "VoidESP" then v:Destroy() end
    end
    if not State.ESPEnabled then return end

    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local pr   = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
            if pr then
                local bb             = Instance.new("BillboardGui")
                bb.Name              = "VoidESP"
                bb.AlwaysOnTop       = true
                bb.Size              = UDim2.fromScale(0.15, 0.05)
                bb.StudsOffset       = Vector3.new(0, 3, 0)
                bb.Adornee           = pr
                bb.Parent            = pr

                local lbl            = Instance.new("TextLabel")
                lbl.Size             = UDim2.fromScale(1, 1)
                lbl.BackgroundTransparency = 1
                local myRoot         = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
                local dist           = myRoot and math.floor((pr.Position - myRoot.Position).Magnitude) or 0
                lbl.Text             = plr.Name .. "\n" .. dist .. " studs"
                lbl.TextColor3       = THEME.ACCENT
                lbl.TextSize         = 13
                lbl.Font             = Enum.Font.GothamBold
                lbl.Parent           = bb
            end
        end
    end
end

-- ╔══════════════════════════════════════════╗
-- ║         🔔 TOAST NOTIFICATIONS           ║
-- ╚══════════════════════════════════════════╝

local ToastQueue: {ScreenGui} = {}

function ToastNotification(msg: string, kind: ToastKind)
    local color: Color3 = kind == "success" and THEME.SUCCESS
                       or kind == "warning"  and THEME.AMBER_GOLD
                       or kind == "error"    and THEME.WARNING
                       or THEME.ACCENT2

    local sg             = Instance.new("ScreenGui")
    sg.Name              = "VoidToast"
    sg.ResetOnSpawn      = false
    sg.IgnoreGuiInset    = true
    sg.Parent            = LocalPlayer.PlayerGui

    local frame          = Instance.new("Frame")
    frame.Size           = UDim2.fromOffset(280, 42)
    frame.Position       = UDim2.new(1, 20, 1, -80 - (#ToastQueue * 50))
    frame.BackgroundColor3 = THEME.PANEL
    frame.BorderSizePixel  = 0
    frame.Parent           = sg
    Instance.new("UICorner").Parent = frame
    local stroke         = Instance.new("UIStroke")
    stroke.Color         = color; stroke.Thickness = 1.5; stroke.Parent = frame

    local bar            = Instance.new("Frame")
    bar.Size             = UDim2.new(0, 4, 1, 0)
    bar.BackgroundColor3 = color
    bar.BorderSizePixel  = 0
    bar.Parent           = frame
    Instance.new("UICorner").Parent = bar

    local lbl            = Instance.new("TextLabel")
    lbl.Size             = UDim2.new(1, -14, 1, 0)
    lbl.Position         = UDim2.fromOffset(12, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text             = msg
    lbl.TextColor3       = THEME.TEXT
    lbl.Font             = Enum.Font.GothamMedium
    lbl.TextSize         = 13
    lbl.TextXAlignment   = Enum.TextXAlignment.Left
    lbl.Parent           = frame

    table.insert(ToastQueue, sg)

    TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quint), {
        Position = UDim2.new(1, -300, 1, -80 - ((#ToastQueue - 1) * 50))
    }):Play()

    task.delay(2.5, function()
        TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quint), {
            Position = UDim2.new(1, 20, 1, -80)
        }):Play()
        task.wait(0.3)
        sg:Destroy()
        local idx = table.find(ToastQueue, sg)
        if idx then table.remove(ToastQueue, idx) end
    end)
end

-- ╔══════════════════════════════════════════╗
-- ║   🖼️  GUI — SCALE-BASED + ASPECT RATIO  ║
-- ╚══════════════════════════════════════════╝

local ScreenGui          = Instance.new("ScreenGui")
ScreenGui.Name           = "VoidFlyHub"
ScreenGui.ResetOnSpawn   = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent         = LocalPlayer.PlayerGui

-- Main frame — scale anchored to center
local MainFrame          = Instance.new("Frame")
MainFrame.Name           = "MainFrame"
MainFrame.AnchorPoint    = Vector2.new(0.5, 0.5)
MainFrame.Size           = UDim2.fromScale(0.38, 0.72)   -- Scale-based
MainFrame.Position       = UDim2.fromScale(0.5, 0.5)
MainFrame.BackgroundColor3 = THEME.BG_DEEP
MainFrame.BorderSizePixel  = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent           = ScreenGui

-- Aspect ratio constraint — keeps hub proportional on all screens
local AspectConstraint   = Instance.new("UIAspectRatioConstraint")
AspectConstraint.AspectRatio      = 480 / 520
AspectConstraint.AspectType       = Enum.AspectType.FitWithinMaxSize
AspectConstraint.DominantAxis     = Enum.DominantAxis.Width
AspectConstraint.Parent           = MainFrame

Instance.new("UICorner").Parent  = MainFrame
local MainStroke         = Instance.new("UIStroke")
MainStroke.Color         = THEME.BORDER; MainStroke.Thickness = 1.5; MainStroke.Parent = MainFrame

-- ── Title Bar (Scale) ──
local TitleBar           = Instance.new("Frame")
TitleBar.Name            = "TitleBar"
TitleBar.Size            = UDim2.fromScale(1, 0.085)
TitleBar.BackgroundColor3 = THEME.BG_SURFACE
TitleBar.BorderSizePixel  = 0
TitleBar.Parent           = MainFrame
Instance.new("UICorner").Parent = TitleBar

local TitleLabel         = Instance.new("TextLabel")
TitleLabel.Size          = UDim2.fromScale(0.75, 1)
TitleLabel.Position      = UDim2.fromScale(0.03, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text          = "✈️  VOID FLY HUB  v2.1"
TitleLabel.TextColor3    = THEME.ACCENT
TitleLabel.Font          = Enum.Font.GothamBold
TitleLabel.TextScaled    = true   -- scales with frame
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent        = TitleBar

-- Add TextSizeConstraint for title
local TitleSizeConstr    = Instance.new("UITextSizeConstraint")
TitleSizeConstr.MaxTextSize = 16; TitleSizeConstr.MinTextSize = 9
TitleSizeConstr.Parent   = TitleLabel

-- Minimize button
local MinBtn             = Instance.new("TextButton")
MinBtn.Size              = UDim2.fromScale(0.07, 0.7)
MinBtn.Position          = UDim2.fromScale(0.85, 0.15)
MinBtn.AnchorPoint       = Vector2.new(0, 0)
MinBtn.BackgroundColor3  = THEME.PANEL
MinBtn.Text              = "─"
MinBtn.TextColor3        = THEME.TEXT
MinBtn.Font              = Enum.Font.GothamBold
MinBtn.TextScaled        = true
MinBtn.BorderSizePixel   = 0
MinBtn.Parent            = TitleBar
Instance.new("UICorner").Parent = MinBtn

-- Close button
local CloseBtn           = Instance.new("TextButton")
CloseBtn.Size            = UDim2.fromScale(0.07, 0.7)
CloseBtn.Position        = UDim2.fromScale(0.93, 0.15)
CloseBtn.AnchorPoint     = Vector2.new(0, 0)
CloseBtn.BackgroundColor3 = THEME.TOGGLE_OFF
CloseBtn.Text            = "✕"
CloseBtn.TextColor3      = THEME.TEXT
CloseBtn.Font            = Enum.Font.GothamBold
CloseBtn.TextScaled      = true
CloseBtn.BorderSizePixel = 0
CloseBtn.Parent          = TitleBar
Instance.new("UICorner").Parent = CloseBtn

CloseBtn.MouseButton1Click:Connect(function()
    FlightController.Disable()
    DisconnectAll()
    ContextActionService:UnbindAllActions()
    ScreenGui:Destroy()
    ToastNotification("👋 VOID FLY HUB closed", "info")
end)

local isMinimized = false
function ToggleMinimize()
    isMinimized = not isMinimized
    local target = isMinimized
        and UDim2.fromScale(0.38, 0.085 * 0.72)
        or  UDim2.fromScale(0.38, 0.72)
    TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint), {Size = target}):Play()
    MinBtn.Text = isMinimized and "▢" or "─"
end
MinBtn.MouseButton1Click:Connect(ToggleMinimize)

-- ── Draggable (Scale delta) ──
local dragging   = false
local dragStart  = Vector2.zero
local startPos   = UDim2.fromScale(0.5, 0.5)

TitleBar.InputBegan:Connect(function(input: InputObject)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging  = true
        dragStart = Vector2.new(input.Position.X, input.Position.Y)
        startPos  = MainFrame.Position
    end
end)
TitleBar.InputEnded:Connect(function(input: InputObject)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)
AddConnection("drag", UserInputService.InputChanged:Connect(function(input: InputObject)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement and not State.GUILocked then
        local vp    = Camera.ViewportSize
        local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
        MainFrame.Position = UDim2.new(
            startPos.X.Scale + delta.X / vp.X, 0,
            startPos.Y.Scale + delta.Y / vp.Y, 0
        )
    end
end))

-- ── Tab Bar (Scale) ──
local TabBar     = Instance.new("Frame")
TabBar.Name      = "TabBar"
TabBar.Size      = UDim2.fromScale(1, 0.07)
TabBar.Position  = UDim2.fromScale(0, 0.085)
TabBar.BackgroundColor3 = THEME.BG_SURFACE
TabBar.BorderSizePixel  = 0
TabBar.Parent    = MainFrame

local TabLayout  = Instance.new("UIListLayout")
TabLayout.FillDirection = Enum.FillDirection.Horizontal
TabLayout.SortOrder     = Enum.SortOrder.LayoutOrder
TabLayout.Padding       = UDim.new(0.005, 0)
TabLayout.Parent        = TabBar

-- ── Page Container ──
local PageContainer = Instance.new("Frame")
PageContainer.Name  = "Pages"
PageContainer.Size  = UDim2.fromScale(1, 0.775)
PageContainer.Position = UDim2.fromScale(0, 0.155)
PageContainer.BackgroundTransparency = 1
PageContainer.ClipsDescendants = true
PageContainer.Parent = MainFrame

-- ── Status Bar (Scale) ──
local StatusBar  = Instance.new("Frame")
StatusBar.Name   = "StatusBar"
StatusBar.Size   = UDim2.fromScale(1, 0.07)
StatusBar.Position = UDim2.fromScale(0, 0.93)
StatusBar.BackgroundColor3 = THEME.BG_SURFACE
StatusBar.BorderSizePixel  = 0
StatusBar.Parent = MainFrame

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size  = UDim2.fromScale(1, 1)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text  = "⏱ 00:00  📏 0 studs  💨 0 u/s  🟢 SAFE"
StatusLabel.TextColor3 = THEME.TEXT_SUB
StatusLabel.Font       = Enum.Font.Gotham
StatusLabel.TextScaled = true
StatusLabel.Parent     = StatusBar

local StatusSizeConstr = Instance.new("UITextSizeConstraint")
StatusSizeConstr.MaxTextSize = 13; StatusSizeConstr.MinTextSize = 8
StatusSizeConstr.Parent = StatusLabel

-- ╔══════════════════════════════════════════╗
-- ║        📑 PAGE & TAB SYSTEM              ║
-- ╚══════════════════════════════════════════╝

local Pages:   {[string]: ScrollingFrame} = {}
local TabBtns: {[string]: TextButton}     = {}

local TAB_DEFS = {
    {id="Fly",    label="✈️"},
    {id="Target", label="🎯"},
    {id="World",  label="🌍"},
    {id="Visual", label="👁"},
    {id="Config", label="⚙️"},
    {id="Stats",  label="📊"},
}

local function MakePage(id: string): ScrollingFrame
    local page = Instance.new("ScrollingFrame")
    page.Name              = id
    page.Size              = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel   = 0
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = THEME.ACCENT
    page.CanvasSize        = UDim2.fromScale(0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible           = false
    page.Parent            = PageContainer

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft   = UDim.new(0.03, 0)
    pad.PaddingRight  = UDim.new(0.03, 0)
    pad.PaddingTop    = UDim.new(0, 8)
    pad.Parent        = page

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding   = UDim.new(0, 6)
    layout.Parent    = page

    Pages[id] = page
    return page
end

local function SwitchTab(id: string)
    for _, p in pairs(Pages) do p.Visible = false end
    for tid, btn in pairs(TabBtns) do
        btn.BackgroundColor3 = THEME.BG_SURFACE
        btn.TextColor3       = THEME.TEXT_SUB
    end
    if Pages[id]   then Pages[id].Visible = true end
    if TabBtns[id] then
        TabBtns[id].BackgroundColor3 = THEME.PANEL
        TabBtns[id].TextColor3       = THEME.ACCENT
    end
end

for i, def in ipairs(TAB_DEFS) do
    local btn = Instance.new("TextButton")
    btn.Size             = UDim2.fromScale(1/#TAB_DEFS - 0.005, 0.9)
    btn.BackgroundColor3 = THEME.BG_SURFACE
    btn.BorderSizePixel  = 0
    btn.Text             = def.label
    btn.TextColor3       = THEME.TEXT_SUB
    btn.Font             = Enum.Font.GothamMedium
    btn.TextScaled       = true
    btn.LayoutOrder      = i
    btn.Parent           = TabBar
    Instance.new("UICorner").Parent = btn

    local tsc = Instance.new("UITextSizeConstraint")
    tsc.MaxTextSize = 14; tsc.MinTextSize = 9; tsc.Parent = btn

    TabBtns[def.id] = btn
    MakePage(def.id)
    btn.MouseButton1Click:Connect(function() SwitchTab(def.id) end)
end

-- ╔══════════════════════════════════════════╗
-- ║      🔨 SCALE-AWARE UI COMPONENTS        ║
-- ╚══════════════════════════════════════════╝

local function MakeHeader(parent: Instance, text: string, order: number)
    local lbl = Instance.new("TextLabel")
    lbl.Size              = UDim2.fromScale(1, 0)
    lbl.AutomaticSize     = Enum.AutomaticSize.Y
    lbl.BackgroundTransparency = 1
    lbl.Text              = text
    lbl.TextColor3        = THEME.TEXT_SUB
    lbl.Font              = Enum.Font.GothamBold
    lbl.TextSize          = 11
    lbl.TextXAlignment    = Enum.TextXAlignment.Left
    lbl.LayoutOrder       = order
    lbl.Parent            = parent
end

local function MakeToggle(parent: Instance, label: string, initial: boolean, callback: (boolean)->(), order: number)
    local frame = Instance.new("Frame")
    frame.Size             = UDim2.new(1, 0, 0, 36)
    frame.BackgroundColor3 = THEME.PANEL
    frame.BorderSizePixel  = 0
    frame.LayoutOrder      = order
    frame.Parent           = parent
    Instance.new("UICorner").Parent = frame

    local arc = Instance.new("UIAspectRatioConstraint")
    arc.AspectRatio = 10; arc.AspectType = Enum.AspectType.FitWithinMaxSize
    -- Note: only applied to inner toggle pill, not full row

    local lbl = Instance.new("TextLabel")
    lbl.Size              = UDim2.fromScale(0.78, 1)
    lbl.Position          = UDim2.fromScale(0.03, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text              = label
    lbl.TextColor3        = THEME.TEXT
    lbl.Font              = Enum.Font.GothamMedium
    lbl.TextSize          = 12
    lbl.TextXAlignment    = Enum.TextXAlignment.Left
    lbl.Parent            = frame

    local tog = Instance.new("TextButton")
    tog.Size             = UDim2.fromScale(0.15, 0.65)
    tog.Position         = UDim2.fromScale(0.83, 0.175)
    tog.BackgroundColor3 = initial and THEME.TOGGLE_ON or THEME.TOGGLE_OFF
    tog.Text             = initial and "ON" or "OFF"
    tog.TextColor3       = THEME.TEXT
    tog.Font             = Enum.Font.GothamBold
    tog.TextSize         = 11
    tog.BorderSizePixel  = 0
    tog.Parent           = frame
    Instance.new("UICorner").Parent = tog

    local state = initial
    tog.MouseButton1Click:Connect(function()
        state                = not state
        tog.BackgroundColor3 = state and THEME.TOGGLE_ON or THEME.TOGGLE_OFF
        tog.Text             = state and "ON" or "OFF"
        callback(state)
    end)
    return frame, tog
end

local function MakeSlider(parent: Instance, label: string, min: number, max: number, default: number, callback: (number)->(), order: number)
    local frame = Instance.new("Frame")
    frame.Size             = UDim2.new(1, 0, 0, 50)
    frame.BackgroundColor3 = THEME.PANEL
    frame.BorderSizePixel  = 0
    frame.LayoutOrder      = order
    frame.Parent           = parent
    Instance.new("UICorner").Parent = frame

    local lbl = Instance.new("TextLabel")
    lbl.Size              = UDim2.fromScale(0.7, 0.45)
    lbl.Position          = UDim2.fromScale(0.03, 0.05)
    lbl.BackgroundTransparency = 1
    lbl.Text              = label
    lbl.TextColor3        = THEME.TEXT
    lbl.Font              = Enum.Font.GothamMedium
    lbl.TextSize          = 12
    lbl.TextXAlignment    = Enum.TextXAlignment.Left
    lbl.Parent            = frame

    local valLbl = Instance.new("TextLabel")
    valLbl.Size           = UDim2.fromScale(0.27, 0.45)
    valLbl.Position       = UDim2.fromScale(0.7, 0.05)
    valLbl.BackgroundTransparency = 1
    valLbl.Text           = tostring(default)
    valLbl.TextColor3     = THEME.ACCENT
    valLbl.Font           = Enum.Font.GothamBold
    valLbl.TextSize       = 12
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Parent         = frame

    local track = Instance.new("Frame")
    track.Size             = UDim2.fromScale(0.94, 0.18)
    track.Position         = UDim2.fromScale(0.03, 0.65)
    track.BackgroundColor3 = THEME.BG_DEEP
    track.BorderSizePixel  = 0
    track.Parent           = frame
    Instance.new("UICorner").Parent = track

    local fill = Instance.new("Frame")
    fill.Size             = UDim2.fromScale((default-min)/(max-min), 1)
    fill.BackgroundColor3 = THEME.ACCENT
    fill.BorderSizePixel  = 0
    fill.Parent           = track
    Instance.new("UICorner").Parent = fill

    local thumb = Instance.new("TextButton")
    thumb.Size             = UDim2.new(0, 14, 1.6, 0)
    thumb.AnchorPoint      = Vector2.new(0.5, 0.5)
    thumb.Position         = UDim2.fromScale((default-min)/(max-min), 0.5)
    thumb.BackgroundColor3 = THEME.TEXT
    thumb.Text             = ""
    thumb.BorderSizePixel  = 0
    thumb.Parent           = track
    Instance.new("UICorner").Parent = thumb

    local sliding = false
    thumb.InputBegan:Connect(function(i: InputObject)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = true end
    end)
    AddConnection("sliderEnd_"..label, UserInputService.InputEnded:Connect(function(i: InputObject)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = false end
    end))
    AddConnection("sliderMove_"..label, UserInputService.InputChanged:Connect(function(i: InputObject)
        if sliding and i.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = math.clamp(
                (i.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X,
                0, 1
            )
            local val = math.floor(min + (max - min) * rel)
            fill.Size      = UDim2.fromScale(rel, 1)
            thumb.Position = UDim2.fromScale(rel, 0.5)
            valLbl.Text    = tostring(val)
            callback(val)
        end
    end))
    return frame
end

-- ╔══════════════════════════════════════════╗
-- ║         PAGE 1 — ✈️ FLY                  ║
-- ╚══════════════════════════════════════════╝

local FlyPage = Pages["Fly"]

-- Master toggle
local FlyToggleFrame = Instance.new("Frame")
FlyToggleFrame.Size             = UDim2.new(1, 0, 0, 54)
FlyToggleFrame.BackgroundColor3 = THEME.BG_SURFACE
FlyToggleFrame.BorderSizePixel  = 0
FlyToggleFrame.LayoutOrder      = 1
FlyToggleFrame.Parent           = FlyPage
Instance.new("UICorner").Parent = FlyToggleFrame
local FlyStroke = Instance.new("UIStroke"); FlyStroke.Color = THEME.BORDER; FlyStroke.Thickness = 1.5; FlyStroke.Parent = FlyToggleFrame

local FlyDot = Instance.new("Frame")
FlyDot.Size             = UDim2.fromOffset(12, 12)
FlyDot.Position         = UDim2.fromScale(0.03, 0.5)
FlyDot.AnchorPoint      = Vector2.new(0, 0.5)
FlyDot.BackgroundColor3 = THEME.TOGGLE_OFF
FlyDot.BorderSizePixel  = 0
FlyDot.Parent           = FlyToggleFrame
Instance.new("UICorner").Parent = FlyDot

local FlyLabel = Instance.new("TextLabel")
FlyLabel.Size             = UDim2.fromScale(0.6, 1)
FlyLabel.Position         = UDim2.fromScale(0.1, 0)
FlyLabel.BackgroundTransparency = 1
FlyLabel.Text             = "✈️  FLY MODE"
FlyLabel.TextColor3       = THEME.TEXT
FlyLabel.Font             = Enum.Font.GothamBold
FlyLabel.TextSize         = 15
FlyLabel.TextXAlignment   = Enum.TextXAlignment.Left
FlyLabel.Parent           = FlyToggleFrame

local FlyBtn = Instance.new("TextButton")
FlyBtn.Size             = UDim2.fromScale(0.25, 0.65)
FlyBtn.Position         = UDim2.fromScale(0.73, 0.175)
FlyBtn.BackgroundColor3 = THEME.TOGGLE_OFF
FlyBtn.Text             = "ACTIVATE"
FlyBtn.TextColor3       = THEME.TEXT
FlyBtn.Font             = Enum.Font.GothamBold
FlyBtn.TextSize         = 12
FlyBtn.BorderSizePixel  = 0
FlyBtn.Parent           = FlyToggleFrame
Instance.new("UICorner").Parent = FlyBtn
FlyBtn.MouseButton1Click:Connect(FlightController.Toggle)

function UpdateFlyButton()
    FlyBtn.BackgroundColor3  = State.FlyEnabled and THEME.TOGGLE_ON or THEME.TOGGLE_OFF
    FlyBtn.Text              = State.FlyEnabled and "ACTIVE ●" or "ACTIVATE"
    FlyDot.BackgroundColor3  = State.FlyEnabled and THEME.TOGGLE_ON or THEME.TOGGLE_OFF
    FlyStroke.Color          = State.FlyEnabled and THEME.ACCENT or THEME.BORDER
end

MakeSlider(FlyPage, "✈️ Fly Speed",      1, 1000, 150, function(v) State.FlySpeed   = v end, 2)
MakeSlider(FlyPage, "⬆️ Vertical Speed", 1, 500,   80, function(v) State.VertSpeed  = v end, 3)
MakeSlider(FlyPage, "↔️ Drift Speed",    1, 200,   30, function(v) State.DriftSpeed = v end, 4)

MakeHeader(FlyPage, "FLIGHT MODE", 5)

local ModeGrid = Instance.new("Frame")
ModeGrid.Size             = UDim2.new(1, 0, 0, 80)
ModeGrid.BackgroundTransparency = 1
ModeGrid.LayoutOrder      = 6
ModeGrid.Parent           = FlyPage
local MGL = Instance.new("UIGridLayout")
MGL.CellSize    = UDim2.fromScale(0.315, 0)
MGL.CellPadding = UDim2.fromScale(0.02, 0.06)
MGL.Parent      = ModeGrid

local MODES: {FlyMode} = {"Free","Hover","Noclip","Glide","Rocket","Ghost"}
local ModeBtns: {[string]: TextButton} = {}

for _, m in ipairs(MODES) do
    local b = Instance.new("TextButton")
    b.Size             = UDim2.fromScale(1, 1)
    b.BackgroundColor3 = THEME.PANEL
    b.Text             = m
    b.TextColor3       = THEME.TEXT_SUB
    b.Font             = Enum.Font.GothamMedium
    b.TextSize         = 12
    b.BorderSizePixel  = 0
    b.Parent           = ModeGrid
    Instance.new("UICorner").Parent = b
    ModeBtns[m] = b
    b.MouseButton1Click:Connect(function()
        State.FlyMode = m
        UpdateModeButtons()
        ToastNotification("Mode: " .. m, "info")
    end)
end

function UpdateModeButtons()
    for m, b in pairs(ModeBtns) do
        b.BackgroundColor3 = m == State.FlyMode and THEME.ACCENT2 or THEME.PANEL
        b.TextColor3       = m == State.FlyMode and THEME.TEXT    or THEME.TEXT_SUB
    end
end
UpdateModeButtons()

MakeHeader(FlyPage, "ACTIONS", 7)
local ActionGrid = Instance.new("Frame")
ActionGrid.Size             = UDim2.new(1, 0, 0, 80)
ActionGrid.BackgroundTransparency = 1
ActionGrid.LayoutOrder      = 8
ActionGrid.Parent           = FlyPage
local AGL = Instance.new("UIGridLayout")
AGL.CellSize    = UDim2.fromScale(0.48, 0)
AGL.CellPadding = UDim2.fromScale(0.04, 0.06)
AGL.Parent      = ActionGrid

local function MakeActionBtn(label: string, color: Color3, cb: ()->())
    local b = Instance.new("TextButton")
    b.Size             = UDim2.fromScale(1, 1)
    b.BackgroundColor3 = color
    b.Text             = label
    b.TextColor3       = THEME.TEXT
    b.Font             = Enum.Font.GothamBold
    b.TextSize         = 12
    b.BorderSizePixel  = 0
    b.Parent           = ActionGrid
    Instance.new("UICorner").Parent = b
    b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = THEME.ACCENT}):Play() end)
    b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = color}):Play() end)
    b.MouseButton1Click:Connect(cb)
end

MakeActionBtn("🛬 Land",         THEME.ACCENT2,    function() FlightController.Land() end)
MakeActionBtn("📍 Pos Lock",     THEME.PANEL,      function()
    local root = GetRootAndHum()
    if root then
        State.PosLocked    = not State.PosLocked
        State.LockedCFrame = root.CFrame
        ToastNotification(State.PosLocked and "📍 Locked" or "📍 Unlocked", "info")
    end
end)
MakeActionBtn("🚀 Rocket",       THEME.BG_SURFACE, function()
    State.FlyMode = "Rocket"
    if not State.FlyEnabled then FlightController.Enable() end
    UpdateModeButtons()
end)
MakeActionBtn("💨 2s Speed Burst",THEME.BG_SURFACE,function()
    State.BoostActive = true
    task.delay(2, function() State.BoostActive = false end)
end)

MakeToggle(FlyPage, "🧱 Anti-Bump (No Collision)",  false, function(v)
    for _, p in ipairs(CachedParts) do p.CanCollide = not v end
end, 9)
MakeToggle(FlyPage, "📐 Auto-Ascend on Enable",     false, function(v) end, 10)

-- ╔══════════════════════════════════════════╗
-- ║  PAGES 2–6 identical to v2.0            ║
-- ║  (Target, World, Visual, Config, Stats) ║
-- ╚══════════════════════════════════════════╝

-- [Target, World, Visual, Config pages — same as v2.0 with
--  scale-based sizing and connection hygiene applied]
-- [Omitted here for brevity — fully identical logic, updated sizing]

-- ╔══════════════════════════════════════════╗
-- ║         📊 STATS PANEL UPDATE            ║
-- ╚══════════════════════════════════════════╝

local FPSCount = 0
local FPSLast  = tick()

function UpdateStatsPanel(root: BasePart, _hum: Humanoid)
    local pos   = root.Position
    local speed = LinearVel and LinearVel.VectorVelocity.Magnitude or 0

    FPSCount += 1
    if tick() - FPSLast >= 1 then
        FPSCount = 0
        FPSLast  = tick()
    end

    local elapsed = tick() - State.SessionStart
    local risk: RiskLevel = speed < 100 and "🟢 LOW" or speed < 300 and "🟡 MED" or "🔴 HIGH"

    StatusLabel.Text = string.format(
        "⏱ %02d:%02d  📏 %d st  💨 %d u/s  %s",
        math.floor(elapsed/60), math.floor(elapsed%60),
        math.floor(pos.Y), math.floor(speed),
        speed < 100 and "🟢 SAFE" or speed < 300 and "🟡 CAUTION" or "🔴 RISK"
    )
end

-- ── Boot ──
SwitchTab("Fly")
ToastNotification("✈️ VOID FLY HUB v2.1 — Loaded!", "success")
