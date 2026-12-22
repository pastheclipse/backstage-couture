--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local ScoringRules = require(Modules:WaitForChild("ScoringRules"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evStartSession = remotes:WaitForChild("StartSession") :: RemoteEvent
local evReturnMenu = remotes:WaitForChild("ReturnToMenu") :: RemoteEvent
local evSubmitLook = remotes:WaitForChild("SubmitLook") :: RemoteEvent
local evNextRound = remotes:WaitForChild("NextRoundRequest") :: RemoteEvent
local evStateSync = remotes:WaitForChild("StateSync") :: RemoteEvent
local evRunwayReveal = remotes:WaitForChild("RunwayReveal") :: RemoteEvent
local evRunwayShow = remotes:WaitForChild("RunwayShowEvent") :: RemoteEvent
local evStartOnline = remotes:WaitForChild("StartOnlineShow") :: RemoteEvent
local evCastVote = remotes:WaitForChild("CastRunwayVote") :: RemoteEvent
local evOnlineSync = remotes:WaitForChild("OnlineShowSync") :: RemoteEvent
local evReaction = remotes:WaitForChild("SendRunwayReaction") :: RemoteEvent
local fnGetLB = remotes:WaitForChild("GetLeaderboard") :: RemoteFunction
local evSetMenuMode = remotes:WaitForChild("SetMenuShowcaseMode") :: RemoteEvent
local evSubmitQTE = remotes:WaitForChild("SubmitRunwayQTE") :: RemoteEvent

local bus = ServerStorage:WaitForChild("_ServiceBus")
local fnData = bus:WaitForChild("DataService") :: BindableFunction
local fnWardrobe = bus:WaitForChild("WardrobeService") :: BindableFunction

local runwayZone = Workspace:WaitForChild("RunwayZone")
local runwayStart = runwayZone:WaitForChild("RunwayStart") :: BasePart
local runwayEnd = runwayZone:WaitForChild("RunwayEnd") :: BasePart
local showcaseFolder = runwayZone:WaitForChild("MenuShowcase")

local GRADE_SCORES: { [string]: { number } } = {
	["S+"] = { 10, 10, 10 }, ["S"] = { 10, 9, 10 }, ["A"] = { 9, 8, 9 }, ["B"] = { 8, 7, 8 }, ["C"] = { 6, 5, 6 },
}

local menuGirlBaseCF: CFrame? = nil
local function getShowcaseRig(): Model?
	local r = showcaseFolder:FindFirstChild("MenuShowcaseRig")
	if r and r:IsA("Model") then
		local scCF = r:GetAttribute("SeatedCF")
		if typeof(scCF) == "CFrame" then menuGirlBaseCF = scCF :: CFrame
		elseif not menuGirlBaseCF then menuGirlBaseCF = r:GetPivot() end
		return r
	end
	return nil
end
local function updateHallOfFameBoard(list: { any })
	local dec = runwayZone:FindFirstChild("RunwayDecor")
	local board = dec and dec:FindFirstChild("HallOfFameBoard")
	local bsg = board and board:FindFirstChild("BoardGui")
	local bg = bsg and bsg:FindFirstChildOfClass("Frame")
	if not bg then return end
	for i = 1, 5 do
		local rl = bg:FindFirstChild("Row_" .. i)
		if rl and rl:IsA("TextLabel") then
			local en = list[i]
			if en then
				rl.Text = string.format("  #%d  %s  ·  %dW  ·  LVL %d", i, tostring(en.Name), tonumber(en.Wins) or 0, tonumber(en.Level) or 1)
			else
				rl.Text = string.format("  #%d  —", i)
			end
		end
	end
end
task.spawn(function()
	local idx = 1
	local cycles = 0
	while true do
		local r = getShowcaseRig()
		if r then
			r:SetAttribute("PoseIndex", idx)
			idx = (idx % 6) + 1
			cycles += 1
			if cycles % 3 == 0 then
				local anyLast = false
				for _, plr in Players:GetPlayers() do
					local pr = fnData:Invoke("GetProfile", plr)
					if pr and pr.MenuShowcaseMode == "LAST" then anyLast = true; break end
				end
				if not anyLast then
					pcall(function() fnWardrobe:Invoke("ApplySnapshotToModel", nil, r, nil) end)
				end
			end
		end
		task.wait(6.5)
	end
end)
local function setShowcaseVisible(_vis: boolean)
	-- Keep MenuShowcaseRig anchored at its base CFrame; clients hide it locally outside MENU.
	local r = getShowcaseRig()
	if r and menuGirlBaseCF then r:PivotTo(menuGirlBaseCF) end
end

type Session = {
	Phase: "MENU" | "BACKSTAGE" | "RUNWAY" | "RESULTS",
	ThemeIndex: number,
	TwistId: string,
	TimeRemaining: number,
	PhaseEndTime: number,
	ModelRig: Model?,
	RoundToken: number,
	IsOnline: boolean,
	QteHits: number,
	QteOverdrive: boolean,
	QteSubmitted: boolean,
}
local sessions: { [Player]: Session } = {}
local soloReactTs: { [Player]: number } = {}

type OnlineEntry = {
	Player: Player,
	Ready: boolean,
	ModelRig: Model?,
	ThemeVote: string?,
	VotesGiven: { [number]: number },
	LastVoteTs: number,
	LastReactTs: number,
	EquippedMeta: any,
}
local onlinePlayers: { [Player]: OnlineEntry } = {}
local P = GameConfig.Pacing
local INTERMISSION_SEC, SOLO_INTERMISSION_SEC = P.Intermission, P.SoloIntermission
local DRESSING_SEC, WALK_SEC, PODIUM_SEC, MAX_ONLINE = P.OnlineDressing, P.WalkSec, P.PodiumSec, 12

local online = {
	State = "IDLE", -- IDLE | INTERMISSION | DRESSING | RUNWAY_WALK | PODIUM
	Running = false,
	RoundToken = 0,
	PhaseEndTime = 0,
	ThemeIndex = 1,
	TwistId = "NONE",
	LastTwistId = "NONE",
	ThemeOptions = {} :: { string },
	SkipIntermission = false,
	ActiveContestantUid = 0,
	ActiveContestant = nil :: { UserId: number, Name: string, Rig: Model?, Pose: string }?,
	Votes = {} :: { [number]: { [number]: number } }, -- [targetUid][voterUid] = stars
	SimVotes = {} :: { [number]: { number } }, -- [targetUid] = { stars... }
	LastPodium = {} :: { any },
}

local function countOnline(): number
	local n = 0
	for p in onlinePlayers do if p.Parent then n += 1 end end
	return n
end

local function isInOnline(p: Player): boolean
	return onlinePlayers[p] ~= nil
end

local function emitPetals(amount: number)
	local fp = runwayZone:FindFirstChild("FinalePetals")
	local pe = fp and fp:FindFirstChild("PetalBurst")
	if pe and pe:IsA("ParticleEmitter") then pe:Emit(amount) end
end

local function getOnlineTempFolder(): Folder
	local f = runwayZone:FindFirstChild("OnlineTemp")
	if f and f:IsA("Folder") then return f end
	local nf = Instance.new("Folder")
	nf.Name = "OnlineTemp"
	nf.Parent = runwayZone
	return nf
end

local function clearOnlineTemp()
	local f = runwayZone:FindFirstChild("OnlineTemp")
	if f then f:ClearAllChildren() end
end

local lastCrowdRefreshT = 0
local CROWD_SKINS = { "#F4E4DF", "#E8CFC6", "#D9B4A4", "#C2917D", "#9B6A55", "#ECE2EA" }
local function refreshAudienceCrowd()
	if os.clock() - lastCrowdRefreshT < 12 then return end
	lastCrowdRefreshT = os.clock()
	task.spawn(function()
		local aud = runwayZone:FindFirstChild("Audience")
		if not aud then return end
		local guests: { Model } = {}
		local seatCFs: { { cf: CFrame, role: string } } = {}
		for _, ch in aud:GetChildren() do
			if ch:IsA("Model") and string.sub(ch.Name, 1, 6) == "Guest_" then
				local bcf = ch:GetAttribute("BaseCF")
				if typeof(bcf) == "CFrame" then
					table.insert(guests, ch)
					table.insert(seatCFs, { cf = bcf :: CFrame, role = tostring(ch:GetAttribute("Role") or "Guest") })
				end
			end
		end
		if #guests < 2 then return end
		-- Shuffle seats across all 22 guests so front rows look fresh every round!
		for i = #seatCFs, 2, -1 do
			local j = math.random(1, i)
			seatCFs[i], seatCFs[j] = seatCFs[j], seatCFs[i]
		end
		for i, g in guests do
			local slot = seatCFs[i]
			g:PivotTo(slot.cf)
			g:SetAttribute("BaseCF", slot.cf)
			g:SetAttribute("Role", slot.role)
		end
		-- Restyle 8 guests (prioritizing front-row VIP) with full body/hair/face/outfit swaps!
		local ordered: { Model } = {}
		for _, g in guests do if tostring(g:GetAttribute("Role")) == "VIP" then table.insert(ordered, g) end end
		for _, g in guests do if tostring(g:GetAttribute("Role")) ~= "VIP" then table.insert(ordered, g) end end
		local restyled = 0
		for _, g in ordered do
			if restyled >= 8 then break end
			local okR = pcall(function() return fnWardrobe:Invoke("RestyleNPC", nil, g) end)
			if okR then restyled += 1 end
			task.wait(0.22)
		end
	end)
end
task.delay(6.5, function() refreshAudienceCrowd() end)

local function fireOnline(ev: RemoteEvent, ...)
	for p in onlinePlayers do
		if p.Parent then ev:FireClient(p, ...) end
	end
end

local function setAuraEnabled(rig: Model?, enabled: boolean)
	if not rig or not rig.Parent then return end
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	local pe = hrp and hrp:FindFirstChild("RunwayAura")
	if pe and pe:IsA("ParticleEmitter") then pe.Enabled = enabled end
end

local function parkRigOffstage(rig: Model?)
	if not rig or not rig.Parent then return end
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then hrp.Anchored = true end
	setAuraEnabled(rig, false)
	rig:PivotTo(CFrame.new(0, -45, 0))
end

local function broadcastLobbyCount()
	local n = countOnline()
	local th = GameConfig.Themes[online.ThemeIndex]
	local payload = {
		LobbyOnly = true,
		State = online.State,
		PlayerCount = n,
		MaxPlayers = MAX_ONLINE,
		ThemeId = if th then th.Id else "GOTH",
	}
	for _, p in Players:GetPlayers() do
		if not onlinePlayers[p] then
			evOnlineSync:FireClient(p, payload)
		end
	end
end

local function getThemeVoteCounts(): { [string]: number }
	local counts: { [string]: number } = {}
	for _, tid in online.ThemeOptions do counts[tid] = 0 end
	for p, e in onlinePlayers do
		if p.Parent and e.ThemeVote and counts[e.ThemeVote] ~= nil then
			local prof = fnData:Invoke("GetProfile", p)
			local w = if prof and prof.OwnedPasses and prof.OwnedPasses.ThemeDirector then 3 else 1
			counts[e.ThemeVote] += w
		end
	end
	return counts
end

local function broadcastOnlineSync(extra: { [string]: any }?)
	local n = countOnline()
	local th = GameConfig.Themes[online.ThemeIndex]
	local pkt: { [string]: any } = {
		State = online.State,
		PlayerCount = n,
		MaxPlayers = MAX_ONLINE,
		PhaseEndTime = online.PhaseEndTime,
		TimeLeft = math.max(0, math.ceil(online.PhaseEndTime - Workspace:GetServerTimeNow())),
		ThemeId = if th then th.Id else "GOTH",
		TwistId = online.TwistId,
		ThemeOptions = online.ThemeOptions,
		ThemeVotes = if online.State == "INTERMISSION" then getThemeVoteCounts() else nil,
		IsStudioFallback = n <= 1,
	}
	if not extra then
		if online.State == "RUNWAY_WALK" and online.ActiveContestant then
			local ac = online.ActiveContestant
			pkt.ContestantUserId = ac.UserId
			pkt.ContestantName = ac.Name
			pkt.ContestantModel = ac.Rig
			pkt.ContestantPose = ac.Pose
		elseif online.State == "PODIUM" then
			pkt.Podium = online.LastPodium
		end
	end
	if extra then for k, v in extra do pkt[k] = v end end
	for p in onlinePlayers do
		if p.Parent then evOnlineSync:FireClient(p, pkt) end
	end
	broadcastLobbyCount()
end

local function placeRigOnRunway(rig: Model?, eqAura: string?): (Vector3, Vector3)
	local startPos = Vector3.new(runwayStart.Position.X, 4.3, runwayStart.Position.Z)
	local endPos = Vector3.new(runwayEnd.Position.X, 4.3, runwayEnd.Position.Z)
	if not rig or not rig.Parent then return startPos, endPos end
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local hip = if hum then hum.HipHeight else 2.0
	local halfH = if hrp and hrp:IsA("BasePart") then hrp.Size.Y * 0.5 else 1.0
	local startY = runwayStart.Position.Y + runwayStart.Size.Y * 0.5 + hip + halfH
	startPos = Vector3.new(runwayStart.Position.X, startY, runwayStart.Position.Z)
	endPos = Vector3.new(runwayEnd.Position.X, startY, runwayEnd.Position.Z)
	if hrp and hrp:IsA("BasePart") then
		hrp.Anchored = true
		local oldP = hrp:FindFirstChild("RunwayAura")
		if eqAura and eqAura ~= "none" then
			local applied = false
			for _, aDef in GameConfig.Progression.Shop.Auras do
				if aDef.Id == eqAura and aDef.Rate > 0 then
					if oldP then oldP:Destroy() end
					local pe = Instance.new("ParticleEmitter", hrp)
					pe.Name = "RunwayAura"; pe.Color = ColorSequence.new(aDef.C0, aDef.C1); pe.Rate = aDef.Rate
					pe.Lifetime = NumberRange.new(0.8, 1.5); pe.Speed = NumberRange.new(0.8, 2.2)
					pe.SpreadAngle = Vector2.new(180, 180); pe.LightEmission = 0.65
					pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, aDef.Size), NumberSequenceKeypoint.new(1, 0) })
					pe.Enabled = true
					applied = true
					break
				end
			end
			if not applied and oldP then oldP:Destroy() end
		elseif oldP then
			oldP:Destroy()
		end
	end
	rig:PivotTo(CFrame.lookAt(startPos, endPos))
	rig:SetAttribute("RunwayStartPos", startPos); rig:SetAttribute("RunwayEndPos", endPos)
	return startPos, endPos
end

local function spawnAIRival(): (Model?, any)
	local aud = runwayZone:FindFirstChild("Audience")
	if not aud then return nil, {} end
	local template = aud:FindFirstChild("Guest_1") or aud:FindFirstChild("Guest_2")
	if not template then
		for _, ch in aud:GetChildren() do
			if ch:IsA("Model") and string.sub(ch.Name, 1, 6) == "Guest_" then template = ch; break end
		end
	end
	if not template or not template:IsA("Model") then return nil, {} end
	local rival = template:Clone()
	rival.Name = "AIRival_Miku"
	rival:SetAttribute("OwnerUserId", -101)
	rival:SetAttribute("DisplayName", "MIKU // RIVAL")
	rival:SetAttribute("Role", nil)
	rival:SetAttribute("JudgeIndex", nil)
	for _, propName in { "ScorePaddle", "PhoneProp", "CameraProp", "CameraFlashLight", "CameraFlashFlare", "ScoreLabel", "ScoreStroke", "PaddleGrip" } do
		local found = rival:FindFirstChild(propName, true)
		if found then found:Destroy() end
	end
	for _, ch in rival:GetChildren() do
		if ch:IsA("LocalScript") then ch:Destroy() end
		if ch:IsA("BasePart") then ch.CanCollide = false end
	end
	local hum = rival:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local anim = hum:FindFirstChildOfClass("Animator"); if anim then anim:Destroy() end
	end
	local hrp = rival:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then hrp.Anchored = true; hrp.CanCollide = false end
	rival.Parent = getOnlineTempFolder()
	parkRigOffstage(rival)
	local meta = {
		{ AssetId = "r1", Name = "Dark Goth Hair", Category = "Hair", Tags = { "Dark", "Goth", "Anime" }, EdgeBonus = 8 },
		{ AssetId = "r2", Name = "Lace Corset Dress", Category = "Dresses", Tags = { "Dark", "Goth", "Outfit" }, EdgeBonus = 10 },
		{ AssetId = "r3", Name = "Anime Face", Category = "Face", Tags = { "Anime", "Cute" }, EdgeBonus = 8 },
		{ AssetId = "r4", Name = "Silver Choker", Category = "HeadNeck", Tags = { "Chrome", "Edge", "Accessories" }, EdgeBonus = 8 },
		{ AssetId = "r5", Name = "Platform Boots Acc", Category = "Extra", Tags = { "Street", "Edge", "Accessories" }, EdgeBonus = 8 },
	}
	return rival, meta
end

local function syncPlayerState(player: Player)
	local s = sessions[player]; if not s then return end
	local theme = GameConfig.Themes[s.ThemeIndex]
	local equippedMeta, eqMap = fnWardrobe:Invoke("GetEquippedMeta", player)
	local checklist = ScoringRules.ComputeChecklist(theme, equippedMeta or {})
	local prof = fnData:Invoke("GetProfile", player)
	local rankRU, rankEN = GameConfig.GetRankForLevel(if prof then prof.Level else 1)

	evStateSync:FireClient(player, {
		Phase = s.Phase, TimeRemaining = s.TimeRemaining, PhaseEndTime = s.PhaseEndTime,
		IsOnline = s.IsOnline == true, ThemeId = theme.Id, TwistId = s.TwistId,
		ModelName = "YUKI — 01", ModelRig = s.ModelRig, Equipped = eqMap or {}, Checklist = checklist,
		Stitch = if prof then prof.Stitch else 200, Level = if prof then prof.Level else 1,
		XP = if prof then prof.XP else 0, NextLevelXP = if prof then prof.NextLevelXP else 180,
		RankId = if prof then prof.RankId else 1, RankRU = rankRU, RankEN = rankEN,
		RankMult = if prof then prof.RankMult else 1.0, PrestigeStars = if prof then prof.PrestigeStars else 0,
		IsVIP = if prof and prof.OwnedPasses then prof.OwnedPasses.VIP == true else false,
		HasLookbookPro = if prof and prof.OwnedPasses then prof.OwnedPasses.LookbookPro == true else false,
		HasPhotoStudio = if prof and prof.OwnedPasses then prof.OwnedPasses.PhotoStudio == true else false,
		MenuShowcaseMode = if prof then prof.MenuShowcaseMode else "RANDOM",
		EquippedCosmetics = if prof then prof.EquippedCosmetics else nil,
	})
end

local function runRunwayReveal(player: Player, s: Session)
	if s.Phase == "RUNWAY" or s.Phase == "RESULTS" then return end
	s.Phase = "RUNWAY"; s.QteHits = 0; s.QteOverdrive = false; s.QteSubmitted = false
	local token = s.RoundToken
	fnWardrobe:Invoke("SetLocked", player, true)

	local theme = GameConfig.Themes[s.ThemeIndex]
	local equippedMeta = fnWardrobe:Invoke("GetEquippedMeta", player) or {}
	local pInfo = fnData:Invoke("GetProfile", player)
	local res = ScoringRules.Evaluate(theme, equippedMeta, {
		Cosmetics = if pInfo then pInfo.EquippedCosmetics else nil,
		RankId = if pInfo then pInfo.RankId else 1,
		RankMult = if pInfo then pInfo.RankMult else 1.0,
		IsVIP = if pInfo and pInfo.OwnedPasses then pInfo.OwnedPasses.VIP == true else false,
		TwistId = s.TwistId,
	})

	setShowcaseVisible(false)

	local rig = fnWardrobe:Invoke("GetCurrentModel", player) or s.ModelRig
	s.ModelRig = rig
	local eqPose = if pInfo and pInfo.EquippedCosmetics then pInfo.EquippedCosmetics.Poses else "default_stride"
	local eqAura = if pInfo and pInfo.EquippedCosmetics then pInfo.EquippedCosmetics.Auras else "none"

	placeRigOnRunway(rig, eqAura)

	local scores = res.JudgeScores or GRADE_SCORES[res.Grade] or { 8, 7, 8 }
	evRunwayShow:FireClient(player, "WALK_START", { model = rig })
	evRunwayReveal:FireClient(player, {
		ModelRig = rig, PoseId = eqPose, Result = res, JudgeScores = scores,
		GrantedStitch = res.RewardStitch, GrantedXP = res.RewardXP,
		NewStitch = if pInfo then pInfo.Stitch else 200,
		Level = if pInfo then pInfo.Level else 1,
		XP = if pInfo then pInfo.XP else 0,
		NextLevelXP = if pInfo then pInfo.NextLevelXP else 180,
		LeveledUp = false,
		ThemeId = theme.Id, TwistId = s.TwistId, ThemeTitle = theme.Title, ThemeTitleRU = theme.TitleRU, Duration = 9.0,
	})
	task.delay(4.6, function() if sessions[player] == s and s.RoundToken == token and s.Phase == "RUNWAY" then evRunwayShow:FireClient(player, "POSE_APEX", { model = rig }) end end)
	task.delay(6.8, function()
		if sessions[player] ~= s or s.RoundToken ~= token or s.Phase ~= "RUNWAY" or not player.Parent then return end
		local qteBonus = if s.QteHits >= 3 then 8 elseif s.QteHits > 0 then s.QteHits * 3 else 0
		if qteBonus > 0 or s.QteOverdrive then
			local stage = math.clamp((tonumber(res.StagePresence) or 0) + qteBonus, 25, 100)
			res.StagePresence = stage
			local tM = tonumber(res.ThemeMatch) or 0
			local comp = tonumber(res.Completeness) or 0
			local edge = tonumber(res.StyleEdge) or 0
			local harm = tonumber(res.Harmony) or 0
			local ov = math.clamp(math.floor((tM * 0.3 + comp * 0.22 + edge * 0.18 + harm * 0.16 + stage * 0.14) + 0.5) + (if res.ReqMet then 6 else 0), 5, 100)
			res.Overall = ov
			local gr = if ov >= 95 then "S+" elseif ov >= 88 then "S" elseif ov >= 78 then "A" elseif ov >= 64 then "B" else "C"
			res.Grade = gr
			if gr == "S+" then
				scores = { 10, 10, 10 }
			else
				scores = {
					math.clamp(math.floor((tM * 0.55 + stage * 0.45) / 10 + 0.5), 4, 10),
					math.clamp(math.floor((harm * 0.5 + comp * 0.5) / 10 + 0.35), 4, 10),
					math.clamp(math.floor((edge * 0.55 + tM * 0.45) / 10 + 0.5), 4, 10),
				}
			end
			res.JudgeScores = scores
			if s.QteOverdrive then
				res.RewardStitch = math.floor((tonumber(res.RewardStitch) or 0) * 1.15 + 0.5)
				res.StitchReward = res.RewardStitch
				if type(res.BonusBreakdown) == "table" then
					res.BonusBreakdown.OverdriveMult = 1.15
				end
			end
		end
		local newStitch, grantedStitch = fnData:Invoke("AddStitch", player, res.RewardStitch, true)
		local newLvl, newXP, nextXP, leveledUp, grantedXP = fnData:Invoke("AddXP", player, res.RewardXP)
		fnData:Invoke("RecordShow", player, res.Overall)
		if res.Grade == "S+" then fnData:Invoke("RecordWin", player) end
		pcall(function() fnWardrobe:Invoke("SaveCurrentAsLastOutfit", player) end)
		evRunwayShow:FireClient(player, "JUDGES_REVEAL", { model = rig, grade = res.Grade, scores = scores })
		evRunwayReveal:FireClient(player, {
			UpdateOnly = true, ModelRig = rig, PoseId = eqPose, Result = res, JudgeScores = scores,
			GrantedStitch = grantedStitch or res.RewardStitch, GrantedXP = grantedXP or res.RewardXP,
			NewStitch = newStitch, Level = newLvl, XP = newXP, NextLevelXP = nextXP, LeveledUp = leveledUp == true,
			ThemeId = theme.Id, TwistId = s.TwistId, ThemeTitle = theme.Title, ThemeTitleRU = theme.TitleRU, Duration = 9.0,
		})
	end)
	task.delay(9.2, function() if sessions[player] == s and s.RoundToken == token and s.Phase == "RUNWAY" then s.Phase = "RESULTS"; syncPlayerState(player) end end)
end

local function startBackstageRound(player: Player, advanceTheme: boolean)
	local s = sessions[player]; if not s then return end
	if advanceTheme then s.ThemeIndex = (s.ThemeIndex % #GameConfig.Themes) + 1 end
	evRunwayShow:FireClient(player, "RESET", {})
	s.RoundToken += 1; local token = s.RoundToken
	s.QteHits = 0; s.QteOverdrive = false; s.QteSubmitted = false
	local theme = GameConfig.Themes[s.ThemeIndex]
	s.TwistId = GameConfig.RollTwist(s.TwistId, false)
	local tw = GameConfig.GetTwistById(s.TwistId)
	s.Phase = "BACKSTAGE"; s.IsOnline = false; s.TimeRemaining = tw.DurationOverride or GameConfig.Pacing.SoloDressing or 240
	s.PhaseEndTime = Workspace:GetServerTimeNow() + s.TimeRemaining
	s.ModelRig = fnWardrobe:Invoke("BindFreshModel", player)
	refreshAudienceCrowd()
	task.wait(0.1); syncPlayerState(player)
	task.spawn(function()
		while sessions[player] == s and s.RoundToken == token and s.Phase == "BACKSTAGE" and not s.IsOnline do
			task.wait(0.5)
			if sessions[player] ~= s or s.RoundToken ~= token or s.Phase ~= "BACKSTAGE" or s.IsOnline then break end
			s.TimeRemaining = math.max(0, math.ceil(s.PhaseEndTime - Workspace:GetServerTimeNow()))
			if s.TimeRemaining <= 0 then runRunwayReveal(player, s); break end
		end
	end)
end

local function getOrCreateSession(p: Player): Session
	if not sessions[p] then
		sessions[p] = { Phase = "MENU", ThemeIndex = math.random(1, #GameConfig.Themes), TwistId = "NONE", TimeRemaining = 150, PhaseEndTime = 0, ModelRig = nil, RoundToken = 0, IsOnline = false, QteHits = 0, QteOverdrive = false, QteSubmitted = false }
	end
	return sessions[p]
end

local function pickThreeThemes(): { string }
	local idxs = {}
	for i = 1, #GameConfig.Themes do table.insert(idxs, i) end
	for i = #idxs, 2, -1 do local j = math.random(1, i); idxs[i], idxs[j] = idxs[j], idxs[i] end
	local out = {}
	for i = 1, math.min(3, #idxs) do table.insert(out, GameConfig.Themes[idxs[i]].Id) end
	return out
end

local function runOnlineLoop()
	if online.Running then return end
	online.Running = true
	task.spawn(function()
		while countOnline() > 0 do
			online.RoundToken += 1
			local tok = online.RoundToken
			clearOnlineTemp()
			table.clear(online.Votes); table.clear(online.SimVotes); table.clear(online.LastPodium)
			online.ActiveContestantUid = 0; online.ActiveContestant = nil; online.SkipIntermission = false

			-- 1. INTERMISSION (выбор общей темы + ролл твиста)
			online.State = "INTERMISSION"
			online.ThemeOptions = pickThreeThemes()
			online.TwistId = GameConfig.RollTwist(online.LastTwistId, true)
			online.LastTwistId = online.TwistId
			for _, e in onlinePlayers do e.Ready = false; e.ThemeVote = nil; table.clear(e.VotesGiven) end
			local iDur = if countOnline() <= 1 then SOLO_INTERMISSION_SEC else INTERMISSION_SEC
			online.PhaseEndTime = Workspace:GetServerTimeNow() + iDur
			broadcastOnlineSync()
			while Workspace:GetServerTimeNow() < online.PhaseEndTime and countOnline() > 0 and not online.SkipIntermission do
				task.wait(0.4)
			end
			if countOnline() == 0 then break end

			-- Выбираем победившую тему (ThemeDirector = вес 3)
			local vc = getThemeVoteCounts()
			local bestTid, bestV = online.ThemeOptions[1], -1
			for _, tid in online.ThemeOptions do
				if (vc[tid] or 0) > bestV then bestV = vc[tid] or 0; bestTid = tid end
			end
			for i, th in GameConfig.Themes do if th.Id == bestTid then online.ThemeIndex = i; break end end

			-- 2. DRESSING (5 минут / 90 сек в БЛИЦ в изолированной студии)
			local theme = GameConfig.Themes[online.ThemeIndex]
			local tw = GameConfig.GetTwistById(online.TwistId)
			local dSec = tw.OnlineDurationOverride or tw.DurationOverride or DRESSING_SEC
			online.State = "DRESSING"
			online.PhaseEndTime = Workspace:GetServerTimeNow() + dSec
			setShowcaseVisible(false)
			refreshAudienceCrowd()
			for p, e in onlinePlayers do
				if p.Parent then
					local s = getOrCreateSession(p)
					s.RoundToken += 1; s.IsOnline = true; s.ThemeIndex = online.ThemeIndex; s.TwistId = online.TwistId
					s.Phase = "BACKSTAGE"; s.TimeRemaining = dSec; s.PhaseEndTime = online.PhaseEndTime
					s.ModelRig = fnWardrobe:Invoke("BindFreshModel", p)
					e.ModelRig = s.ModelRig; e.Ready = false
					syncPlayerState(p)
				end
			end
			broadcastOnlineSync()
			while Workspace:GetServerTimeNow() < online.PhaseEndTime and countOnline() > 0 do
				local allReady = true
				for p, e in onlinePlayers do if p.Parent and not e.Ready then allReady = false; break end end
				if allReady then break end
				task.wait(0.5)
			end
			if countOnline() == 0 then break end

			-- 3. Собираем участников подиума (+AI-соперник при соло-тесте в Studio!)
			type Contestant = {
				UserId: number, Name: string, Player: Player?, Rig: Model?, Pose: string, Aura: string,
				EquippedMeta: any, Cosmetics: any, RankId: number, RankMult: number, IsVIP: boolean,
				BaseOverall: number, Result: any, AvgStars: number, VoteCount: number,
			}
			local contestants: { Contestant } = {}
			for p, e in onlinePlayers do
				if p.Parent then
					fnWardrobe:Invoke("SetLocked", p, true)
					local meta = fnWardrobe:Invoke("GetEquippedMeta", p) or {}
					e.EquippedMeta = meta
					local prof = fnData:Invoke("GetProfile", p)
					local rig = fnWardrobe:Invoke("GetCurrentModel", p) or e.ModelRig
					local cos = if prof then prof.EquippedCosmetics else nil
					local rId = if prof then prof.RankId else 1
					local rMult = if prof then prof.RankMult else 1.0
					local isVip = if prof and prof.OwnedPasses then prof.OwnedPasses.VIP == true else false
					local baseEval = ScoringRules.Evaluate(theme, meta, { Cosmetics = cos, RankId = rId, RankMult = rMult, IsVIP = isVip, TwistId = online.TwistId })
					table.insert(contestants, {
						UserId = p.UserId, Name = p.DisplayName, Player = p, Rig = rig,
						Pose = if cos and cos.Poses then cos.Poses else "default_stride",
						Aura = if cos and cos.Auras then cos.Auras else "none",
						EquippedMeta = meta, Cosmetics = cos, RankId = rId, RankMult = rMult, IsVIP = isVip,
						BaseOverall = baseEval.Overall, Result = baseEval, AvgStars = 0, VoteCount = 0,
					})
					local s = getOrCreateSession(p); s.Phase = "RUNWAY"; s.ModelRig = rig; syncPlayerState(p)
				end
			end
			if #contestants == 0 then break end

			local isSoloFallback = (#contestants == 1)
			if isSoloFallback then
				local rivalRig, rivalMeta = spawnAIRival()
				if rivalRig then
					local rEval = ScoringRules.Evaluate(theme, rivalMeta, { RankId = 3, RankMult = 1.16, TwistId = online.TwistId })
					table.insert(contestants, {
						UserId = -101, Name = "MIKU // RIVAL", Player = nil, Rig = rivalRig,
						Pose = "cold_editorial_spin", Aura = "silver_sparkles",
						EquippedMeta = rivalMeta, Cosmetics = { Poses = "cold_editorial_spin", Auras = "silver_sparkles" },
						RankId = 3, RankMult = 1.16, IsVIP = false, BaseOverall = rEval.Overall, Result = rEval, AvgStars = 0, VoteCount = 0,
					})
				end
			end

			-- 4. Поочерёдные выходы RUNWAY_WALK (13с на участника + живое голосование 1–5 ★)
			online.State = "RUNWAY_WALK"
			for _, c in contestants do parkRigOffstage(c.Rig) end
			for _, c in contestants do
				if countOnline() == 0 then break end
				for _, other in contestants do
					if other ~= c then parkRigOffstage(other.Rig) end
				end
				online.ActiveContestantUid = c.UserId
				online.ActiveContestant = { UserId = c.UserId, Name = c.Name, Rig = c.Rig, Pose = c.Pose }
				online.PhaseEndTime = Workspace:GetServerTimeNow() + WALK_SEC
				placeRigOnRunway(c.Rig, c.Aura)
				setAuraEnabled(c.Rig, true)

				if isSoloFallback and c.Player ~= nil then
					local baseStar = math.clamp(c.BaseOverall / 20, 2.4, 4.9)
					online.SimVotes[c.UserId] = {
						math.clamp(math.floor(baseStar + math.random(-1, 1) * 0.4 + 0.5), 2, 5),
						math.clamp(math.floor(baseStar + 0.5), 2, 5),
						math.clamp(math.floor(baseStar + math.random(0, 1) * 0.5 + 0.5), 3, 5),
					}
				end

				broadcastOnlineSync({
					ContestantUserId = c.UserId, ContestantName = c.Name,
					ContestantModel = c.Rig, ContestantPose = c.Pose, TimeLeft = WALK_SEC,
				})
				fireOnline(evRunwayShow, "WALK_START", { model = c.Rig })
				local myUid = c.UserId
				task.delay(4.6, function()
					if online.RoundToken == tok and online.State == "RUNWAY_WALK" and online.ActiveContestantUid == myUid then
						fireOnline(evRunwayShow, "POSE_APEX", { model = c.Rig })
					end
				end)
				local walkEnd = online.PhaseEndTime
				while Workspace:GetServerTimeNow() < walkEnd and countOnline() > 0 do
					if (c.Player ~= nil and (not c.Player.Parent or not onlinePlayers[c.Player])) or not c.Rig or not c.Rig.Parent then
						break
					end
					task.wait(0.35)
				end
				parkRigOffstage(c.Rig)
			end
			if countOnline() == 0 then break end

			-- 5. Честный подсчёт голосов + защита от троллей "всем 1★" + Active Voter Bonus
			local trollVoter: { [number]: boolean } = {}
			local voterBonuses: { [number]: number } = {}
			if #contestants >= 3 then
				for p, e in onlinePlayers do
					local gaveCount, allOne = 0, true
					for _, st in e.VotesGiven do gaveCount += 1; if st > 1 then allOne = false end end
					if gaveCount >= 2 and allOne then
						trollVoter[p.UserId] = true
						voterBonuses[p.UserId] = 0
					else
						voterBonuses[p.UserId] = math.min(gaveCount * 10, 80)
					end
				end
			else
				for p, e in onlinePlayers do
					local gaveCount = 0
					for _ in e.VotesGiven do gaveCount += 1 end
					voterBonuses[p.UserId] = math.min(gaveCount * 10, 80)
				end
			end

			for _, c in contestants do
				local wSum, wWeight, vCount = 0, 0, 0
				local rawV = online.Votes[c.UserId]
				if rawV then
					for voterUid, stars in rawV do
						local w = if trollVoter[voterUid] then 0.35 else 1.0
						wSum += stars * w; wWeight += w; vCount += 1
					end
				end
				local simV = online.SimVotes[c.UserId]
				if simV then
					for _, stars in simV do wSum += stars; wWeight += 1; vCount += 1 end
				end
				local avgStars = if vCount == 0 then math.clamp(c.BaseOverall / 20, 2.2, 4.9)
					elseif vCount < 4 then (wSum + 3.2) / (wWeight + 1.0)
					else wSum / wWeight
				c.AvgStars = avgStars; c.VoteCount = vCount
				local vBon = if c.Player then (voterBonuses[c.Player.UserId] or 0) else 0
				c.Result = ScoringRules.Evaluate(theme, c.EquippedMeta, {
					Cosmetics = c.Cosmetics, RankId = c.RankId, RankMult = c.RankMult, IsVIP = c.IsVIP, TwistId = online.TwistId,
					OnlineAvgStars = avgStars, OnlineVoteCount = vCount, VoterBonus = vBon,
				})
			end
			table.sort(contestants, function(a, b) return (a.Result.Overall or 0) > (b.Result.Overall or 0) end)

			-- 6. PODIUM (Топ-3 на сцене + бонусы + карточка итогов)
			online.State = "PODIUM"
			online.ActiveContestantUid = 0
			online.ActiveContestant = nil
			online.PhaseEndTime = Workspace:GetServerTimeNow() + PODIUM_SEC
			local podiumSummary = {}
			local podiumOffsets = {
				Vector3.new(70.0, 0.55, -16.8),
				Vector3.new(65.2, 0.20, -15.8),
				Vector3.new(74.8, 0.00, -15.8),
			}
			local baseY = runwayEnd.Position.Y + runwayEnd.Size.Y * 0.5
			for idx, c in contestants do
				c.Result.OnlinePlace = idx; c.Result.OnlineTotal = #contestants
				if idx <= 3 then
					table.insert(podiumSummary, { Name = c.Name, Stars = c.AvgStars, Overall = c.Result.Overall, Grade = c.Result.Grade })
					if c.Rig and c.Rig.Parent then
						local hum = c.Rig:FindFirstChildOfClass("Humanoid")
						local hrp = c.Rig:FindFirstChild("HumanoidRootPart")
						local hip = if hum then hum.HipHeight else 2.0
						local hh = if hrp and hrp:IsA("BasePart") then hrp.Size.Y * 0.5 else 1.0
						local po = podiumOffsets[idx]
						local pos = Vector3.new(po.X, baseY + po.Y + hip + hh, po.Z)
						c.Rig:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, -10)))
						setAuraEnabled(c.Rig, true)
					end
				else
					parkRigOffstage(c.Rig)
				end
			end
			online.LastPodium = podiumSummary
			emitPetals(140)
			broadcastOnlineSync({ Podium = podiumSummary })

			task.wait(4.0)
			if countOnline() == 0 then break end
			local POD_STITCH = { 250, 150, 100 }
			local POD_XP = { 150, 100, 75 }
			for idx, c in contestants do
				local p = c.Player
				if p and p.Parent and onlinePlayers[p] then
					local bonS = POD_STITCH[idx] or 0
					local bonX = POD_XP[idx] or 0
					local newStitch, grantedStitch = fnData:Invoke("AddStitch", p, (c.Result.RewardStitch or 100) + bonS, true)
					local newLvl, newXP, nextXP, leveledUp, grantedXP = fnData:Invoke("AddXP", p, (c.Result.RewardXP or 60) + bonX)
					fnData:Invoke("RecordShow", p, c.Result.Overall)
					if idx == 1 then fnData:Invoke("RecordWin", p) end
					pcall(function() fnWardrobe:Invoke("SaveCurrentAsLastOutfit", p) end)
					local s = getOrCreateSession(p)
					s.Phase = "RESULTS"
					evRunwayReveal:FireClient(p, {
						ModelRig = c.Rig, PoseId = c.Pose, Result = c.Result, JudgeScores = c.Result.JudgeScores or { 9, 9, 9 },
						GrantedStitch = grantedStitch or c.Result.RewardStitch, GrantedXP = grantedXP or c.Result.RewardXP,
						NewStitch = newStitch, Level = newLvl, XP = newXP, NextLevelXP = nextXP, LeveledUp = leveledUp == true,
						ThemeId = theme.Id, TwistId = online.TwistId, ThemeTitle = theme.Title, ThemeTitleRU = theme.TitleRU, Duration = 9.0,
					})
					syncPlayerState(p)
				end
			end
			local podEnd = online.PhaseEndTime
			while Workspace:GetServerTimeNow() < podEnd and countOnline() > 0 do task.wait(0.4) end
			for p in onlinePlayers do
				if p.Parent then pcall(function() fnWardrobe:Invoke("ClearModel", p) end) end
			end
			clearOnlineTemp()
		end
		clearOnlineTemp()
		online.State = "IDLE"
		online.Running = false
		online.ActiveContestantUid = 0
		online.ActiveContestant = nil
		setShowcaseVisible(true)
		broadcastLobbyCount()
	end)
end

evStartOnline.OnServerEvent:Connect(function(p: Player, action: any, arg1: any)
	local act = tostring(action or "")
	if act == "JOIN" then
		if countOnline() >= MAX_ONLINE then return end
		local s = getOrCreateSession(p)
		s.RoundToken += 1; s.IsOnline = true
		onlinePlayers[p] = { Player = p, Ready = false, ModelRig = nil, ThemeVote = nil, VotesGiven = {}, LastVoteTs = 0, LastReactTs = 0, EquippedMeta = {} }
		if online.State == "DRESSING" then
			s.ThemeIndex = online.ThemeIndex; s.TwistId = online.TwistId; s.Phase = "BACKSTAGE"
			s.PhaseEndTime = online.PhaseEndTime; s.TimeRemaining = math.max(0, math.ceil(online.PhaseEndTime - Workspace:GetServerTimeNow()))
			s.ModelRig = fnWardrobe:Invoke("BindFreshModel", p)
			if not p.Parent or not onlinePlayers[p] then return end
			onlinePlayers[p].ModelRig = s.ModelRig
			syncPlayerState(p); broadcastOnlineSync()
		elseif online.State == "RUNWAY_WALK" or online.State == "PODIUM" then
			s.Phase = "RUNWAY"; syncPlayerState(p); broadcastOnlineSync()
		elseif online.State == "INTERMISSION" then
			broadcastOnlineSync()
		else
			runOnlineLoop()
		end
	elseif act == "LEAVE" then
		onlinePlayers[p] = nil
		local s = getOrCreateSession(p); s.RoundToken += 1; s.IsOnline = false; s.Phase = "MENU"; s.TwistId = "NONE"
		if s.ModelRig and s.ModelRig.Parent then s.ModelRig:Destroy() end; s.ModelRig = nil
		pcall(function() fnWardrobe:Invoke("ClearModel", p) end)
		evOnlineSync:FireClient(p, { State = "IDLE", PlayerCount = countOnline(), MaxPlayers = MAX_ONLINE })
		if countOnline() == 0 then clearOnlineTemp(); setShowcaseVisible(true) end
		evRunwayShow:FireClient(p, "RESET", {})
		syncPlayerState(p); broadcastLobbyCount()
	elseif act == "VOTE_THEME" then
		local e = onlinePlayers[p]
		if e and online.State == "INTERMISSION" and type(arg1) == "string" then
			for _, tid in online.ThemeOptions do
				if tid == arg1 then e.ThemeVote = tid; broadcastOnlineSync(); break end
			end
		end
	elseif act == "SKIP_INTERMISSION" then
		if onlinePlayers[p] and online.State == "INTERMISSION" and countOnline() <= 1 then
			online.SkipIntermission = true
		end
	elseif act == "READY_EARLY" then
		local e = onlinePlayers[p]
		if e and online.State == "DRESSING" then
			e.Ready = true
			fnWardrobe:Invoke("SetLocked", p, true)
			broadcastOnlineSync()
		end
	end
end)

evCastVote.OnServerEvent:Connect(function(voter: Player, targetUid: any, rawStars: any)
	local e = onlinePlayers[voter]
	if not e or online.State ~= "RUNWAY_WALK" then return end
	local tUid = tonumber(targetUid)
	if not tUid or tUid == voter.UserId or tUid ~= online.ActiveContestantUid then return end
	if os.clock() - e.LastVoteTs < 0.4 then return end
	e.LastVoteTs = os.clock()
	local stars = math.clamp(math.floor(tonumber(rawStars) or 3), 1, 5)
	online.Votes[tUid] = online.Votes[tUid] or {}
	online.Votes[tUid][voter.UserId] = stars
	e.VotesGiven[tUid] = stars
end)

evReaction.OnServerEvent:Connect(function(p: Player, kind: any)
	local k = tostring(kind or "")
	if k ~= "FIRE" and k ~= "FLASH" and k ~= "BRAVO" then return end
	local e = onlinePlayers[p]
	if e then
		if os.clock() - e.LastReactTs < 1.5 then return end
		e.LastReactTs = os.clock()
	else
		local now = os.clock()
		if now - (soloReactTs[p] or 0) < 1.5 then return end
		soloReactTs[p] = now
	end
	if k == "FIRE" or k == "BRAVO" then emitPetals(18) end
	if onlinePlayers[p] then
		fireOnline(evReaction, p.DisplayName, k)
	else
		evReaction:FireClient(p, p.DisplayName, k)
	end
end)

evSubmitQTE.OnServerEvent:Connect(function(p: Player, hits: any, overdrive: any)
	local s = sessions[p]
	if not s or s.Phase ~= "RUNWAY" or s.IsOnline or s.QteSubmitted then return end
	s.QteSubmitted = true
	s.QteHits = math.clamp(math.floor(tonumber(hits) or 0), 0, 3)
	s.QteOverdrive = (overdrive == true)
end)

evStartSession.OnServerEvent:Connect(function(p)
	if onlinePlayers[p] then
		onlinePlayers[p] = nil
		evOnlineSync:FireClient(p, { State = "IDLE", PlayerCount = countOnline(), MaxPlayers = MAX_ONLINE })
		broadcastLobbyCount()
	end
	local s = getOrCreateSession(p)
	if s.Phase ~= "BACKSTAGE" or s.IsOnline then startBackstageRound(p, false) end
end)
evReturnMenu.OnServerEvent:Connect(function(p)
	local wasOnline = onlinePlayers[p] ~= nil
	if wasOnline then onlinePlayers[p] = nil end
	local s = sessions[p]; if not s then return end
	s.RoundToken += 1; s.IsOnline = false; s.Phase = "MENU"; s.TwistId = "NONE"
	if s.ModelRig and s.ModelRig.Parent then s.ModelRig:Destroy() end
	s.ModelRig = nil
	pcall(function() fnWardrobe:Invoke("ClearModel", p) end)
	if wasOnline then
		evOnlineSync:FireClient(p, { State = "IDLE", PlayerCount = countOnline(), MaxPlayers = MAX_ONLINE })
		if countOnline() == 0 then clearOnlineTemp(); setShowcaseVisible(true) end
		broadcastLobbyCount()
	elseif countOnline() == 0 then
		setShowcaseVisible(true)
	end
	evRunwayShow:FireClient(p, "RESET", {})
	syncPlayerState(p)
end)
evSubmitLook.OnServerEvent:Connect(function(p)
	local e = onlinePlayers[p]
	if e and online.State == "DRESSING" then
		e.Ready = true; fnWardrobe:Invoke("SetLocked", p, true); broadcastOnlineSync(); return
	end
	local s = sessions[p]; if s and s.Phase == "BACKSTAGE" then runRunwayReveal(p, s) end
end)
evNextRound.OnServerEvent:Connect(function(p)
	if onlinePlayers[p] then return end
	local s = sessions[p]; if s and s.Phase == "RESULTS" then startBackstageRound(p, true) end
end)

local function onPlayerJoin(p: Player)
	getOrCreateSession(p)
	task.wait(0.5)
	if p.Parent then
		syncPlayerState(p); broadcastLobbyCount()
		local lb = fnData:Invoke("GetLeaderboard", p, "Wins")
		if type(lb) == "table" then updateHallOfFameBoard(lb) end
	end
end

fnGetLB.OnServerInvoke = function(p: Player, sortBy: any)
	local sb = if tostring(sortBy) == "Level" then "Level" else "Wins"
	local lb = fnData:Invoke("GetLeaderboard", p, sb) or {}
	if sb == "Wins" then updateHallOfFameBoard(lb) end
	return lb
end

evSetMenuMode.OnServerEvent:Connect(function(p: Player, mode: any)
	local m = fnData:Invoke("SetMenuMode", p, tostring(mode or "RANDOM"))
	local rig = getShowcaseRig()
	if rig then
		local snap = if m == "LAST" then fnData:Invoke("GetLastOutfit", p) else nil
		pcall(function() fnWardrobe:Invoke("ApplySnapshotToModel", p, rig, snap) end)
	end
	syncPlayerState(p)
end)
Players.PlayerAdded:Connect(onPlayerJoin)
for _, p in Players:GetPlayers() do task.spawn(onPlayerJoin, p) end
Players.PlayerRemoving:Connect(function(p)
	soloReactTs[p] = nil
	if onlinePlayers[p] then onlinePlayers[p] = nil; broadcastLobbyCount() end
	local s = sessions[p]; if s and s.ModelRig and s.ModelRig.Parent then s.ModelRig:Destroy() end; sessions[p] = nil
end)

local fnRound = bus:FindFirstChild("RoundManager") or Instance.new("BindableFunction", bus)
fnRound.Name = "RoundManager"
(fnRound :: BindableFunction).OnInvoke = function(action: string, player: Player, arg1: any)
	if action == "SyncPlayerState" then syncPlayerState(player); return true
	elseif action == "UpdateModelRef" then
		local s = sessions[player]; if s then s.ModelRig = arg1 :: Model? end
		local e = onlinePlayers[player]; if e then e.ModelRig = arg1 :: Model? end
		return true
	elseif action == "ApplyBoost" then
		local s = sessions[player]; if not s or s.Phase ~= "BACKSTAGE" or s.IsOnline then return false end
		if arg1 == "extra_time_30s" then s.TimeRemaining += 30; s.PhaseEndTime += 30; syncPlayerState(player); return true
		elseif arg1 == "theme_reroll" then local n = math.random(1, #GameConfig.Themes); if n == s.ThemeIndex then n = (n % #GameConfig.Themes) + 1 end; s.ThemeIndex = n; syncPlayerState(player); return true end
	end
	return false
end

