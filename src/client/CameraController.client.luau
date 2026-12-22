--!strict
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local evRunwayShow = Remotes:WaitForChild("RunwayShowEvent") :: RemoteEvent

local sigSetPreset = GameConfig.GetClientSignal("Camera_SetPreset")
local sigZoom = GameConfig.GetClientSignal("Camera_Zoom")
local sigSetModel = GameConfig.GetClientSignal("Studio_ModelChanged")
local sigCamMode = GameConfig.GetClientSignal("Camera_Mode")
local sigRunwayCam = GameConfig.GetClientSignal("Camera_RunwayStart")
local sigPhotoMode = GameConfig.GetClientSignal("Camera_PhotoMode")
local sigSettings = GameConfig.GetClientSignal("Settings_Updated")

local cachedRunwayZone = Workspace:FindFirstChild("RunwayZone")
local cachedBacklightRig = cachedRunwayZone and cachedRunwayZone:FindFirstChild("BacklightRig")
local cachedHeroKey = cachedBacklightRig and cachedBacklightRig:FindFirstChild("HeroRunwayKey")
local cachedPortraitDOF = Lighting:FindFirstChild("PortraitDOF")
local cachedStudioFolder = Workspace:FindFirstChild("BackstageStudio")
local cachedActiveModels = cachedStudioFolder and cachedStudioFolder:FindFirstChild("ActiveModels")

local camMode: "MENU" | "STUDIO" | "RUNWAY" | "PODIUM" | "PHOTO" = "MENU"
local prevPhotoCamMode: "MENU" | "STUDIO" | "RUNWAY" | "PODIUM" = "RUNWAY"
local photoFocusModel: Model? = nil
local photoYaw, photoCurYaw = 0, 0
local photoPitch, photoCurPitch = 4, 4
local photoDist, photoCurDist = 6.2, 6.2
local photoYOff, photoCurYOff = 0.25, 0.25
local photoFov, photoCurFov = 36, 36
local activeModel: Model? = nil
local runwayModel: Model? = nil
local runwayElapsed = 0
local activePoseId = "default_stride"
local isOnlineWalk = false
local WALK_DURATION = 5.2
local lastStudioEquipT = 0
local studioBounceStartT = -10
local activeThemeId = "GOTH"
local activeTwistId = "NONE"
local optParticles = true
local optReflections = true
local optPostFX = true
local activeFilterId = "raw_studio"
local cachedShowcaseRig: Model? = nil
local optCrowdMode = 2 -- 2=All 27, 1=Front row+Judges/Press, 0=Judges/Press only

-- Состояние зала и судей
local showPhase = "IDLE" -- IDLE | WALK | APEX | VERDICT
local activeGrade = "A"
local verdictStartT = 0
local trackModel: Model? = nil

local targetYaw, curYaw = 0, 0
local targetPitch, curPitch = 5, 5
local targetDist, curDist = 9.2, 9.2
local targetHeight, curHeight = 3.8, 3.8
local targetFov, curFov = 42, 42

local clockT = 0
local draggingInput: InputObject? = nil
local lastDragPos = Vector2.zero

-- Быстрый кеш Motor6D (0 GetDescendants в кадре = стабильные 60 FPS!)
type RigJoints = {
	Motors: { [string]: Motor6D },
	BaseC0: { [string]: CFrame },
	AnimJoints: { [string]: AnimationConstraint },
}
local jointCache: { [Model]: RigJoints } = {}

local function getRigJoints(rig: Model): RigJoints
	local cached = jointCache[rig]
	if cached then
		local wm = cached.Motors.Waist
		if wm and wm.Parent and wm:IsDescendantOf(rig) then return cached end
		jointCache[rig] = nil
	end
	local motors: { [string]: Motor6D } = {}
	local baseC0: { [string]: CFrame } = {}
	local animJoints: { [string]: AnimationConstraint } = {}
	for _, d in rig:GetDescendants() do
		if d:IsA("Motor6D") then
			motors[d.Name] = d; baseC0[d.Name] = d.C0
		elseif d:IsA("AnimationConstraint") then
			d.IsKinematic = true
			animJoints[d.Name] = d
		end
	end
	local entry = { Motors = motors, BaseC0 = baseC0, AnimJoints = animJoints }
	jointCache[rig] = entry
	rig.AncestryChanged:Connect(function(_, parent) if not parent then jointCache[rig] = nil end end)
	return entry
end

local function setJoint(j: RigJoints, name: string, rot: CFrame)
	local m = j.Motors[name]; local b = j.BaseC0[name]
	if m and b then m.Transform = CFrame.identity; m.C0 = b * rot end
	local ac = j.AnimJoints[name]
	if ac then ac.Transform = rot end
end

local function resetRigPose(rig: Model)
	if not rig or not rig.Parent then return end
	local j = getRigJoints(rig)
	setJoint(j, "LeftHip", CFrame.identity)
	setJoint(j, "RightHip", CFrame.identity)
	setJoint(j, "LeftKnee", CFrame.identity)
	setJoint(j, "RightKnee", CFrame.identity)
	setJoint(j, "Waist", CFrame.identity)
	setJoint(j, "Neck", CFrame.identity)
	setJoint(j, "LeftShoulder", CFrame.Angles(0, 0, math.rad(-8)))
	setJoint(j, "RightShoulder", CFrame.Angles(0, 0, math.rad(8)))
	setJoint(j, "LeftElbow", CFrame.Angles(math.rad(10), 0, 0))
	setJoint(j, "RightElbow", CFrame.Angles(math.rad(10), 0, 0))
end

type AudienceEntry = {
	Rig: Model, Role: string, JudgeIdx: number?, SlotIdx: number, Root: BasePart, BaseCF: CFrame, VenueCF: CFrame, ServerCF: CFrame?, FromCF: CFrame, SwapAlpha: number, SitY: number, Joints: RigJoints,
	Phone: BasePart?, FlashL: PointLight?, FlashBB: BillboardGui?, ScoreLbl: TextLabel?, ScoreStr: UIStroke?,
	Phase: number, PhoneHabit: boolean, Yaw: number, Pitch: number, StandA: number, PadA: number, NextFlash: number, OptHidden: boolean?, VisVer: number?,
}
local function parseSlotIndex(name: string): (string, number)
	local kind, idxStr = string.match(name, "^(%a+)_(%d+)$")
	return kind or "Guest", tonumber(idxStr) or 1
end
type SeatSpec = { CF: CFrame, Role: string, SeatTopY: number, SitY: number, TierY: number, YawDeg: number? }
type VenueSeatPlan = { Guests: { SeatSpec }, Press: { SeatSpec }, Judges: { SeatSpec }, FloorWidth: number, PoseSize: Vector3 }
local SEAT_HRP_OFFSET, CENTER_X, POSE_Z = 1.05, 70, -16.5
local function faceFlat(pos: Vector3, lookTarget: Vector3): CFrame
	return CFrame.lookAt(pos, Vector3.new(lookTarget.X, pos.Y, lookTarget.Z))
end
local function defaultJudges(): { SeatSpec }
	local out = {}
	for i, x in { 66.2, 70.0, 73.8 } do
		local pos = Vector3.new(x, 3.20, -33.6)
		out[i] = { CF = faceFlat(pos, Vector3.new(CENTER_X, 3.20, POSE_Z)), Role = "Judge", SeatTopY = 2.15, SitY = 3.20, TierY = 0.90 }
	end
	return out
end
local function makePress(xOff: number, z: number, riserY: number): { SeatSpec }
	local hy = 3.00 + riserY
	return {
		{ CF = faceFlat(Vector3.new(CENTER_X - xOff, hy, z), Vector3.new(CENTER_X, hy, POSE_Z)), Role = "Press", SeatTopY = riserY, SitY = hy, TierY = riserY },
		{ CF = faceFlat(Vector3.new(CENTER_X + xOff, hy, z), Vector3.new(CENTER_X, hy, POSE_Z)), Role = "Press", SeatTopY = riserY, SitY = hy, TierY = riserY },
	}
end
local function generateVenueSeats(venueId: string): VenueSeatPlan
	local guests: { SeatSpec } = {}
	if venueId == "PARIS" then
		local innerDeg = { -40, -17, 6, 29, 52 }
		for _, side in { -1, 1 } do
			for _, deg in innerDeg do
				local r = math.rad(deg)
				local x, z = CENTER_X + side * 16.5 * math.cos(r), -1.5 - 23.5 * math.sin(r)
				local sitY = 1.25 + SEAT_HRP_OFFSET
				table.insert(guests, { CF = faceFlat(Vector3.new(x, sitY, z), Vector3.new(CENTER_X, sitY, math.clamp(z, POSE_Z, 2.0))), Role = "VIP", SeatTopY = 1.25, SitY = sitY, TierY = 0.0 })
			end
		end
		local outerDeg = { -46, -26, -6, 14, 34, 54 }
		for _, side in { -1, 1 } do
			for _, deg in outerDeg do
				local r = math.rad(deg)
				local x, z = CENTER_X + side * 21.0 * math.cos(r), -1.5 - 29.5 * math.sin(r)
				local seatTopY = 0.90 + 1.25; local sitY = seatTopY + SEAT_HRP_OFFSET
				table.insert(guests, { CF = faceFlat(Vector3.new(x, sitY, z), Vector3.new(CENTER_X, sitY, math.clamp(z, POSE_Z, 4.0))), Role = "Guest", SeatTopY = seatTopY, SitY = sitY, TierY = 0.90 })
			end
		end
		return { Guests = guests, Press = makePress(9.5, -29.2, 0.0), Judges = defaultJudges(), FloorWidth = 9.6, PoseSize = Vector3.new(16.4, 0.20, 11.0) }
	elseif venueId == "MILAN" then
		local specs = {
			{ -1, 0.4, "VIP", 58.8, -0.8, -11.5, 7.6, 4 }, { -1, 1.8, "Guest", 52.8, -0.9, -8.2, 7.6, 4 }, { -1, 3.2, "Guest", 46.2, -1.0, -5.0, 8.5, 3 },
			{  1, 0.4, "VIP", 81.2,  0.8,  -8.9, 7.6, 4 }, {  1, 1.8, "Guest", 87.2,  0.9, -11.8, 7.6, 4 }, {  1, 3.2, "Guest", 93.8,  1.0, -7.8, 8.5, 3 },
		}
		for _, s in specs do
			local side, tierY, role, x0, dx, z0, dz, count = s[1], s[2], s[3], s[4], s[5], s[6], s[7], s[8]
			local seatTopY = tierY + 1.15; local sitY = seatTopY + SEAT_HRP_OFFSET
			for k = 0, count - 1 do
				local x, z = x0 + dx * k, z0 + dz * k
				table.insert(guests, { CF = faceFlat(Vector3.new(x, sitY, z), Vector3.new(CENTER_X, sitY, math.max(POSE_Z, z - 4.0))), Role = role, SeatTopY = seatTopY, SitY = sitY, TierY = tierY, YawDeg = -side * 14 })
			end
		end
		return { Guests = guests, Press = makePress(12.0, -26.0, 0.4), Judges = defaultJudges(), FloorWidth = 7.6, PoseSize = Vector3.new(11.6, 0.20, 9.6) }
	elseif venueId == "CATHEDRAL" then
		local rad20 = math.rad(20); local cos20, sin20 = math.cos(rad20), math.sin(rad20)
		local pewDefs = {
			{ 14.8, -16.8, 0.00, "VIP", { -1.8, 1.8 } }, { 13.2, 6.2, 0.00, "VIP", { -3.4, 0.0, 3.4 } },
			{ 18.4, 7.6, 0.55, "Guest", { -3.4, 0.0, 3.4 } }, { 23.6, 9.0, 1.10, "Guest", { -3.4, 0.0, 3.4 } },
		}
		for _, side in { -1, 1 } do
			local fwd = Vector3.new(-side * cos20, 0, -sin20)
			local along = Vector3.new(-side * sin20, 0, cos20)
			for _, pd in pewDefs do
				local cx, cz, tierY, role = CENTER_X + side * pd[1], pd[2], pd[3], pd[4]
				local seatTopY = tierY + 1.30; local sitY = seatTopY + SEAT_HRP_OFFSET
				for _, sOff in pd[5] do
					local pos = Vector3.new(cx + along.X * sOff, sitY, cz + along.Z * sOff)
					table.insert(guests, { CF = CFrame.lookAt(pos, pos + fwd), Role = role, SeatTopY = seatTopY, SitY = sitY, TierY = tierY, YawDeg = side * 20 })
				end
			end
		end
		return { Guests = guests, Press = makePress(11.0, -27.2, 0.0), Judges = defaultJudges(), FloorWidth = 9.6, PoseSize = Vector3.new(16.4, 0.20, 10.0) }
	end
	for _, side in { -1, 1 } do
		for _, z in { -11.0, -5.5, 0.0, 5.5, 11.0, 16.5 } do
			local sitY = 1.25 + SEAT_HRP_OFFSET
			table.insert(guests, { CF = faceFlat(Vector3.new(CENTER_X + side * 12.2, sitY, z), Vector3.new(CENTER_X, sitY, z)), Role = "VIP", SeatTopY = 1.25, SitY = sitY, TierY = 0.0 })
		end
	end
	for _, side in { -1, 1 } do
		for _, z in { -8.25, -2.75, 2.75, 8.25, 13.75 } do
			local sitY = 0.85 + 1.25 + SEAT_HRP_OFFSET
			table.insert(guests, { CF = faceFlat(Vector3.new(CENTER_X + side * 16.0, sitY, z), Vector3.new(CENTER_X, sitY, z)), Role = "Guest", SeatTopY = 2.10, SitY = sitY, TierY = 0.85 })
		end
	end
	return { Guests = guests, Press = makePress(13.5, -26.5, 0.0), Judges = defaultJudges(), FloorWidth = 10.2, PoseSize = Vector3.new(16.4, 0.20, 11.0) }
end
local crowdList: { AudienceEntry } = {}
local lastAudFolder: Instance? = nil

local function buildCrowdCache()
	local rz = Workspace:FindFirstChild("RunwayZone")
	local aud = rz and rz:FindFirstChild("Audience")
	if not aud or aud == lastAudFolder then return end
	lastAudFolder = aud
	table.clear(crowdList)
	local rng = Random.new(77)
	for _, npc in aud:GetChildren() do
		if npc:IsA("Model") then
			local hrp = npc:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				local role = tostring(npc:GetAttribute("Role") or "Guest")
				local _, slotIdx = parseSlotIndex(npc.Name)
				local serverAttr = npc:GetAttribute("BaseCF")
				table.insert(crowdList, {
					Rig = npc, Role = role, JudgeIdx = tonumber(npc:GetAttribute("JudgeIndex")), SlotIdx = slotIdx,
					Root = hrp, BaseCF = hrp.CFrame, VenueCF = hrp.CFrame, ServerCF = if typeof(serverAttr) == "CFrame" then serverAttr :: CFrame else hrp.CFrame,
					FromCF = hrp.CFrame, SwapAlpha = 1, SitY = hrp.Position.Y, Joints = getRigJoints(npc),
					Phone = npc:FindFirstChild("PhoneProp", true) :: BasePart?,
					FlashL = npc:FindFirstChild("CameraFlashLight", true) :: PointLight?,
					FlashBB = npc:FindFirstChild("CameraFlashFlare", true) :: BillboardGui?,
					ScoreLbl = npc:FindFirstChild("ScoreLabel", true) :: TextLabel?,
					ScoreStr = npc:FindFirstChild("ScoreStroke", true) :: UIStroke?,
					Phase = tonumber(npc:GetAttribute("AnimPhase")) or rng:NextNumber(0, 6.28),
					PhoneHabit = (role == "Guest" or role == "VIP") and rng:NextNumber() < 0.55,
					Yaw = 0, Pitch = 0, StandA = 0, PadA = 0, NextFlash = 0,
					VisVer = tonumber(npc:GetAttribute("RigVisualVersion")) or 0,
				})
			end
		end
	end
end

local function springPop(t: number): number
	if t <= 0 then return 0 end
	if t >= 1 then return 1 end
	return 1 - math.exp(-7 * t) * math.cos(10 * t)
end

local activeBPM = 132
GameConfig.GetClientSignal("Audio_BPM").Event:Connect(function(b: number)
	if type(b) == "number" and b >= 80 and b <= 200 then activeBPM = b end
end)
local function setRunwayNeonColor(col: Color3)
	local rz = Workspace:FindFirstChild("RunwayZone")
	local dec = rz and rz:FindFirstChild("RunwayDecor")
	if not dec then return end
	for _, p in dec:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "EdgeNeon" or p.Name == "ThemeAccentNeon") then p.Color = col end
	end
end

local function emitSparkleBurst(rig: Model?, c0: Color3, c1: Color3, count: number)
	if not optParticles then return end
	if not rig or not rig.Parent then return end
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then return end
	local pe = hrp:FindFirstChild("_FXBurst")
	if not pe or not pe:IsA("ParticleEmitter") then
		pe = Instance.new("ParticleEmitter", hrp)
		pe.Name = "_FXBurst"
		pe.Rate = 0
		pe.Lifetime = NumberRange.new(0.45, 0.95)
		pe.Speed = NumberRange.new(2.5, 5.5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.LightEmission = 0.85
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.30), NumberSequenceKeypoint.new(1, 0) })
	end
	(pe :: ParticleEmitter).Color = ColorSequence.new(c0, c1)
	;(pe :: ParticleEmitter):Emit(count)
end

local function updateStageLED(mainTxt: string, subTxt: string, accentCol: Color3?)
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	local dec = rz and rz:FindFirstChild("RunwayDecor")
	if not dec then return end
	for _, nm in { "StageLEDScreen", "SideLED_L", "SideLED_R" } do
		local led = dec:FindFirstChild(nm)
		local sg = led and led:FindFirstChild("ScreenGui")
		local bg = sg and sg:FindFirstChildOfClass("Frame")
		if bg then
			local m = bg:FindFirstChild("MainTitle")
			local s = bg:FindFirstChild("SubTitle")
			local al = bg:FindFirstChild("AccentLineTop")
			if m and m:IsA("TextLabel") then m.Text = mainTxt end
			if s and s:IsA("TextLabel") then s.Text = subTxt end
			if al and al:IsA("Frame") and accentCol then al.BackgroundColor3 = accentCol end
		end
	end
end

local tokyoOnlyRefs: { Instance } = {}
local railsRefs: { Instance } = {}
local activeVenueId = "TOKYO"
local venueOverride: string = "AUTO"
local localVenuePool: { [string]: Folder } = {}
local venueStorage: Folder? = nil
local glassCurtainRef: Instance? = nil

local function applyLightingProfile(isStudio: boolean, venueId: string)
	local p = if isStudio then (GameConfig.StudioLighting and GameConfig.StudioLighting[venueId]) else (GameConfig.Venues[venueId] or GameConfig.Venues.TOKYO)
	if not p then return end
	local ti = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	local lGoal: { [string]: any } = { ClockTime = p.ClockTime, Brightness = p.Brightness, Ambient = p.Ambient, OutdoorAmbient = p.OutdoorAmbient }
	if p.EnvDiffuse ~= nil then lGoal.EnvironmentDiffuseScale = p.EnvDiffuse end
	if p.EnvSpecular ~= nil then lGoal.EnvironmentSpecularScale = p.EnvSpecular end
	if p.Exposure ~= nil then lGoal.ExposureCompensation = p.Exposure end
	if p.ShiftTop ~= nil then lGoal.ColorShift_Top = p.ShiftTop end
	if p.ShiftBot ~= nil then lGoal.ColorShift_Bottom = p.ShiftBot end
	TweenService:Create(Lighting, ti, lGoal):Play()
	local atmo = Lighting:FindFirstChild("StudioAtmosphere")
	if atmo and atmo:IsA("Atmosphere") then
		local targetDens = if optPostFX then p.AtmoDensity else math.min(p.AtmoDensity, 0.06)
		local aGoal: { [string]: any } = { Density = targetDens, Color = p.AtmoColor, Glare = p.AtmoGlare }
		if p.AtmoOffset ~= nil then aGoal.Offset = p.AtmoOffset end
		if p.AtmoDecay ~= nil then aGoal.Decay = p.AtmoDecay end
		if p.AtmoHaze ~= nil then aGoal.Haze = p.AtmoHaze end
		TweenService:Create(atmo, ti, aGoal):Play()
	end
	local bl = Lighting:FindFirstChild("EditorialBloom")
	if bl and bl:IsA("BloomEffect") and p.BloomInt ~= nil then
		TweenService:Create(bl, ti, { Intensity = p.BloomInt, Size = p.BloomSize or 20, Threshold = p.BloomThr or 2.4 }):Play()
	end
	local cc = Lighting:FindFirstChild("EditorialCC")
	if cc and cc:IsA("ColorCorrectionEffect") and p.CCCon ~= nil then
		if activeTwistId == "MONOCHROME" then
			TweenService:Create(cc, ti, { Brightness = 0.03, Contrast = 0.14, Saturation = -0.92, TintColor = Color3.fromRGB(246, 246, 252) }):Play()
		elseif activeFilterId ~= "raw_studio" then
			local matched = nil
			for _, fl in GameConfig.Progression.Shop.Filters do
				if fl.Id == activeFilterId then matched = fl; break end
			end
			if matched then
				TweenService:Create(cc, ti, { Brightness = matched.Bri, Contrast = matched.Con, Saturation = matched.Sat, TintColor = matched.Tint }):Play()
			else
				TweenService:Create(cc, ti, { Brightness = p.CCBri or 0, Contrast = p.CCCon, Saturation = p.CCSat or 0, TintColor = p.CCTint or Color3.new(1, 1, 1) }):Play()
			end
		else
			TweenService:Create(cc, ti, { Brightness = p.CCBri or 0, Contrast = p.CCCon, Saturation = p.CCSat or 0, TintColor = p.CCTint or Color3.new(1, 1, 1) }):Play()
		end
	end
	local sr = Lighting:FindFirstChild("SunRays")
	if sr and sr:IsA("SunRaysEffect") then
		sr.Enabled = p.SunRays == true
		if p.SunRaysInt ~= nil then sr.Intensity = p.SunRaysInt end
		if p.SunRaysSpread ~= nil then sr.Spread = p.SunRaysSpread end
	end
end

local function repositionAudienceForVenue(venueId: string, instant: boolean?)
	buildCrowdCache()
	local plan = generateVenueSeats(venueId)
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	local rf = rz and rz:FindFirstChild("RunwayFloor")
	if rf and rf:IsA("BasePart") then rf.Size = Vector3.new(plan.FloorWidth, rf.Size.Y, rf.Size.Z) end
	local dec = rz and rz:FindFirstChild("RunwayDecor")
	local pp = dec and dec:FindFirstChild("PosePlatform")
	if pp and pp:IsA("BasePart") then pp.Size = plan.PoseSize end
	for _, n in crowdList do
		local kind, idx = parseSlotIndex(n.Rig.Name)
		local spec: SeatSpec? = nil
		if kind == "Guest" then spec = plan.Guests[((idx - 1) % #plan.Guests) + 1]
		elseif kind == "Press" then spec = plan.Press[((idx - 1) % #plan.Press) + 1]
		elseif kind == "Judge" then spec = plan.Judges[((idx - 1) % #plan.Judges) + 1] end
		if not spec then continue end
		local specCF = if venueId == "TOKYO" and kind == "Guest" and n.ServerCF then n.ServerCF else spec.CF
		n.Role = spec.Role; n.SitY = spec.SitY; n.FromCF = n.Root.CFrame
		n.VenueCF = specCF; n.BaseCF = specCF; n.StandA = 0; n.Yaw = 0; n.Pitch = 0
		n.SwapAlpha = if instant then 1 else 0
		if instant and n.Root and n.Root.Parent then n.Root.Anchored = true; n.Root.CFrame = specCF end
	end
end

local function initVenuePool()
	if venueStorage then return end
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	local dec = rz and rz:FindFirstChild("RunwayDecor")
	if not dec then return end
	local st = ReplicatedStorage:FindFirstChild("_LocalVenues")
	if not st then
		st = Instance.new("Folder"); st.Name = "_LocalVenues"; st.Parent = ReplicatedStorage
	end
	venueStorage = st :: Folder
	local kt = dec:FindFirstChild("Kit_TOKYO")
	if kt and kt:IsA("Folder") then localVenuePool.TOKYO = kt end
	local gc = dec:FindFirstChild("GlassCurtain")
	if gc then glassCurtainRef = gc end
	for _, nm in { "GallerySeating", "GalleryPortal_L", "GalleryPortal_R", "GalleryPortal_Top", "GalleryPortal_GoldL", "GalleryPortal_GoldR", "GalleryPortal_GoldT", "Bleacher_L_Back", "Bleacher_R_Back", "Bleacher_L_Trim", "Bleacher_R_Trim" } do
		local it = dec:FindFirstChild(nm); if it then table.insert(tokyoOnlyRefs, it) end
	end
	for _, nm in { "CatGlass_-1", "CatGlass_1", "CatGlassCap_-1", "CatGlassCap_1", "CatGoldTrim_-1", "CatGoldTrim_1" } do
		local it = dec:FindFirstChild(nm); if it then table.insert(railsRefs, it) end
	end
	local vk = ReplicatedStorage:FindFirstChild("VenueKits")
	if vk then
		for _, vId in { "PARIS", "MILAN", "CATHEDRAL" } do
			local src = vk:FindFirstChild("Kit_" .. vId)
			if src and src:IsA("Folder") and not localVenuePool[vId] then
				local cl = src:Clone()
				cl.Parent = venueStorage
				localVenuePool[vId] = cl
			end
		end
	end
end

local function applyVenue(venueId: string)
	initVenuePool()
	local v = GameConfig.Venues[venueId] or GameConfig.Venues.TOKYO
	if not v then return end
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	local dec = rz and rz:FindFirstChild("RunwayDecor")
	if dec and venueStorage then
		for id, f in localVenuePool do
			f.Parent = if id == v.Id then dec else venueStorage
		end
		if glassCurtainRef then
			glassCurtainRef.Parent = if (v.Id == "TOKYO" or v.Id == "MILAN") then dec else venueStorage
		end
		for _, it in tokyoOnlyRefs do
			it.Parent = if v.Id == "TOKYO" then dec else venueStorage
		end
		for _, it in railsRefs do
			it.Parent = if v.Id == "TOKYO" then dec else venueStorage
		end
	end
	activeVenueId = v.Id
	repositionAudienceForVenue(v.Id, camMode == "MENU")
	if rz then
		local rf = rz:FindFirstChild("RunwayFloor")
		if rf and rf:IsA("BasePart") then rf.Color = v.CatwalkColor; rf.Material = v.CatwalkMat; rf.Reflectance = if optReflections then v.CatwalkRef else 0 end
	end
	if dec then
		local pp = dec:FindFirstChild("PosePlatform")
		if pp and pp:IsA("BasePart") then pp.Color = v.CatwalkColor; pp.Material = v.CatwalkMat; pp.Reflectance = if optReflections then v.CatwalkRef else 0 end
		local hf = dec:FindFirstChild("HallFloor")
		if hf and hf:IsA("BasePart") then hf.Color = v.FloorColor end
		local hc = dec:FindFirstChild("HallCeiling")
		if hc and hc:IsA("BasePart") and v.CeilingColor then hc.Color = v.CeilingColor end
		if v.PortalColor then
			for _, pn in { "GalleryPortal_L", "GalleryPortal_R", "GalleryPortal_Top" } do
				local pt = dec:FindFirstChild(pn)
				if pt and pt:IsA("BasePart") then pt.Color = v.PortalColor end
			end
		end
		local vb = dec:FindFirstChild("VolumetricBeams")
		if vb then
			for _, bm in vb:GetDescendants() do
				if bm:IsA("Beam") then bm.Color = ColorSequence.new(v.BeamColor) end
			end
		end
		if v.NeonDefault and camMode == "MENU" then
			setRunwayNeonColor(v.NeonDefault)
		end
		for _, sn in { "SideLED_L", "SideLED_R" } do
			local s = dec:FindFirstChild(sn)
			local sg = s and s:FindFirstChild("ScreenGui")
			local bg = sg and sg:FindFirstChildOfClass("Frame")
			if bg then
				local m = bg:FindFirstChild("MainTitle"); if m and m:IsA("TextLabel") then m.Text = v.SideMain end
				local sub = bg:FindFirstChild("SubTitle"); if sub and sub:IsA("TextLabel") then sub.Text = v.SideSub end
			end
		end
	end
	applyLightingProfile(camMode == "STUDIO", v.Id)
	GameConfig.GetClientSignal("Studio_ThemeSync"):Fire(v.Id, activeThemeId)
end

local function applyRunwayTheme(themeId: string?)
	if type(themeId) == "string" and #themeId > 0 then activeThemeId = themeId end
	local tv = GameConfig.GetThemeVisual(activeThemeId)
	local th = GameConfig.GetThemeById(activeThemeId)
	local targetVenue = if venueOverride ~= "AUTO" and GameConfig.Venues[venueOverride] then GameConfig.Venues[venueOverride]
		elseif camMode == "MENU" then GameConfig.Venues.TOKYO
		else GameConfig.GetVenueForTheme(activeThemeId, activeTwistId)
	if targetVenue and targetVenue.Id ~= activeVenueId then applyVenue(targetVenue.Id) end
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	if not rz then return end
	cachedRunwayZone = rz
	setRunwayNeonColor(tv.Neon)
	local dec = rz:FindFirstChild("RunwayDecor")
	local rp = dec and dec:FindFirstChild("RunwayPolish")
	if rp then
		local finRim = rp:FindFirstChild("FinaleRimLight")
		local finL = finRim and finRim:FindFirstChildOfClass("SpotLight")
		if finL then finL.Color = tv.Rim end
		local archW = rp:FindFirstChild("ArchSilhouetteWash")
		local archL = archW and archW:FindFirstChildOfClass("SpotLight")
		if archL then archL.Color = tv.Accent end
	end
	local pw = dec and dec:FindFirstChild("PortalBackWash")
	local pwl = pw and pw:FindFirstChildOfClass("PointLight")
	if pwl then pwl.Color = tv.Neon end
	local fxF = rz:FindFirstChild("ThemeFX")
	if fxF then
		local fog = fxF:FindFirstChild("ThemeFog", true)
		local snow = fxF:FindFirstChild("ThemeSnow", true)
		local spk = fxF:FindFirstChild("ThemeSparkles", true)
		if fog and fog:IsA("ParticleEmitter") then fog.Enabled = optParticles and (tv.FX == "Fog"); fog.Color = ColorSequence.new(tv.Neon, Color3.fromHex("#181020")) end
		if snow and snow:IsA("ParticleEmitter") then snow.Enabled = optParticles and (tv.FX == "Snow") end
		if spk and spk:IsA("ParticleEmitter") then spk.Enabled = optParticles and (tv.FX == "Sparkles"); spk.Color = ColorSequence.new(tv.Neon, tv.Accent) end
	end
	local twObj = GameConfig.GetTwistById(activeTwistId)
	local sub = if twObj and twObj.Id ~= "NONE" then ("★ " .. twObj.RU .. "  ·  " .. twObj.EN) else "UNDERGROUND ATELIER  ·  FRONT ROW LIVE"
	updateStageLED(th.TitleEN .. "  //  " .. th.TitleRU, sub, tv.Neon)
	GameConfig.GetClientSignal("Studio_ThemeSync"):Fire(activeVenueId, activeThemeId)
end

local function setPodiumRaised(raised: boolean, podiumSummary: { any }?)
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	local podF = rz and rz:FindFirstChild("Top3Podium")
	if not podF then return end
	for i = 1, 3 do
		local stp = podF:FindFirstChild("Step_" .. i)
		if stp and stp:IsA("BasePart") then
			local ty = if raised then (tonumber(stp:GetAttribute("TargetY")) or stp.Position.Y) else (tonumber(stp:GetAttribute("HiddenY")) or -2.5)
			TweenService:Create(stp, TweenInfo.new(0.85, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = Vector3.new(stp.Position.X, ty, stp.Position.Z) }):Play()
			local oldBB = stp:FindFirstChild("RankBadge")
			if oldBB then oldBB:Destroy() end
			if raised and type(podiumSummary) == "table" and podiumSummary[i] then
				local en = podiumSummary[i]
				local bb = Instance.new("BillboardGui", stp)
				bb.Name = "RankBadge"; bb.Size = UDim2.fromOffset(180, 44); bb.StudsOffset = Vector3.new(0, 6.2, 0); bb.AlwaysOnTop = false
				local bf = Instance.new("Frame", bb); bf.Size = UDim2.fromScale(1, 1); bf.BackgroundColor3 = Color3.fromHex("#110D14"); bf.BackgroundTransparency = 0.12; bf.BorderSizePixel = 0
				Instance.new("UICorner", bf).CornerRadius = UDim.new(0, 8)
				local st = Instance.new("UIStroke", bf); st.Thickness = 1.4; st.Color = if i == 1 then Color3.fromHex("#F0CE7D") elseif i == 2 then Color3.fromHex("#C8BBD1") else Color3.fromHex("#D13469"); st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				local lb = Instance.new("TextLabel", bf); lb.Size = UDim2.new(1, -12, 1, -6); lb.Position = UDim2.fromOffset(6, 3); lb.BackgroundTransparency = 1; lb.Font = Enum.Font.Montserrat; lb.TextScaled = true; lb.TextColor3 = st.Color
				lb.Text = string.format("#%d %s\n★ %.1f", i, tostring(en.Name or "MODEL"), tonumber(en.Stars) or 0)
			end
		end
	end
end

evRunwayShow.OnClientEvent:Connect(function(phase: string, payload: any)
	buildCrowdCache()
	if phase == "WALK_START" then
		showPhase = "WALK"; trackModel = payload.model
		setRunwayNeonColor(Color3.fromHex("#C8BBD1"))
	elseif phase == "POSE_APEX" then
		showPhase = "APEX"; trackModel = payload.model
		setRunwayNeonColor(Color3.fromHex("#D13469"))
	elseif phase == "JUDGES_REVEAL" then
		showPhase = "VERDICT"; activeGrade = tostring(payload.grade or "A"); verdictStartT = clockT
		local scores = payload.scores or { 9, 8, 9 }
		local isGold = (activeGrade == "S+" or activeGrade == "S")
		for _, n in crowdList do
			if n.Role == "Judge" and n.JudgeIdx and n.ScoreLbl then
				n.ScoreLbl.Text = tostring(scores[n.JudgeIdx] or 8)
				if n.ScoreStr then n.ScoreStr.Color = if isGold then Color3.fromHex("#F0CE7D") else Color3.fromHex("#D13469") end
			end
		end
		if isGold then
			setRunwayNeonColor(Color3.fromHex("#F0CE7D"))
			task.delay(0.9, function()
				local rz = Workspace:FindFirstChild("RunwayZone")
				local pp = rz and rz:FindFirstChild("FinalePetals")
				local pe = pp and pp:FindFirstChild("PetalBurst")
				if pe and pe:IsA("ParticleEmitter") then pe:Emit(if activeGrade == "S+" then 140 else 80) end
			end)
		end
	elseif phase == "RESET" then
		showPhase = "IDLE"; trackModel = nil
		setRunwayNeonColor(Color3.fromHex("#C8BBD1"))
	end
end)

-- Девушка Главного меню: 6 разных поз (сидит на краю + стоит в полный рост!) и взгляд за курсором
local function animateShowcaseGirl(t: number)
	if not cachedShowcaseRig or not cachedShowcaseRig.Parent then
		local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
		local sc = rz and rz:FindFirstChild("MenuShowcase")
		local found = sc and sc:FindFirstChild("MenuShowcaseRig")
		cachedShowcaseRig = if found and found:IsA("Model") then found else nil
	end
	local rig = cachedShowcaseRig
	if not rig then return end
	local j = getRigJoints(rig)
	local pose = tonumber(rig:GetAttribute("PoseIndex")) or 1
	local isStand = (pose >= 4)
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hrp and hrp:IsA("BasePart") then
		hrp.Anchored = true
		local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
		local dec = rz and rz:FindFirstChild("RunwayDecor")
		local pp = dec and dec:FindFirstChild("PosePlatform")
		local ppFrontZ = if pp and pp:IsA("BasePart") then (pp.Position.Z - pp.Size.Z * 0.5) else -23.0
		if isStand then
			local standY = 1.20 + (if hum then hum.HipHeight else 2.0) + hrp.Size.Y * 0.5 + 0.04
			hrp.CFrame = CFrame.new(70.5, standY, ppFrontZ + 3.6)
		else
			hrp.CFrame = CFrame.new(70.5, 2.38, ppFrontZ - 0.12)
		end
	end

	local swL, swR = math.sin(t * 2.2) * 0.24, math.sin(t * 2.2 + math.pi) * 0.20
	local br = math.sin(t * 1.5) * 0.032
	local mPos = UserInputService:GetMouseLocation()
	local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local mx = math.clamp((mPos.X / math.max(vp.X, 1) - 0.5) * 2, -1, 1)
	local my = math.clamp((mPos.Y / math.max(vp.Y, 1) - 0.5) * 2, -1, 1)
	setJoint(j, "Neck", CFrame.Angles(math.rad(2 - my * 7), math.rad(-6 - mx * 14), math.rad(if pose % 2 == 0 then -5 else 5)))

	if not isStand then
		setJoint(j, "LeftHip", CFrame.Angles(math.rad(88), 0, math.rad(-6)))
		setJoint(j, "RightHip", CFrame.Angles(math.rad(88), 0, math.rad(6)))
		setJoint(j, "LeftKnee", CFrame.Angles(math.rad(-62) + swL, 0, 0))
		setJoint(j, "RightKnee", CFrame.Angles(math.rad(-66) + swR, 0, 0))
		if pose == 1 then
			setJoint(j, "Waist", CFrame.Angles(math.rad(-8) + br, math.rad(10), 0))
			setJoint(j, "LeftShoulder", CFrame.Angles(math.rad(-26), 0, math.rad(-20)))
			setJoint(j, "RightShoulder", CFrame.Angles(math.rad(22), 0, math.rad(24)))
			setJoint(j, "LeftElbow", CFrame.Angles(math.rad(14), 0, 0)); setJoint(j, "RightElbow", CFrame.Angles(math.rad(58), 0, 0))
		elseif pose == 2 then
			setJoint(j, "Waist", CFrame.Angles(math.rad(-14) + br, math.rad(-8), 0))
			setJoint(j, "LeftShoulder", CFrame.Angles(math.rad(-32), 0, math.rad(-14)))
			setJoint(j, "RightShoulder", CFrame.Angles(math.rad(-32), 0, math.rad(14)))
			setJoint(j, "LeftElbow", CFrame.Angles(math.rad(10), 0, 0)); setJoint(j, "RightElbow", CFrame.Angles(math.rad(10), 0, 0))
		else
			setJoint(j, "Waist", CFrame.Angles(math.rad(8) + br, math.rad(-12), 0))
			setJoint(j, "LeftShoulder", CFrame.Angles(math.rad(46), 0, math.rad(-18)))
			setJoint(j, "RightShoulder", CFrame.Angles(math.rad(-20), 0, math.rad(20)))
			setJoint(j, "LeftElbow", CFrame.Angles(math.rad(72), 0, 0)); setJoint(j, "RightElbow", CFrame.Angles(math.rad(20), 0, 0))
		end
	else
		setJoint(j, "LeftHip", CFrame.Angles(math.rad(6), 0, math.rad(-7)))
		setJoint(j, "RightHip", CFrame.Angles(math.rad(-8), 0, math.rad(8)))
		setJoint(j, "LeftKnee", CFrame.Angles(math.rad(-8), 0, 0))
		setJoint(j, "RightKnee", CFrame.identity)
		if pose == 4 then
			setJoint(j, "Waist", CFrame.Angles(br, math.rad(16), math.rad(4)))
			setJoint(j, "LeftShoulder", CFrame.Angles(math.rad(-6), 0, math.rad(-34)))
			setJoint(j, "RightShoulder", CFrame.Angles(math.rad(18), 0, math.rad(22)))
			setJoint(j, "LeftElbow", CFrame.Angles(math.rad(70), 0, 0)); setJoint(j, "RightElbow", CFrame.Angles(math.rad(20), 0, 0))
		elseif pose == 5 then
			setJoint(j, "Waist", CFrame.Angles(br, math.rad(-24), math.rad(-4)))
			setJoint(j, "LeftShoulder", CFrame.Angles(math.rad(16), 0, math.rad(-16)))
			setJoint(j, "RightShoulder", CFrame.Angles(math.rad(-10), 0, math.rad(34)))
			setJoint(j, "LeftElbow", CFrame.Angles(math.rad(24), 0, 0)); setJoint(j, "RightElbow", CFrame.Angles(math.rad(68), 0, 0))
		else
			setJoint(j, "Waist", CFrame.Angles(br, math.rad(10), 0))
			setJoint(j, "LeftShoulder", CFrame.Angles(math.rad(18), 0, math.rad(-24)))
			setJoint(j, "RightShoulder", CFrame.Angles(math.rad(110) + math.sin(t * 2.5) * 0.14, 0, math.rad(20)))
			setJoint(j, "LeftElbow", CFrame.Angles(math.rad(40), 0, 0)); setJoint(j, "RightElbow", CFrame.Angles(math.rad(60), 0, 0))
		end
	end
end

-- Живая 60 FPS публика, Судьи с табличками и Пресса!
local function animateAudience(t: number, dt: number)
	buildCrowdCache()
	local smooth = 1 - math.exp(-8 * dt)
	local targetPos: Vector3? = nil
	if trackModel and trackModel.Parent then
		local tr = trackModel:FindFirstChild("HumanoidRootPart")
		if tr and tr:IsA("BasePart") then targetPos = tr.Position + Vector3.new(0, 1.3, 0) end
	end
	local vAge = t - verdictStartT
	local isOvation = (showPhase == "VERDICT") and (activeGrade == "S+" or activeGrade == "S")
	local isHarsh = (showPhase == "VERDICT") and (activeGrade == "C")

	for _, n in crowdList do
		if n.OptHidden then continue end
		local curVis = tonumber(n.Rig:GetAttribute("RigVisualVersion")) or 0
		local visChanged = (curVis ~= n.VisVer)
		local wm = n.Joints.Motors.Waist
		if not n.Root or not n.Root.Parent or not wm or not wm.Parent or visChanged then
			local newRoot = n.Rig:FindFirstChild("HumanoidRootPart")
			if newRoot and newRoot:IsA("BasePart") then n.Root = newRoot end
			jointCache[n.Rig] = nil
			n.Joints = getRigJoints(n.Rig)
			n.Phone = n.Rig:FindFirstChild("PhoneProp", true) :: BasePart?
			n.ScoreLbl = n.Rig:FindFirstChild("ScoreLabel", true) :: TextLabel?
			n.ScoreStr = n.Rig:FindFirstChild("ScoreStroke", true) :: UIStroke?
			n.VisVer = curVis
		end
		local attrCF = n.Rig:GetAttribute("BaseCF")
		if typeof(attrCF) == "CFrame" then
			if not n.ServerCF or ((attrCF :: CFrame).Position - n.ServerCF.Position).Magnitude > 0.2 then
				n.ServerCF = attrCF :: CFrame
				n.Joints = getRigJoints(n.Rig)
				if n.Root and n.Root.Parent and n.VenueCF then n.Root.Anchored = true; n.Root.CFrame = n.VenueCF end
			end
		end
		if visChanged and n.Root and n.Root.Parent and n.VenueCF then
			n.Root.Anchored = true; n.Root.CFrame = n.VenueCF
		end
		local anchorCF = n.VenueCF or n.BaseCF
		if n.SwapAlpha < 1 then
			n.SwapAlpha = math.min(1, n.SwapAlpha + dt / 0.28)
			local e = 1 - (1 - n.SwapAlpha) ^ 3
			anchorCF = n.FromCF:Lerp(n.VenueCF, e)
		end
		n.BaseCF = anchorCF
		local gYaw, gPitch = 0, 0
		if targetPos then
			local loc = n.BaseCF:PointToObjectSpace(targetPos)
			gYaw = math.clamp(math.atan2(-loc.X, -loc.Z), -0.8, 0.8)
			gPitch = math.clamp(math.atan2(loc.Y, math.max(1, math.sqrt(loc.X * loc.X + loc.Z * loc.Z))), -0.25, 0.35)
		end
		local checkPhone = isHarsh and n.PhoneHabit
		if checkPhone then gYaw = 0.15; gPitch = -0.42 end
		n.Yaw += (gYaw - n.Yaw) * smooth; n.Pitch += (gPitch - n.Pitch) * smooth

		local wantStand = if isOvation and (n.Role == "VIP" or n.Role == "Judge") then 1 else 0
		n.StandA += (wantStand - n.StandA) * (1 - math.exp(-5 * dt))
		local sit = 1 - n.StandA

		if n.Role ~= "Press" then
			n.Root.CFrame = n.BaseCF * CFrame.new(0, n.StandA * 1.25, 0)
			setJoint(n.Joints, "LeftHip", CFrame.Angles(math.rad(82 * sit), 0, math.rad(-4 * sit)))
			setJoint(n.Joints, "RightHip", CFrame.Angles(math.rad(82 * sit), 0, math.rad(4 * sit)))
			setJoint(n.Joints, "LeftKnee", CFrame.Angles(math.rad(-82 * sit), 0, 0))
			setJoint(n.Joints, "RightKnee", CFrame.Angles(math.rad(-82 * sit), 0, 0))
		end

		local criticShake = if isHarsh and n.Role == "Judge" and n.JudgeIdx == 2 then math.sin(t * 7) * 0.24 else 0
		setJoint(n.Joints, "Neck", CFrame.fromOrientation(n.Pitch, n.Yaw * 0.7 + criticShake, 0))
		setJoint(n.Joints, "Waist", CFrame.fromOrientation(math.sin(t * 2 + n.Phase) * 0.025, n.Yaw * 0.3, 0))

		if n.Role == "Judge" then
			local delayS = ((n.JudgeIdx or 1) - 1) * 0.35
			local pop = if showPhase == "VERDICT" then springPop((vAge - delayS) / 0.55) else 0
			n.PadA += (pop - n.PadA) * (1 - math.exp(-14 * dt))
			setJoint(n.Joints, "RightShoulder", CFrame.Angles(math.rad(155 * n.PadA + 15), 0, math.rad(10 * n.PadA)))
			setJoint(n.Joints, "RightElbow", CFrame.Angles(math.rad(25 * (1 - n.PadA)), 0, 0))
			setJoint(n.Joints, "LeftShoulder", CFrame.Angles(math.rad(24), 0, math.rad(-8)))
		elseif n.Role == "Press" then
			local aim = if showPhase ~= "IDLE" then 1 else 0
			setJoint(n.Joints, "RightShoulder", CFrame.Angles(math.rad(76 * aim), math.rad(-16 * aim), 0))
			setJoint(n.Joints, "RightElbow", CFrame.Angles(math.rad(68 * aim), 0, 0))
			setJoint(n.Joints, "LeftShoulder", CFrame.Angles(math.rad(70 * aim), math.rad(22 * aim), 0))
			setJoint(n.Joints, "LeftElbow", CFrame.Angles(math.rad(70 * aim), 0, 0))
			if (showPhase == "APEX" or (showPhase == "VERDICT" and not isHarsh)) and t >= n.NextFlash then
				n.NextFlash = t + (if isOvation then 0.35 else 0.9) + math.random() * 0.45
				if n.FlashL then n.FlashL.Enabled = true end
				if n.FlashBB then n.FlashBB.Enabled = true end
				task.delay(0.06, function()
					if n.FlashL then n.FlashL.Enabled = false end
					if n.FlashBB then n.FlashBB.Enabled = false end
				end)
			end
		else
			if n.Phone then n.Phone.Transparency = if checkPhone then 0 else 1 end
			if checkPhone then
				setJoint(n.Joints, "LeftShoulder", CFrame.Angles(math.rad(42), math.rad(18), 0))
				setJoint(n.Joints, "LeftElbow", CFrame.Angles(math.rad(75), 0, 0))
				setJoint(n.Joints, "RightShoulder", CFrame.Angles(math.rad(12), 0, 0))
			elseif showPhase == "VERDICT" then
				local freq = if activeGrade == "S+" then 11 elseif activeGrade == "S" then 9.5 elseif activeGrade == "A" then 7.5 elseif activeGrade == "B" then 5.2 else 3.0
				local cl = math.abs(math.sin(t * freq + n.Phase))
				local lift = if isOvation then 66 else 48
				setJoint(n.Joints, "LeftShoulder", CFrame.Angles(math.rad(lift), math.rad(20 + cl * 14), 0))
				setJoint(n.Joints, "RightShoulder", CFrame.Angles(math.rad(lift), math.rad(-20 - cl * 14), 0))
				setJoint(n.Joints, "LeftElbow", CFrame.Angles(math.rad(60 - cl * 18), 0, 0))
				setJoint(n.Joints, "RightElbow", CFrame.Angles(math.rad(60 - cl * 18), 0, 0))
			else
				setJoint(n.Joints, "LeftShoulder", CFrame.Angles(math.rad(18), math.rad(8), 0))
				setJoint(n.Joints, "RightShoulder", CFrame.Angles(math.rad(18), math.rad(-8), 0))
				setJoint(n.Joints, "LeftElbow", CFrame.Angles(math.rad(35), 0, 0)); setJoint(n.Joints, "RightElbow", CFrame.Angles(math.rad(35), 0, 0))
			end
		end
	end
end

-- Походка модели + купленные Позы (360° / 720° / DollWave / HipHand) + прожектор HeroRunwayKey!
local function driveRunwayWalkAndPose(rig: Model, elapsed: number): Vector3
	local j = getRigJoints(rig)
	local startPos = rig:GetAttribute("RunwayStartPos")
	local endPos = rig:GetAttribute("RunwayEndPos")
	if typeof(startPos) ~= "Vector3" or typeof(endPos) ~= "Vector3" then
		startPos = Vector3.new(70, 4.3, 16.5); endPos = Vector3.new(70, 4.3, -15.2)
	end
	local walkA = math.clamp(elapsed / WALK_DURATION, 0, 1)
	local eased = if walkA > 0.85 then 0.85 + 0.15 * (1 - (1 - (walkA - 0.85) / 0.15) ^ 2) else walkA
	local curPos = (startPos :: Vector3):Lerp(endPos :: Vector3, eased)
	local lookAhead = (endPos :: Vector3) + Vector3.new(0, 0, -12)

	local wWalk = math.clamp((1 - walkA) * 7, 0, 1)
	local wPose = 1 - wWalk
	local bob = math.abs(math.sin(elapsed * 6.8)) * 0.1 * wWalk

	local spinAngle = 0
	if walkA >= 0.96 then
		local spT = math.clamp((elapsed - WALK_DURATION) / 1.15, 0, 1)
		local sm = spT * spT * (3 - 2 * spT)
		if activePoseId == "double_turn_finale" then spinAngle = sm * math.pi * 4
		elseif activePoseId == "cold_editorial_spin" or activePoseId == "dramatic_hair_flip" then spinAngle = sm * math.pi * 2 end
	end
	rig:PivotTo(CFrame.lookAt(curPos + Vector3.new(0, bob, 0), lookAhead) * CFrame.Angles(0, spinAngle, 0))

	-- Тень #1 едет за моделью по Z
	if not cachedHeroKey or not cachedHeroKey.Parent then
		local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
		local br = cachedBacklightRig or (rz and rz:FindFirstChild("BacklightRig"))
		cachedBacklightRig = br
		cachedHeroKey = br and br:FindFirstChild("HeroRunwayKey")
	end
	local hk = cachedHeroKey
	if hk and hk:IsA("BasePart") then hk.CFrame = CFrame.lookAt(Vector3.new(70 - 3.5, 13.5, curPos.Z - 2), curPos) end

	local ph = elapsed * 6.8; local s, c = math.sin(ph), math.cos(ph)
	local wave = if activePoseId == "doll_wave" then math.sin(elapsed * 6) * 0.25 else 0
	setJoint(j, "LeftHip", CFrame.Angles(s * 0.56 * wWalk + math.rad(8) * wPose, 0, math.rad(-4 - 4 * wPose)))
	setJoint(j, "RightHip", CFrame.Angles(-s * 0.56 * wWalk + math.rad(-10) * wPose, 0, math.rad(4 + 6 * wPose)))
	setJoint(j, "LeftKnee", CFrame.Angles(-math.max(0, c) * 0.62 * wWalk + math.rad(-12) * wPose, 0, 0))
	setJoint(j, "RightKnee", CFrame.Angles(-math.max(0, -c) * 0.62 * wWalk, 0, 0))
	setJoint(j, "Waist", CFrame.Angles(math.sin(elapsed * 2) * 0.03 * wPose, s * 0.16 * wWalk + math.rad(18) * wPose, s * 0.08 * wWalk + math.rad(5) * wPose))
	setJoint(j, "Neck", CFrame.Angles(math.rad(3), -s * 0.08 * wWalk + math.rad(-18) * wPose, math.rad(if activePoseId == "doll_wave" then 12 else -4) * wPose))
	setJoint(j, "LeftShoulder", CFrame.Angles(-s * 0.36 * wWalk + math.rad(-8) * wPose, 0, math.rad(-8) * wWalk + math.rad(-34) * wPose))
	setJoint(j, "RightShoulder", CFrame.Angles(s * 0.36 * wWalk + math.rad(if activePoseId == "doll_wave" then 115 else 18) * wPose, 0, math.rad(8) * wWalk + math.rad(22) * wPose + wave))
	setJoint(j, "LeftElbow", CFrame.Angles(math.rad(14) * wWalk + math.rad(72) * wPose, 0, 0))
	setJoint(j, "RightElbow", CFrame.Angles(math.rad(14) * wWalk + math.rad(if activePoseId == "doll_wave" then 65 else 24) * wPose, 0, 0))
	return curPos
end

local PRESETS: { [string]: { Dist: number, YOff: number, Pitch: number, Fov: number } } = {
	FULL = { Dist = 9.2, YOff = -1.55, Pitch = 4, Fov = 44 },
	FACE = { Dist = 2.8, YOff = 0.05, Pitch = 2, Fov = 34 },
	UPPER = { Dist = 4.4, YOff = -0.55, Pitch = 4, Fov = 38 },
	LEGS = { Dist = 5.0, YOff = -2.35, Pitch = 8, Fov = 40 },
}
local function getFocusBase(): Vector3
	if activeModel and activeModel.Parent then
		local h = activeModel:FindFirstChild("Head")
		if h and h:IsA("BasePart") then return h.Position end
	end
	return Vector3.new(0, 4.6, 0)
end
local function applyPreset(id: string)
	local p = PRESETS[id] or PRESETS.FULL; local base = getFocusBase()
	targetYaw = 0; targetPitch = p.Pitch; targetDist = p.Dist; targetHeight = base.Y + p.YOff; targetFov = p.Fov
end

UserInputService.InputBegan:Connect(function(inp, gp)
	if gp or (camMode ~= "STUDIO" and camMode ~= "PHOTO") then return end
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.MouseButton2 or inp.UserInputType == Enum.UserInputType.Touch then
		draggingInput = inp; lastDragPos = Vector2.new(inp.Position.X, inp.Position.Y)
	end
end)
UserInputService.InputChanged:Connect(function(inp, gp)
	if camMode ~= "STUDIO" and camMode ~= "PHOTO" then return end
	if inp.UserInputType == Enum.UserInputType.MouseWheel and not gp then
		if camMode == "PHOTO" then
			photoDist = math.clamp(photoDist - inp.Position.Z * 0.55, 2.2, 12.0)
		else
			targetDist = math.clamp(targetDist - inp.Position.Z * 0.55, 1.6, 10.8)
		end
		return
	end
	if not draggingInput then return end
	local matchM = (draggingInput.UserInputType == Enum.UserInputType.MouseButton1 or draggingInput.UserInputType == Enum.UserInputType.MouseButton2) and inp.UserInputType == Enum.UserInputType.MouseMovement
	if matchM or inp == draggingInput then
		local cur = Vector2.new(inp.Position.X, inp.Position.Y); local d = cur - lastDragPos; lastDragPos = cur
		if camMode == "PHOTO" then
			photoYaw -= d.X * 0.42; photoPitch = math.clamp(photoPitch + d.Y * 0.26, -24, 38)
		else
			targetYaw -= d.X * 0.42; targetPitch = math.clamp(targetPitch + d.Y * 0.26, -24, 38)
		end
	end
end)
UserInputService.InputEnded:Connect(function(inp)
	if draggingInput and (inp == draggingInput or inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.MouseButton2) then draggingInput = nil end
end)

local function setModelIsolatedHidden(model: Model, hide: boolean)
	local mod = if hide then 1 else 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = mod
		elseif d:IsA("Decal") then
			d.Transparency = if hide then 1 else 0
		elseif d:IsA("ParticleEmitter") then
			d.Enabled = not hide
		elseif d:IsA("SurfaceGui") then
			d.Enabled = not hide
		end
	end
end

local hookedMenuRig: Model? = nil
local lastMenuVisVer = -1
local lastMenuVisHide: boolean? = nil
local hookedModelSet: { [Instance]: boolean } = {}
local refreshStudioIsolation: () -> ()
local function ensureModelHook(m: Instance)
	if not m:IsA("Model") or hookedModelSet[m] then return end
	hookedModelSet[m] = true
	m.DescendantAdded:Connect(function() if refreshStudioIsolation then task.defer(refreshStudioIsolation) end end)
	m.AncestryChanged:Connect(function(_, parent) if not parent then hookedModelSet[m] = nil end end)
end

refreshStudioIsolation = function()
	local effMode = if camMode == "PHOTO" then prevPhotoCamMode else camMode
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	if rz then
		cachedRunwayZone = rz
		local sc = rz:FindFirstChild("MenuShowcase")
		local msRig = sc and sc:FindFirstChild("MenuShowcaseRig")
		if msRig and msRig:IsA("Model") then
			if hookedMenuRig ~= msRig then
				hookedMenuRig = msRig
				msRig.DescendantAdded:Connect(function()
					local em = if camMode == "PHOTO" then prevPhotoCamMode else camMode
					if em ~= "MENU" then task.defer(setModelIsolatedHidden, msRig, true) end
				end)
			end
			local hideMs = (effMode ~= "MENU")
			lastMenuVisHide = hideMs
			lastMenuVisVer = tonumber(msRig:GetAttribute("RigVisualVersion")) or 0
			setModelIsolatedHidden(msRig, hideMs)
		end
	end

	local studio = cachedStudioFolder or Workspace:FindFirstChild("BackstageStudio")
	local af = cachedActiveModels or (studio and studio:FindFirstChild("ActiveModels"))
	if studio then cachedStudioFolder = studio end
	if af then cachedActiveModels = af end

	local myUid = localPlayer.UserId
	local function applyFolder(folder: Instance?, isOnlineTemp: boolean)
		if not folder then return end
		for _, ch in folder:GetChildren() do
			if ch:IsA("Model") then
				local hide = true
				if effMode == "MENU" then
					hide = true
				elseif effMode == "STUDIO" then
					if isOnlineTemp then
						hide = true
					else
						local owner = ch:GetAttribute("OwnerUserId")
						local isMine = (owner == myUid) or (ch == activeModel)
						hide = not isMine
					end
				elseif effMode == "RUNWAY" then
					local focusR = if camMode == "PHOTO" and photoFocusModel then photoFocusModel else runwayModel
					hide = (ch ~= focusR)
				elseif effMode == "PODIUM" then
					local hrp = ch:FindFirstChild("HumanoidRootPart")
					hide = not (hrp and hrp:IsA("BasePart") and hrp.Position.Y > -10)
				end
				ensureModelHook(ch)
				setModelIsolatedHidden(ch, hide)
			end
		end
	end

	applyFolder(af, false)
	applyFolder(rz and rz:FindFirstChild("OnlineTemp"), true)
end

local function applyCrowdOptimization()
	buildCrowdCache()
	for _, n in crowdList do
		local hide = false
		if optCrowdMode == 1 then
			hide = (n.Role == "Guest")
		elseif optCrowdMode == 0 then
			hide = (n.Role == "Guest" or n.Role == "VIP")
		end
		n.OptHidden = hide
		setModelIsolatedHidden(n.Rig, hide)
	end
end

sigSettings.Event:Connect(function(cfg: any)
	if type(cfg) ~= "table" then return end
	if cfg.Particles ~= nil then
		optParticles = cfg.Particles == true
		applyRunwayTheme(activeThemeId)
		local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
		local fp = rz and rz:FindFirstChild("FinalePetals")
		local pb = fp and fp:FindFirstChild("PetalBurst")
		if pb and pb:IsA("ParticleEmitter") then pb.Enabled = optParticles end
		local studio = cachedStudioFolder or Workspace:FindFirstChild("BackstageStudio")
		for _, f in { studio and studio:FindFirstChild("ActiveModels"), rz and rz:FindFirstChild("OnlineTemp") } do
			if f then
				for _, d in f:GetDescendants() do
					if d:IsA("ParticleEmitter") and d.Name == "RunwayAura" then d.Enabled = optParticles end
				end
			end
		end
	end
	if type(cfg.CrowdMode) == "number" then
		optCrowdMode = cfg.CrowdMode
		applyCrowdOptimization()
	end
	if cfg.Reflections ~= nil then
		optReflections = cfg.Reflections == true
		local v = GameConfig.Venues[activeVenueId] or GameConfig.Venues.TOKYO
		local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
		local rf = rz and rz:FindFirstChild("RunwayFloor")
		if rf and rf:IsA("BasePart") then rf.Reflectance = if optReflections then v.CatwalkRef else 0 end
		local dec = rz and rz:FindFirstChild("RunwayDecor")
		local pp = dec and dec:FindFirstChild("PosePlatform")
		if pp and pp:IsA("BasePart") then pp.Reflectance = if optReflections then v.CatwalkRef else 0 end
	end
	if cfg.PostFX ~= nil then
		optPostFX = cfg.PostFX == true
		applyLightingProfile(camMode == "STUDIO", activeVenueId)
	end
end)

GameConfig.GetClientSignal("Filter_Changed").Event:Connect(function(twId: string?, flId: string?)
	if type(twId) == "string" then activeTwistId = twId end
	if type(flId) == "string" and #flId > 0 then activeFilterId = flId end
	applyLightingProfile(camMode == "STUDIO", activeVenueId)
end)

local function resetVisiblePodiumPoses()
	local studio = cachedStudioFolder or Workspace:FindFirstChild("BackstageStudio")
	local af = cachedActiveModels or (studio and studio:FindFirstChild("ActiveModels"))
	local rz = cachedRunwayZone or Workspace:FindFirstChild("RunwayZone")
	local ot = rz and rz:FindFirstChild("OnlineTemp")
	for _, folder in { af, ot } do
		if folder then
			for _, ch in folder:GetChildren() do
				if ch:IsA("Model") then
					local hrp = ch:FindFirstChild("HumanoidRootPart")
					if hrp and hrp:IsA("BasePart") and hrp.Position.Y > -10 then
						resetRigPose(ch)
					end
				end
			end
		end
	end
end

local hookedOnlineTemp: Instance? = nil
local function hookOnlineTempFolder(ot: Instance)
	if ot == hookedOnlineTemp then return end
	hookedOnlineTemp = ot
	ot.ChildAdded:Connect(function() task.defer(refreshStudioIsolation) end)
	ot.ChildRemoved:Connect(function() task.defer(refreshStudioIsolation) end)
end

task.spawn(function()
	local studio = Workspace:WaitForChild("BackstageStudio", 10)
	local af = studio and studio:WaitForChild("ActiveModels", 10)
	if af then
		cachedStudioFolder = studio; cachedActiveModels = af
		af.ChildAdded:Connect(function() task.defer(refreshStudioIsolation) end)
		af.ChildRemoved:Connect(function() task.defer(refreshStudioIsolation) end)
	end
	local rz = Workspace:WaitForChild("RunwayZone", 10)
	if rz then
		cachedRunwayZone = rz
		local ot = rz:FindFirstChild("OnlineTemp")
		if ot then hookOnlineTempFolder(ot) end
		rz.ChildAdded:Connect(function(ch)
			if ch.Name == "OnlineTemp" then
				hookOnlineTempFolder(ch)
				task.defer(refreshStudioIsolation)
			end
		end)
	end
end)

RunService:BindToRenderStep("BackstageMasterCamera", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local cam = Workspace.CurrentCamera; if not cam then return end
	cam.CameraType = Enum.CameraType.Scriptable
	clockT += dt
	local dof = cachedPortraitDOF
	-- Subtle BPM-synced runway edge neon pulse during RUNWAY/PODIUM!
	if camMode == "RUNWAY" or camMode == "PODIUM" then
		local rzP = cachedRunwayZone
		local decP = rzP and rzP:FindFirstChild("RunwayDecor")
		if decP then
			local beat = math.abs(math.sin(clockT * math.pi * (activeBPM / 60)))
			local tr = 0.28 - beat * 0.26
			for _, p in decP:GetChildren() do
				if p:IsA("BasePart") and (p.Name == "EdgeNeon" or p.Name == "JudgesDeskNeon") then
					p.Transparency = tr
				end
			end
		end
	end
	-- Guard: keep MenuShowcaseRig hidden outside MENU even after live ApplySnapshotToModel swaps!
	do
		local effM = if camMode == "PHOTO" then prevPhotoCamMode else camMode
		local wantHide = (effM ~= "MENU")
		local sc = cachedRunwayZone and cachedRunwayZone:FindFirstChild("MenuShowcase")
		local msR = sc and sc:FindFirstChild("MenuShowcaseRig")
		if msR and msR:IsA("Model") then
			local vv = tonumber(msR:GetAttribute("RigVisualVersion")) or 0
			if wantHide and (lastMenuVisHide ~= true or vv ~= lastMenuVisVer) then
				lastMenuVisHide = true; lastMenuVisVer = vv
				setModelIsolatedHidden(msR, true)
			end
		end
	end

	if camMode == "MENU" then
		animateShowcaseGirl(clockT); animateAudience(clockT, dt)
		local shot = math.floor(clockT / 7.5) % 4
		local sway = math.sin(clockT * 0.42) * 1.1
		local camPos: Vector3; local lookAt: Vector3; local fov = 40
		if shot == 0 then
			camPos = Vector3.new(66.5 + sway, 4.4, -29.4); lookAt = Vector3.new(69.4, 3.2, -20.2); fov = 46
		elseif shot == 1 then
			camPos = Vector3.new(59.5 + sway, 6.8, -30.2); lookAt = Vector3.new(70.0, 4.2, -10.0); fov = 48
		elseif shot == 2 then
			camPos = Vector3.new(74.8 - sway, 3.6, -29.2); lookAt = Vector3.new(68.6, 3.2, -20.8); fov = 44
		else
			camPos = Vector3.new(70.0 + sway * 1.8, 9.6, -37.8); lookAt = Vector3.new(70.0, 3.6, -18.0); fov = 48
		end
		local sm = 1 - math.exp(-3.2 * dt)
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(camPos, lookAt), sm)
		cam.FieldOfView += (fov - cam.FieldOfView) * sm
		if dof and dof:IsA("DepthOfFieldEffect") then dof.FocusDistance = (cam.CFrame.Position - lookAt).Magnitude end

	elseif camMode == "PODIUM" then
		animateAudience(clockT, dt)
		local camPos = Vector3.new(70.0 + math.sin(clockT * 0.35) * 4.2, 5.2, -28.6)
		local lookAt = Vector3.new(70.0, 4.0, -15.8)
		local sm = 1 - math.exp(-4.5 * dt)
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(camPos, lookAt), sm)
		cam.FieldOfView += (48 - cam.FieldOfView) * sm
		if dof and dof:IsA("DepthOfFieldEffect") then dof.FocusDistance = (cam.CFrame.Position - lookAt).Magnitude end

	elseif camMode == "PHOTO" then
		animateAudience(clockT, dt)
		local basePos = Vector3.new(70, 3.6, -15.2)
		if prevPhotoCamMode == "RUNWAY" and photoFocusModel and photoFocusModel.Parent then
			basePos = driveRunwayWalkAndPose(photoFocusModel, WALK_DURATION + 1.2) + Vector3.new(0, 0.35, 0)
		end
		local a = 1 - math.exp(-9 * dt)
		photoCurYaw += (photoYaw - photoCurYaw) * a; photoCurPitch += (photoPitch - photoCurPitch) * a
		photoCurDist += (photoDist - photoCurDist) * a; photoCurYOff += (photoYOff - photoCurYOff) * a; photoCurFov += (photoFov - photoCurFov) * a
		local focus = basePos + Vector3.new(0, photoCurYOff, 0)
		local yr, pr = math.rad(photoCurYaw), math.rad(photoCurPitch)
		local off = Vector3.new(math.sin(yr) * math.cos(pr) * photoCurDist, math.sin(pr) * photoCurDist, -math.cos(yr) * math.cos(pr) * photoCurDist)
		cam.CFrame = CFrame.lookAt(focus + off, focus); cam.FieldOfView = photoCurFov
		if dof and dof:IsA("DepthOfFieldEffect") then dof.FocusDistance = (cam.CFrame.Position - focus).Magnitude end

	elseif camMode == "RUNWAY" then
		runwayElapsed += dt
		animateAudience(clockT, dt)
		local rigPos = Vector3.new(70, 4.3, -15.2)
		if runwayModel and runwayModel.Parent then rigPos = driveRunwayWalkAndPose(runwayModel, runwayElapsed) + Vector3.new(0, 0.5, 0) end

		local desiredCF: CFrame; local desiredFov = 42
		local bx = math.noise(clockT * 0.45, 1.3) * 0.14
		local by = math.noise(clockT * 0.45, 4.7) * 0.10
		if runwayElapsed < 1.4 then
			-- 1. Low telephoto portal silhouette
			desiredCF = CFrame.lookAt(Vector3.new(70 - 3.6 + bx, 3.2 + by, rigPos.Z - 14.5), rigPos + Vector3.new(0, 0.4, 0)); desiredFov = 34
		elseif runwayElapsed < 4.6 then
			-- 2. Glider low-angle tracking
			desiredCF = CFrame.lookAt(Vector3.new(70 - 7.4 + bx, 4.0 + by, rigPos.Z - 10.6), rigPos + Vector3.new(0, 0.3, 0)); desiredFov = 42
		elseif runwayElapsed < 6.8 then
			-- 3. POSE_APEX dramatic push-in + 2.5 deg Vogue Dutch Tilt
			desiredCF = CFrame.lookAt(rigPos + Vector3.new(-3.4 + bx, 0.85 + by, -10.8), rigPos + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(2.5)); desiredFov = 33
		elseif (not isOnlineWalk) and runwayElapsed < 8.6 then
			-- 4. Judges Reveal sweeping crane
			local pan = (runwayElapsed - 6.8) / 1.8
			desiredCF = CFrame.lookAt(Vector3.new(65.5 + pan * 9.0, 4.8, -23.2), Vector3.new(70.0, 3.8, -33.6)); desiredFov = 43
		else
			-- 5. Bounded front-hemisphere showcase sweep
			local orbStart = if isOnlineWalk then 6.8 else 8.6
			local ang = math.sin((runwayElapsed - orbStart) * 0.55) * 0.66
			desiredCF = CFrame.lookAt(rigPos + Vector3.new(math.sin(ang) * 11.2, 1.2, -math.cos(ang) * 11.2), rigPos + Vector3.new(0, 0.2, 0)); desiredFov = 43
		end
		local sm = 1 - math.exp(-5.2 * dt)
		cam.CFrame = cam.CFrame:Lerp(desiredCF, sm)
		cam.FieldOfView += (desiredFov - cam.FieldOfView) * sm
		if dof and dof:IsA("DepthOfFieldEffect") then dof.InFocusRadius = 18; dof.FarIntensity = 0.18; dof.FocusDistance = (cam.CFrame.Position - rigPos).Magnitude end
	else
		-- Living Studio Model: subtle breathing + playful check turn, sparkle & golden Highlight rim flash on outfit change!
		if activeModel and activeModel.Parent then
			local eqT = tonumber(activeModel:GetAttribute("LastEquipT")) or 0
			if eqT > lastStudioEquipT then
				lastStudioEquipT = eqT
				studioBounceStartT = clockT
				emitSparkleBurst(activeModel, Color3.fromHex("#FF2E5B"), Color3.fromHex("#E8C987"), 14)
				local hl = activeModel:FindFirstChild("_EquipFlash")
				if not hl or not hl:IsA("Highlight") then
					hl = Instance.new("Highlight"); hl.Name = "_EquipFlash"; hl.FillTransparency = 1
					hl.OutlineColor = Color3.fromHex("#E8C987"); hl.DepthMode = Enum.HighlightDepthMode.Occluded
					hl.Parent = activeModel
				end
				(hl :: Highlight).OutlineTransparency = 0.12
				TweenService:Create(hl, TweenInfo.new(0.42, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { OutlineTransparency = 1 }):Play()
			end
			local j = getRigJoints(activeModel)
			local age = clockT - studioBounceStartT
			local pop = if age >= 0 and age < 0.75 then math.sin((age / 0.75) * math.pi) else 0
			setJoint(j, "Waist", CFrame.Angles(math.sin(clockT * 1.5) * 0.022, math.rad(14 * pop), 0))
			setJoint(j, "Neck", CFrame.Angles(math.rad(-2 * pop), math.rad(-10 * pop + math.sin(clockT * 0.8) * 3), math.rad(3 * pop)))
			setJoint(j, "LeftShoulder", CFrame.Angles(math.rad(-6 * pop), 0, math.rad(-6 - 10 * pop)))
			setJoint(j, "RightShoulder", CFrame.Angles(math.rad(10 * pop), 0, math.rad(6 + 10 * pop)))
		end
		local a = 1 - math.exp(-9 * dt)
		curYaw += (targetYaw - curYaw) * a; curPitch += (targetPitch - curPitch) * a
		curDist += (targetDist - curDist) * a; curHeight += (targetHeight - curHeight) * a; curFov += (targetFov - curFov) * a
		local base = getFocusBase(); local focus = Vector3.new(base.X, curHeight, base.Z)
		local yr, pr = math.rad(curYaw), math.rad(curPitch)
		local off = Vector3.new(math.sin(yr) * math.cos(pr) * curDist, math.sin(pr) * curDist, -math.cos(yr) * math.cos(pr) * curDist)
		cam.CFrame = CFrame.lookAt(focus + off, focus); cam.FieldOfView = curFov
		if dof and dof:IsA("DepthOfFieldEffect") then dof.InFocusRadius = 4.2; dof.FarIntensity = 0.24; dof.FocusDistance = curDist end
	end
end)

local function hookOnlineSync(ch: Instance)
	if ch.Name == "StateSync" and ch:IsA("RemoteEvent") then
		ch.OnClientEvent:Connect(function(st: any)
			if type(st) ~= "table" then return end
			if type(st.TwistId) == "string" then activeTwistId = st.TwistId end
			if type(st.ThemeId) == "string" then applyRunwayTheme(st.ThemeId) end
		end)
	elseif ch.Name == "SendRunwayReaction" and ch:IsA("RemoteEvent") then
		ch.OnClientEvent:Connect(function(_sender: any, kind: any)
			local k = tostring(kind or "")
			if camMode == "RUNWAY" and runwayModel and runwayModel.Parent and (k == "FIRE" or k == "BRAVO") then
				local c0 = if k == "FIRE" then Color3.fromHex("#FF6B4A") else Color3.fromHex("#F0CE7D")
				emitSparkleBurst(runwayModel, c0, Color3.fromHex("#F07EA6"), 22)
			end
		end)
	elseif ch.Name == "OnlineShowSync" and ch:IsA("RemoteEvent") then
		ch.OnClientEvent:Connect(function(d: any)
			if type(d) ~= "table" or d.LobbyOnly then return end
			if type(d.TwistId) == "string" then activeTwistId = d.TwistId end
			if type(d.ThemeId) == "string" then applyRunwayTheme(d.ThemeId) end
			if d.State == "RUNWAY_WALK" and typeof(d.ContestantModel) == "Instance" and d.ContestantModel:IsA("Model") then
				setPodiumRaised(false, nil)
				local rig = d.ContestantModel :: Model
				updateStageLED(tostring(d.ContestantName or "MODEL"), "NOW WALKING  //  VOTE 1-5 ★", GameConfig.GetThemeVisual(activeThemeId).Neon)
				if rig ~= runwayModel or camMode ~= "RUNWAY" then
					local prevRig = runwayModel
					if prevRig and prevRig ~= rig and prevRig.Parent then resetRigPose(prevRig) end
					isOnlineWalk = true; photoFocusModel = nil
					runwayModel = rig; trackModel = rig; activePoseId = tostring(d.ContestantPose or "cold_editorial_spin")
					runwayElapsed = 0; camMode = "RUNWAY"; showPhase = "WALK"
					applyRunwayTheme(activeThemeId)
					refreshStudioIsolation()
					local cam = Workspace.CurrentCamera
					local hrp = rig:FindFirstChild("HumanoidRootPart")
					if cam and hrp and hrp:IsA("BasePart") then
						cam.CFrame = CFrame.lookAt(Vector3.new(70 - 6.4, 4.2, hrp.Position.Z - 13.0), hrp.Position + Vector3.new(0, 0.3, 0))
					end
					local myRig = rig
					task.delay(4.6, function()
						if camMode == "RUNWAY" and runwayModel == myRig then
							showPhase = "APEX"; setRunwayNeonColor(Color3.fromHex("#D13469"))
						end
					end)
				end
			elseif d.State == "PODIUM" then
				isOnlineWalk = false; runwayModel = nil; trackModel = nil; photoFocusModel = nil
				camMode = "PODIUM"; showPhase = "VERDICT"; activeGrade = "S+"; verdictStartT = clockT; runwayElapsed = 0
				setRunwayNeonColor(Color3.fromHex("#F0CE7D"))
				updateStageLED("★ FINAL PODIUM ★", "CONGRATULATIONS TOP 3!", Color3.fromHex("#F0CE7D"))
				setPodiumRaised(true, d.Podium)
				refreshStudioIsolation()
				resetVisiblePodiumPoses()
				task.delay(0.15, function()
					if camMode == "PODIUM" then
						refreshStudioIsolation()
						resetVisiblePodiumPoses()
					end
				end)
			elseif d.State == "DRESSING" or d.State == "INTERMISSION" or d.State == "IDLE" then
				setPodiumRaised(false, nil)
			end
		end)
	end
end
for _, ch in Remotes:GetChildren() do hookOnlineSync(ch) end
Remotes.ChildAdded:Connect(hookOnlineSync)

sigCamMode.Event:Connect(function(m: "MENU" | "STUDIO" | "RUNWAY" | "PODIUM")
	camMode = m
	if m == "MENU" or m == "STUDIO" then
		runwayModel = nil; trackModel = nil; photoFocusModel = nil; isOnlineWalk = false
		setPodiumRaised(false, nil)
	end
	if m == "STUDIO" then
		applyPreset("FULL")
		local targetV = if venueOverride ~= "AUTO" and GameConfig.Venues[venueOverride] then venueOverride else GameConfig.GetVenueForTheme(activeThemeId, activeTwistId).Id
		applyLightingProfile(true, targetV)
		GameConfig.GetClientSignal("Studio_ThemeSync"):Fire(targetV, activeThemeId)
	elseif m == "MENU" then
		applyVenue(if venueOverride ~= "AUTO" then venueOverride else "TOKYO")
	elseif m == "RUNWAY" or m == "PODIUM" then
		applyRunwayTheme(activeThemeId)
		applyLightingProfile(false, activeVenueId)
	end
	refreshStudioIsolation()
end)
GameConfig.GetClientSignal("Venue_Override").Event:Connect(function(vMode: string)
	venueOverride = tostring(vMode or "AUTO")
	if venueOverride ~= "AUTO" and GameConfig.Venues[venueOverride] then
		applyVenue(venueOverride)
	elseif camMode == "MENU" then
		applyVenue("TOKYO")
	else
		applyRunwayTheme(activeThemeId)
	end
end)
sigPhotoMode.Event:Connect(function(cmd: string, arg: any)
	if cmd == "ENTER" then
		if camMode ~= "PHOTO" then prevPhotoCamMode = camMode end
		photoFocusModel = if typeof(arg) == "Instance" and arg:IsA("Model") then arg else runwayModel
		photoYaw = 0; photoCurYaw = 0; photoPitch = 4; photoCurPitch = 4
		photoDist = if prevPhotoCamMode == "PODIUM" then 9.2 else 6.0; photoCurDist = photoDist
		photoYOff = 0.2; photoCurYOff = 0.2; photoFov = 36; photoCurFov = 36
		camMode = "PHOTO"
		refreshStudioIsolation()
	elseif cmd == "EXIT" then
		if camMode == "PHOTO" then
			camMode = prevPhotoCamMode
			photoFocusModel = nil
			refreshStudioIsolation()
		end
	elseif cmd == "PRESET" then
		local p = tostring(arg or "FULL")
		if p == "PORTRAIT" then photoDist = 3.2; photoYOff = 1.05; photoPitch = 2; photoFov = 32
		elseif p == "LOW" then photoDist = 5.4; photoYOff = -0.15; photoPitch = -8; photoFov = 35
		else photoDist = if prevPhotoCamMode == "PODIUM" then 9.2 else 6.2; photoYOff = 0.2; photoPitch = 5; photoFov = 38 end
	elseif cmd == "ZOOM" then
		photoDist = math.clamp(photoDist - (tonumber(arg) or 0) * 0.9, 2.2, 12.0)
	end
end)
sigRunwayCam.Event:Connect(function(rigOrData: any, poseId: string?)
	local rig: Model? = nil
	local chosenPose = poseId or "default_stride"
	if typeof(rigOrData) == "Instance" and rigOrData:IsA("Model") then
		rig = rigOrData
	elseif type(rigOrData) == "table" then
		local m = rigOrData.ModelRig
		if typeof(m) == "Instance" and m:IsA("Model") then rig = m end
		if type(rigOrData.PoseId) == "string" then chosenPose = rigOrData.PoseId end
	end
	isOnlineWalk = false; runwayModel = rig; activePoseId = chosenPose; runwayElapsed = 0; camMode = "RUNWAY"
	applyRunwayTheme(activeThemeId)
	refreshStudioIsolation()
	local cam = Workspace.CurrentCamera
	if cam and rig then
		local hrp = rig:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then cam.CFrame = CFrame.lookAt(Vector3.new(70 - 6.4, 4.2, hrp.Position.Z - 13.0), hrp.Position + Vector3.new(0, 0.3, 0)) end
	end
end)
sigSetPreset.Event:Connect(applyPreset)
sigZoom.Event:Connect(function(dir: number) if camMode == "STUDIO" then targetDist = math.clamp(targetDist - dir * 0.75, 1.6, 10.8) end end)
sigSetModel.Event:Connect(function(m: Model?) activeModel = m; if m and camMode == "STUDIO" then targetHeight = getFocusBase().Y - 1.25 end; refreshStudioIsolation() end)

