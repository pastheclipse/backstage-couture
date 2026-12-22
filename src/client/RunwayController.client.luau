--!strict
local Players, RS, TS = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local plr = Players.LocalPlayer
local pGui = plr:WaitForChild("PlayerGui")
local GC = require(RS:WaitForChild("Modules"):WaitForChild("GameConfig"))
local P, Rem = GC.Palette, RS:WaitForChild("Remotes")
local evState, evReveal = Rem:WaitForChild("StateSync") :: RemoteEvent, Rem:WaitForChild("RunwayReveal") :: RemoteEvent
local evNext, evMenu = Rem:WaitForChild("NextRoundRequest") :: RemoteEvent, Rem:WaitForChild("ReturnToMenu") :: RemoteEvent
local evSubmitQTE = Rem:WaitForChild("SubmitRunwayQTE") :: RemoteEvent
local sMod, sCam, sRun = GC.GetClientSignal("Studio_ModelChanged"), GC.GetClientSignal("Camera_Mode"), GC.GetClientSignal("Camera_RunwayStart")
local sPho = GC.GetClientSignal("Camera_PhotoMode")
local sStu, sMen, sRew = GC.GetClientSignal("UI_SetStudioVisible"), GC.GetClientSignal("UI_SetMenuVisible"), GC.GetClientSignal("UI_OpenRewards")
local sLng, sFad = GC.GetClientSignal("Settings_LangChanged"), GC.GetClientSignal("Transition_Fade")
local sMus = GC.GetClientSignal("Settings_MusicChanged")
local sSet = GC.GetClientSignal("Settings_Updated")

local function tw(o: Instance, d: number, g: {[string]: any}) local t = TS:Create(o, TweenInfo.new(d, Enum.EasingStyle.Quad), g); t:Play(); return t end

local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
type MusicZone = "MENU" | "STUDIO" | "RUNWAY"

local AUD = GC.AudioDefaults or {
	MusicVol = 0.35, SfxVol = 0.50, TrackMode = "AUTO", TrackIndex = 0,
	CrossfadeSec = 1.2, LoadTimeoutSec = 1.5,
	MaxBGM = { MENU = 0.16, STUDIO = 0.18, RUNWAY = 0.24 },
	MaxSFX = { Shutter = 0.28, Applause = 0.26, Sting = 0.22, Tick = 0.12 },
}
local CROSSFADE_SEC: number = AUD.CrossfadeSec or 1.2
local LOAD_TIMEOUT_SEC: number = AUD.LoadTimeoutSec or 1.5
local MAX_BGM: { [MusicZone]: number } = {
	MENU = (AUD.MaxBGM and AUD.MaxBGM.MENU) or 0.16,
	STUDIO = (AUD.MaxBGM and AUD.MaxBGM.STUDIO) or 0.18,
	RUNWAY = (AUD.MaxBGM and AUD.MaxBGM.RUNWAY) or 0.24,
}
local MAX_SFX_SHUTTER: number = (AUD.MaxSFX and AUD.MaxSFX.Shutter) or 0.28
local MAX_SFX_APPLAUSE: number = (AUD.MaxSFX and AUD.MaxSFX.Applause) or 0.26
local MAX_SFX_STING: number = (AUD.MaxSFX and AUD.MaxSFX.Sting) or 0.22
local MAX_SFX_TICK: number = (AUD.MaxSFX and AUD.MaxSFX.Tick) or 0.12

local ZONES: { MusicZone } = { "MENU", "STUDIO", "RUNWAY" }
local PLAYLISTS: { [MusicZone]: { any } } = {
	MENU = (GC.Soundtracks and GC.Soundtracks.MENU) or {},
	STUDIO = (GC.Soundtracks and GC.Soundtracks.STUDIO) or {},
	RUNWAY = (GC.Soundtracks and GC.Soundtracks.RUNWAY) or GC.RunwayTracks or {},
}
local FLAGSHIP_FALLBACK_ID = "rbxassetid://86891717418609"

local oldAF = SoundService:FindFirstChild("BackstageAudio"); if oldAF then oldAF:Destroy() end
local audioF = Instance.new("Folder"); audioF.Name = "BackstageAudio"; audioF.Parent = SoundService
local function mkSnd(nm: string, id: string, loop: boolean, vol: number): Sound
	local s = Instance.new("Sound"); s.Name = nm; s.SoundId = id; s.Looped = loop; s.Volume = vol; s.Parent = audioF; return s
end
local decks: { [MusicZone]: Sound } = {
	MENU = mkSnd("BGMMenu", "", false, 0),
	STUDIO = mkSnd("BGMStudio", "", false, 0),
	RUNWAY = mkSnd("BGMRunway", "", false, 0),
}
local portalEQ = Instance.new("EqualizerSoundEffect"); portalEQ.Name = "PortalFilter"; portalEQ.LowGain = 3; portalEQ.MidGain = -20; portalEQ.HighGain = -32; portalEQ.Parent = decks.RUNWAY
local runwayRev = Instance.new("ReverbSoundEffect"); runwayRev.Name = "PortalReverb"; runwayRev.DecayTime = 1.5; runwayRev.WetLevel = -8; runwayRev.DryLevel = 0; runwayRev.Parent = decks.RUNWAY
local sfxShutter = mkSnd("Shutter", tostring(GC.Assets.SfxCameraShutter or ""), false, 0)
local sfxApplause = mkSnd("Applause", tostring(GC.Assets.SfxApplause or ""), true, 0)
local sfxSting = mkSnd("Sting", tostring(GC.Assets.SfxSting or ""), false, 0)
local sfxTick = mkSnd("CountdownTick", tostring(GC.Assets.SfxSting or ""), false, 0)

local musicEnabled = true
local curMusicMode: MusicZone = "MENU"
local musicVol: number = AUD.MusicVol or 0.35
local sfxVol: number = AUD.SfxVol or 0.50
local curMasterVol, targetDuckMult, curDuckMult, duckToken, curBPM = 0, 1.0, 1.0, 0, 132
local trackMode: string = AUD.TrackMode or "AUTO"
local lockedRunwayIndex: number = AUD.TrackIndex or 0
local activeVenueId = "TOKYO"
local firstRunwayPlayed, runwayNeedsFreshTrack = false, true

local fadeAlpha: { [MusicZone]: number } = { MENU = 0, STUDIO = 0, RUNWAY = 0 }
local trackFadeIn: { [MusicZone]: number } = { MENU = 1, STUDIO = 1, RUNWAY = 1 }
local trackGain: { [MusicZone]: number } = { MENU = 1, STUDIO = 1, RUNWAY = 1 }
local playGen: { [MusicZone]: number } = { MENU = 0, STUDIO = 0, RUNWAY = 0 }
local curTrack: { [MusicZone]: any? } = { MENU = nil, STUDIO = nil, RUNWAY = nil }
local lastTrackId: { [MusicZone]: string } = { MENU = "", STUDIO = "", RUNWAY = "" }
local shuffleBags: { [MusicZone]: { number } } = { MENU = {}, STUDIO = {}, RUNWAY = {} }
local failedSoundIds: { [string]: boolean } = {}
local zoneStartedAt: { [MusicZone]: number } = { MENU = 0, STUDIO = 0, RUNWAY = 0 }

local function isValidSoundId(id: any): boolean
	return type(id) == "string" and string.sub(id, 1, 13) == "rbxassetid://" and #id > 13 and not failedSoundIds[id]
end
local function refillBag(zone: MusicZone)
	local list = PLAYLISTS[zone]; local bag: { number } = {}
	for i = 1, #list do if isValidSoundId(list[i].SoundId) then table.insert(bag, i) end end
	for i = #bag, 2, -1 do local j = math.random(1, i); bag[i], bag[j] = bag[j], bag[i] end
	if #bag > 1 and list[bag[#bag]] and list[bag[#bag]].Id == lastTrackId[zone] then bag[1], bag[#bag] = bag[#bag], bag[1] end
	shuffleBags[zone] = bag
end
local function trackMatchesVenue(tr: any, venueId: string): boolean
	if type(tr.Venues) ~= "table" then return false end
	for _, v in tr.Venues do if v == venueId then return true end end
	return false
end
local function pickNextTrack(zone: MusicZone): any?
	local list = PLAYLISTS[zone]; if #list == 0 then return nil end
	if zone == "RUNWAY" and trackMode == "LOCKED" and lockedRunwayIndex >= 1 and lockedRunwayIndex <= #list then
		local locked = list[lockedRunwayIndex]; if locked and isValidSoundId(locked.SoundId) then return locked end
	end
	if zone == "RUNWAY" and trackMode == "AUTO" and not firstRunwayPlayed then
		firstRunwayPlayed = true
		for _, tr in list do if tr.Flagship and isValidSoundId(tr.SoundId) then return tr end end
	end
	if zone == "RUNWAY" and trackMode == "AUTO" and #activeVenueId > 0 then
		local vp: { any } = {}
		for _, tr in list do if isValidSoundId(tr.SoundId) and tr.Id ~= lastTrackId.RUNWAY and trackMatchesVenue(tr, activeVenueId) then table.insert(vp, tr) end end
		if #vp > 0 then return vp[math.random(1, #vp)] end
	end
	local bag = shuffleBags[zone]
	while #bag > 0 do local idx = table.remove(bag) :: number; local tr = list[idx]; if tr and isValidSoundId(tr.SoundId) then return tr end end
	refillBag(zone); bag = shuffleBags[zone]
	if #bag > 0 then return list[table.remove(bag) :: number] end
	return nil
end
local function applyBPMFromTrack(tr: any?)
	if not tr then return end
	local bpm = tonumber(tr.BPM) or 132
	if bpm ~= curBPM then curBPM = bpm; GC.GetClientSignal("Audio_BPM"):Fire(curBPM) end
end
local startZoneTrack: (zone: MusicZone, forcedTrack: any?, attempt: number?) -> ()
startZoneTrack = function(zone: MusicZone, forcedTrack: any?, attempt: number?)
	local tries = attempt or 1; local list = PLAYLISTS[zone]; local deck = decks[zone]
	playGen[zone] += 1; local gen = playGen[zone]
	local tr = forcedTrack or pickNextTrack(zone)
	if not tr or not isValidSoundId(tr.SoundId) then
		if zone == "RUNWAY" and not failedSoundIds[FLAGSHIP_FALLBACK_ID] then tr = { Id = "FALLBACK", SoundId = FLAGSHIP_FALLBACK_ID, BPM = 132, Gain = 0.92 }
		else deck:Stop(); curTrack[zone] = nil; return end
	end
	curTrack[zone] = tr; lastTrackId[zone] = tostring(tr.Id or tr.SoundId)
	trackGain[zone] = tonumber(tr.Gain) or 1.0; trackFadeIn[zone] = 0; zoneStartedAt[zone] = os.clock()
	local vc = 0; for _, it in list do if isValidSoundId(it.SoundId) then vc += 1 end end
	deck.Looped = (zone == "RUNWAY" and trackMode == "LOCKED") or (vc <= 1)
	if deck.SoundId ~= tr.SoundId then deck:Stop(); deck.SoundId = tr.SoundId end
	deck.TimePosition = 0; deck:Play()
	if zone == "RUNWAY" then applyBPMFromTrack(tr) end
	task.spawn(function()
		local dl = os.clock() + LOAD_TIMEOUT_SEC
		while os.clock() < dl do
			if playGen[zone] ~= gen then return end
			if deck.IsLoaded and deck.TimeLength > 0 then return end
			task.wait(0.15)
		end
		if playGen[zone] ~= gen then return end
		if not deck.IsLoaded or deck.TimeLength <= 0 then
			failedSoundIds[tr.SoundId] = true
			if tries < math.max(#list, 1) then startZoneTrack(zone, nil, tries + 1) else deck:Stop() end
		end
	end)
end
for _, z in ZONES do
	local zone = z
	decks[zone].Ended:Connect(function()
		if curMusicMode == zone and not decks[zone].Looped then startZoneTrack(zone, nil, 1) end
	end)
end
task.spawn(function()
	local pre: { Instance } = {}
	for _, z in ZONES do local f = PLAYLISTS[z][1]; if f and isValidSoundId(f.SoundId) then local p = Instance.new("Sound"); p.SoundId = f.SoundId; table.insert(pre, p) end end
	if #pre > 0 then pcall(function() ContentProvider:PreloadAsync(pre) end); for _, p in pre do p:Destroy() end end
end)
local function duckMusic(dur: number)
	duckToken += 1; local myTok = duckToken; targetDuckMult = 0.48
	task.delay(dur, function() if duckToken == myTok then targetDuckMult = 1.0 end end)
end
local function prepareRoundVenue(themeId: string?, twistId: string?)
	local vn = GC.GetVenueForTheme(themeId, twistId)
	activeVenueId = if vn and type(vn.Id) == "string" then vn.Id else "TOKYO"
	runwayNeedsFreshTrack = true
	if curTrack.STUDIO and (os.clock() - zoneStartedAt.STUDIO) > 45 then curTrack.STUDIO = nil end
end
local function setMusicMode(mode: string)
	local targetZone: MusicZone = if mode == "RUNWAY" then "RUNWAY" elseif mode == "STUDIO" then "STUDIO" else "MENU"
	local prevZone = curMusicMode; curMusicMode = targetZone; local deck = decks[targetZone]
	if targetZone == "RUNWAY" then
		if runwayNeedsFreshTrack or not curTrack.RUNWAY or not deck.IsPlaying then
			runwayNeedsFreshTrack = false
			portalEQ.LowGain = 3; portalEQ.MidGain = -20; portalEQ.HighGain = -32; runwayRev.WetLevel = -8; runwayRev.DecayTime = 1.5
			startZoneTrack("RUNWAY", nil, 1)
		end
		TS:Create(portalEQ, TweenInfo.new(0.85, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { LowGain = 0, MidGain = 0, HighGain = 0 }):Play()
		TS:Create(runwayRev, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { WetLevel = -24, DecayTime = 0.8 }):Play()
	else
		if prevZone == "RUNWAY" then
			TS:Create(portalEQ, TweenInfo.new(0.80, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { LowGain = 3, MidGain = -20, HighGain = -32 }):Play()
			TS:Create(runwayRev, TweenInfo.new(0.80), { WetLevel = -8, DecayTime = 1.5 }):Play()
		end
		if not curTrack[targetZone] or not isValidSoundId(deck.SoundId) then startZoneTrack(targetZone, nil, 1)
		elseif not deck.IsPlaying then trackFadeIn[targetZone] = 0; deck:Resume() end
	end
end
RunService.Heartbeat:Connect(function(dt: number)
	local step = math.min(dt, 0.1)
	local mt = if musicEnabled then musicVol else 0
	curMasterVol += (mt - curMasterVol) * (1 - math.exp(-step * 12))
	local dr = if targetDuckMult < curDuckMult then 14 else 3.5
	curDuckMult += (targetDuckMult - curDuckMult) * (1 - math.exp(-step * dr))
	for _, z in ZONES do
		local deck = decks[z]
		fadeAlpha[z] = if z == curMusicMode then math.min(1, fadeAlpha[z] + step / CROSSFADE_SEC) else math.max(0, fadeAlpha[z] - step / CROSSFADE_SEC)
		if trackFadeIn[z] < 1 then trackFadeIn[z] = math.min(1, trackFadeIn[z] + step / 0.35) end
		local ep = math.sin(fadeAlpha[z] * math.pi * 0.5)
		deck.Volume = MAX_BGM[z] * trackGain[z] * ep * trackFadeIn[z] * curMasterVol * (if z == "RUNWAY" then curDuckMult else 1.0)
		if z ~= curMusicMode and fadeAlpha[z] <= 0.001 and deck.IsPlaying then
			if z == "RUNWAY" then deck:Stop() else deck:Pause() end
		end
	end
end)
local function playShutterVolley(count: number)
	if not musicEnabled or sfxVol <= 0.01 or #sfxShutter.SoundId <= 13 then return end
	for i = 1, count do
		task.delay((i - 1) * 0.09, function()
			if not musicEnabled or sfxVol <= 0.01 then return end
			sfxShutter.PlaybackSpeed = 0.92 + math.random() * 0.20; sfxShutter.Volume = MAX_SFX_SHUTTER * sfxVol * 0.85; sfxShutter:Play()
		end)
	end
end
local function playApplauseSwell()
	if not musicEnabled or sfxVol <= 0.01 or #sfxApplause.SoundId <= 13 then return end
	duckMusic(2.6); if not sfxApplause.IsPlaying then sfxApplause:Play() end
	sfxApplause.Volume = 0; tw(sfxApplause, 0.4, { Volume = MAX_SFX_APPLAUSE * sfxVol })
	task.delay(3.2, function() tw(sfxApplause, 1.0, { Volume = 0 }) end)
end
local function playChime(pitch: number)
	if not musicEnabled or sfxVol <= 0.01 or #sfxTick.SoundId <= 13 then return end
	sfxTick.PlaybackSpeed = pitch; sfxTick.Volume = MAX_SFX_TICK * sfxVol; sfxTick:Play()
end
GC.GetClientSignal("Audio_Tick").Event:Connect(function(urgent: boolean?) playChime(if urgent then 1.38 else 0.85) end)
sMus.Event:Connect(function(on: boolean) musicEnabled = on; if not on then tw(sfxApplause, 0.2, { Volume = 0 }) end end)
sSet.Event:Connect(function(cfg: any)
	if type(cfg) ~= "table" then return end
	if type(cfg.MusicVol) == "number" then musicVol = math.clamp(cfg.MusicVol, 0, 1) end
	if type(cfg.SfxVol) == "number" then sfxVol = math.clamp(cfg.SfxVol, 0, 1) end
	local rList = PLAYLISTS.RUNWAY
	local rMode = if type(cfg.TrackMode) == "string" then cfg.TrackMode else nil
	local rIdx = if type(cfg.TrackIndex) == "number" then math.floor(cfg.TrackIndex) else nil
	local nMode, nIdx = trackMode, lockedRunwayIndex
	if rMode == "AUTO" or rIdx == 0 then nMode = "AUTO"; nIdx = 0
	elseif rIdx and rIdx >= 1 and rIdx <= #rList then nMode = "LOCKED"; nIdx = rIdx end
	local changed = (nMode ~= trackMode) or (nIdx ~= lockedRunwayIndex)
	trackMode = nMode; lockedRunwayIndex = nIdx
	if changed then
		if trackMode == "LOCKED" then
			local tr = rList[lockedRunwayIndex]
			if tr then applyBPMFromTrack(tr); runwayNeedsFreshTrack = false; if curMusicMode == "RUNWAY" then startZoneTrack("RUNWAY", tr, 1) else curTrack.RUNWAY = nil end end
		else
			runwayNeedsFreshTrack = true; if curMusicMode == "RUNWAY" then decks.RUNWAY.Looped = false; startZoneTrack("RUNWAY", nil, 1) end
		end
	end
	if sfxVol <= 0.01 then tw(sfxApplause, 0.12, { Volume = 0 }) end
end)
task.delay(0.4, function() setMusicMode("MENU") end)

local FM, FN, XC, XR = Enum.Font.Montserrat, Enum.Font.Nunito, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local u2, uo, us, v2 = UDim2.new, UDim2.fromOffset, UDim2.fromScale, Vector2.new
local lang, curPh, lastRig, lastSt, lastRev, voteUid, lastReact = "RU", "", nil :: Model?, nil :: any, nil :: any, 0, 0
local voteEndTime, voteName, hasVotedCur, lastVoteSec = 0, "", false, -1
local inPhotoMode, activeCoverId = false, "VOGUE_DARK"

local old = pGui:FindFirstChild("RunwayResultsUI"); if old then old:Destroy() end
local gui = Instance.new("ScreenGui"); gui.Name = "RunwayResultsUI"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.DisplayOrder = 35; gui.Parent = pGui

local function crn(p: Instance, r: number) Instance.new("UICorner", p).CornerRadius = UDim.new(0, r) end
local function stk(p: Instance, c: Color3, th: number): UIStroke
	local s = Instance.new("UIStroke", p); s.Color = c; s.Thickness = th; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; return s
end
local function lay(p: Instance, pad: number, h: boolean?, ctr: boolean?)
	local l = Instance.new("UIListLayout", p); l.Padding = UDim.new(0, pad); l.SortOrder = Enum.SortOrder.LayoutOrder
	if h then l.FillDirection = Enum.FillDirection.Horizontal end; if ctr then l.HorizontalAlignment = Enum.HorizontalAlignment.Center end
end
local function F(p: Instance, sz: UDim2, bg: Color3, tr: number?, lo: number?, r: number?, bc: Color3?, bt: number?): Frame
	local f = Instance.new("Frame", p); f.Size = sz; f.BackgroundColor3 = bg; f.BackgroundTransparency = tr or 0; f.BorderSizePixel = 0
	if lo then f.LayoutOrder = lo end; if r then crn(f, r) end; if bc then stk(f, bc, bt or 1) end; return f
end
local function L(p: Instance, sz: UDim2, pos: UDim2, ft: Enum.Font, ts: number, c: Color3, xa: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel", p); l.Size = sz; l.Position = pos; l.BackgroundTransparency = 1
	l.Font = ft; l.TextSize = ts; l.TextColor3 = c; l.TextXAlignment = xa or Enum.TextXAlignment.Left; l.Text = ""; return l
end
local function B(p: Instance, sz: UDim2, bg: Color3, tc: Color3, bc: Color3, ts: number): TextButton
	local b = Instance.new("TextButton", p); b.Size = sz; b.BackgroundColor3 = bg; b.TextColor3 = tc
	b.Font = FM; b.TextSize = ts; b.BorderSizePixel = 0; crn(b, 6); stk(b, bc, 1.3); return b
end
local function pill(par: Instance, bg: Color3, tc: Color3, bc: Color3, ts: number): TextLabel
	local l = Instance.new("TextLabel", par); l.Size = uo(0,22); l.AutomaticSize = Enum.AutomaticSize.X
	l.BackgroundColor3 = bg; l.Font = FM; l.TextSize = ts; l.TextColor3 = tc
	local pd = Instance.new("UIPadding", l); pd.PaddingLeft = UDim.new(0,8); pd.PaddingRight = UDim.new(0,8); crn(l, 5); stk(l, bc, 1); return l
end

local curt = F(gui, us(1,1), P.Ink, 1); curt.Active = false; curt.ZIndex = 95
local function fade(h: number?, mid: (() -> ())?)
	tw(curt, 0.28, {BackgroundTransparency=0}).Completed:Wait(); if mid then mid() end; if h and h>0 then task.wait(h) end; tw(curt, 0.4, {BackgroundTransparency=1})
end
sFad.Event:Connect(function(h: number?) task.spawn(fade, h or 0.16, nil) end)

local flsh = F(gui, us(1,1), P.OffWhite, 1); flsh.Active = false; flsh.ZIndex = 20
local function flash()
	flsh.BackgroundTransparency = 0.45; tw(flsh, 0.32, {BackgroundTransparency=1})
	if musicEnabled and sfxVol > 0.01 and #sfxShutter.SoundId > 13 then
		sfxShutter.Volume = MAX_SFX_SHUTTER * sfxVol; sfxShutter:Play()
	end
end

local tBan = F(gui, u2(1,0,0,120), P.Ink, 0.08, nil, nil, P.HotBerry, 2); tBan.Position = us(0.5,0.5); tBan.AnchorPoint = v2(0.5,0.5); tBan.Visible = false; tBan.ZIndex = 70
local tbI, tbT, tbS = L(tBan,u2(1,0,0,18),uo(0,14),FM,11,P.HotBerry,XC), L(tBan,u2(1,0,0,42),uo(0,36),FM,30,P.OffWhite,XC), L(tBan,u2(1,0,0,22),uo(0,82),FN,13,P.LavenderGrey,XC)
local function showTheme(tid: string, twistId: string?)
	local th, ru = GC.GetThemeById(tid), lang=="RU"
	local vn = GC.GetVenueForTheme(tid, twistId)
	local vnTxt = if vn then (if ru then vn.NameRU else vn.NameEN) else ""
	local twObj = GC.GetTwistById(twistId)
	if twObj and twObj.Id ~= "NONE" then
		tbI.Text = "★ " .. (if ru then twObj.RU else twObj.EN) .. (if #vnTxt > 0 then ("  ·  " .. vnTxt) else "") .. "  ·  " .. (if ru then twObj.DescRU else twObj.DescEN)
		tbI.TextColor3 = twObj.Color
	else
		tbI.Text = (if ru then "ТЕМА ПОКАЗА" else "SHOW THEME") .. (if #vnTxt > 0 then ("  ·  " .. vnTxt) else "")
		tbI.TextColor3 = P.HotBerry
	end
	tbT.Text = if ru then th.TitleRU else th.Title; tbS.Text = if ru then th.HintRU else th.HintEN
	if musicEnabled and sfxVol > 0.01 and #sfxSting.SoundId > 13 then
		sfxSting.Volume = MAX_SFX_STING * sfxVol; sfxSting:Play()
	end
	tBan.Visible = true; tBan.BackgroundTransparency = 0.9; tw(tBan, 0.3, {BackgroundTransparency=0.08})
	task.delay(2.2, function() tw(tBan, 0.35, {BackgroundTransparency=1}).Completed:Wait(); tBan.Visible = false end)
end

local hToast = F(gui, uo(420,36), P.Ink, 0.06, nil, 8, P.Gold, 1.6); hToast.AnchorPoint = v2(0.5,0); hToast.Position = u2(0.5,0,0,66); hToast.Visible = false; hToast.ZIndex = 78
local hLbl = L(hToast, u2(1,-16,1,0), uo(8,0), FM, 12, P.Gold, XC)
local hypeToastUntil = 0

-- Phase 3: Photo-Apex Rhythm QTE Ring + Audience Hype Meter + Judge Live Comment
local qteActive, qteHits, qteTotal, qteBonus = false, 0, 3, 0
local qteBtn = B(gui, uo(170,56), P.Ink, P.Gold, P.Gold, 12); qteBtn.AnchorPoint = v2(0.5,1); qteBtn.Position = u2(0.5,0,1,-128); qteBtn.Visible = false; qteBtn.ZIndex = 68
local qteFill = F(qteBtn, us(0,0), P.HotBerry, 0.35, nil, 6); qteFill.AnchorPoint = v2(0.5,0.5); qteFill.Position = us(0.5,0.5); qteFill.ZIndex = 67
local qteLbl = L(qteBtn, us(1,1), u2(), FM, 12, P.OffWhite, XC); qteLbl.ZIndex = 69

local hypeVal = 0
local hypeBar = F(gui, uo(260,22), P.Ink, 0.12, nil, 11, P.HotBerry, 1); hypeBar.AnchorPoint = v2(0.5,0); hypeBar.Position = u2(0.5,0,0,108); hypeBar.Visible = false; hypeBar.ZIndex = 58
local hypeFill = F(hypeBar, us(0.05,1), P.HotBerry, 0, nil, 11)
local hypeTxt = L(hypeBar, us(1,1), u2(), FM, 9, P.OffWhite, XC); hypeTxt.ZIndex = 59
local function addHype(amt: number)
	hypeVal = math.clamp(hypeVal + amt, 0, 100)
	hypeFill.Size = us(math.max(0.04, hypeVal / 100), 1)
	hypeFill.BackgroundColor3 = if hypeVal >= 100 then P.Gold elseif hypeVal >= 60 then P.HotBerry else Color3.fromHex("#64D2FF")
	hypeTxt.Text = string.format(if lang=="RU" then "ХАЙП ЗАЛА  ·  %d%%" else "AUDIENCE HYPE  ·  %d%%", math.floor(hypeVal))
	if hypeVal >= 100 then
		hLbl.Text = if lang=="RU" then "★ OVERDRIVE 100%! +15% STITCH!" else "★ OVERDRIVE 100%! +15% STITCH!"
		hToast.Visible = true; playApplauseSwell()
		task.delay(2.4, function() if hToast.Visible then hToast.Visible = false end end)
	end
end

local function startPhotoApexQTE()
	qteActive = true; qteHits = 0; qteBonus = 0
	qteBtn.Visible = true; hypeBar.Visible = true
	qteLbl.Text = if lang=="RU" then "ТАПНИ [ПОЗА 1/3] ★" else "TAP [POSE 1/3] ★"
	qteFill.Size = us(0.15, 0.15); tw(qteFill, 60 / math.max(curBPM, 90) * 2, { Size = us(1, 1) })
	task.delay(2.3, function()
		if qteActive then
			qteActive = false; qteBtn.Visible = false
			evSubmitQTE:FireServer(qteHits, hypeVal >= 100)
			if qteHits > 0 then
				qteBonus = qteHits * 3
				hLbl.Text = string.format("★ PHOTO-APEX %d/%d  (+%d%% HYPE)", qteHits, qteTotal, qteHits * 20)
				hToast.Visible = true; playShutterVolley(4)
				task.delay(2.0, function() if hToast.Visible then hToast.Visible = false end end)
			end
		end
	end)
end
qteBtn.Activated:Connect(function()
	if not qteActive then return end
	qteHits = math.min(qteTotal, qteHits + 1)
	addHype(22); flash(); playChime(1.0 + qteHits * 0.18)
	if qteHits >= qteTotal then
		qteActive = false; qteBtn.Visible = false; qteBonus = 8
		evSubmitQTE:FireServer(qteHits, hypeVal >= 100)
		hLbl.Text = if lang=="RU" then "★ PERFECT APEX 3/3! +8 СЦЕНА" else "★ PERFECT APEX 3/3! +8 PRESENCE"
		hToast.Visible = true; playShutterVolley(5); playApplauseSwell()
		task.delay(2.2, function() if hToast.Visible then hToast.Visible = false end end)
	else
		qteLbl.Text = string.format(if lang=="RU" then "ТАПНИ [ПОЗА %d/3] ★" else "TAP [POSE %d/3] ★", qteHits + 1)
		qteFill.Size = us(0.15, 0.15); tw(qteFill, 60 / math.max(curBPM, 90) * 2, { Size = us(1, 1) })
	end
end)
game:GetService("UserInputService").InputBegan:Connect(function(inp, gp)
	if not gp and qteActive and inp.KeyCode == Enum.KeyCode.Space then
		qteBtn:Activate()
	end
end)

local modal = F(gui, us(1,1), P.Ink, 0.38); modal.Visible = false; modal.ZIndex = 50
local card = F(modal, u2(0.50,0,0.78,0), P.Charcoal, 0, nil, 6, P.DustyPlum, 1.4); card.Position = us(0.5,0.5); card.AnchorPoint = v2(0.5,0.5); card.ClipsDescendants = true
local lim = Instance.new("UISizeConstraint", card); lim.MinSize = v2(415,436); lim.MaxSize = v2(565,456)
local strip = F(card, u2(0,7,1,0), P.HotBerry, 0)
local cnt = F(card, u2(1,-34,1,-24), P.Charcoal, 1); cnt.Position = uo(22,12); lay(cnt, 7)

local r1 = F(cnt, u2(1,0,0,82), P.Charcoal, 1, 1)
local r1L = F(r1, u2(1,-102,1,0), P.Charcoal, 1)
local lIss = L(r1L, u2(1,0,0,15), u2(), FM, 11, P.HotBerry)
local pRow = F(r1L, u2(1,0,0,24), P.Charcoal, 1); pRow.Position = uo(0,18); lay(pRow, 6, true)
local pSt, pXP, pBn = pill(pRow,P.Ink,P.Gold,P.Gold,11), pill(pRow,P.DarkBerry,P.OffWhite,P.HotBerry,11), pill(pRow,P.Panel,P.Gold,P.HotBerry,11); pBn.Visible = false

local xpW = F(r1L, u2(1,0,0,32), P.Charcoal, 1); xpW.Position = uo(0,48)
local lRank, lXPN = L(xpW,u2(0.66,0,0,16),u2(),FM,11,P.OffWhite), L(xpW,u2(0.34,0,0,16),us(0.66,0),FN,11,P.LavenderGrey,XR)
local xpTr = F(xpW, u2(1,0,0,8), P.Ink, 0, nil, 4, P.DustyPlum, 1); xpTr.Position = uo(0,20)
local xpFl = F(xpTr, us(0,1), P.HotBerry, 0, nil, 4)

local gBox = F(r1, uo(94,82), P.Ink, 0, nil, 8); gBox.Position = u2(1,-94,0,0); local gSt = stk(gBox, P.Gold, 2.2)
local lGr, lTot = L(gBox,u2(1,0,0,46),uo(0,6),FM,34,P.Gold,XC), L(gBox,u2(1,0,0,18),uo(0,56),FM,12,P.LavenderGrey,XC)

local jRow = F(cnt, u2(1,0,0,44), P.Charcoal, 1, 2); lay(jRow, 6, true)
local jUI: {{t: TextLabel, v: TextLabel}} = {}
for i = 1, 3 do
	local jf = F(jRow, u2(1/3,-4,1,0), P.Panel, 0, nil, 6, P.DustyPlum, 1)
	table.insert(jUI, {t=L(jf,u2(1,-8,0,14),uo(4,4),FM,9,P.LavenderGrey,XC), v=L(jf,u2(1,-8,0,22),uo(4,18),FM,15,P.OffWhite,XC)})
end

local bBox = F(cnt, u2(1,0,0,142), P.Charcoal, 1, 3); lay(bBox, 5)
local MET = {
	{k="ThemeMatch",ru="СООТВЕТСТВИЕ ТЕМЕ",en="THEME MATCH",c=P.HotBerry},
	{k="Completeness",ru="СИЛУЭТ И БАЛАНС",en="SILHOUETTE & BALANCE",c=P.LavenderGrey},
	{k="StyleEdge",ru="АВАНГАРД И ДЕТАЛИ",en="AVANT-GARDE & DETAILS",c=Color3.fromHex("#B088F9")},
	{k="Harmony",ru="ГАРМОНИЯ И КОНТРАСТ",en="COHESION & CONTRAST",c=Color3.fromHex("#6ECBF5")},
	{k="StagePresence",ru="ХАРИЗМА ПОДИУМА",en="STAGE PRESENCE",c=P.Gold},
}
local bUI: {{n: TextLabel, p: TextLabel, f: Frame}} = {}
for _, m in MET do
	local r = F(bBox, u2(1,0,0,24), P.Charcoal, 1); local tr = F(r, u2(1,0,0,6), P.Ink, 0, nil, 3); tr.Position = uo(0,17)
	table.insert(bUI, {n=L(r,u2(0.76,0,0,14),u2(),FM,10,P.OffWhite), p=L(r,u2(0.24,0,0,14),us(0.76,0),FM,11,m.c,XR), f=F(tr,us(0,1),m.c,0,nil,3)})
end

local tRow = F(cnt, u2(1,0,0,24), P.Charcoal, 1, 4); lay(tRow, 6, true)
local tUI: {TextLabel} = {}
for i = 1, 4 do local tl = pill(tRow,P.Panel,P.OffWhite,P.DustyPlum,10); tl.Visible = false; table.insert(tUI, tl) end

local qBox = F(cnt, u2(1,0,0,50), P.Ink, 0, 5, 6, P.DustyPlum, 1); F(qBox, u2(0,4,1,0), P.HotBerry, 0)
local qLbl = L(qBox, u2(1,-20,1,-8), uo(14,4), FN, 12, P.OffWhite); qLbl.TextWrapped = true; qLbl.TextYAlignment = Enum.TextYAlignment.Center
-- [B1_END]

-- [B2_START]
local aRow = F(cnt, u2(1,0,0,38), P.Charcoal, 1, 6); lay(aRow, 6, true)
local bMen, bPho = B(aRow,u2(0.20,-4,1,0),P.Panel,P.OffWhite,P.LavenderGrey,11), B(aRow,u2(0.18,-4,1,0),P.Panel,P.Gold,P.Gold,11)
local bRew, bNxt = B(aRow,u2(0.24,-4,1,0),P.Panel,P.Gold,P.Gold,11), B(aRow,u2(0.38,-6,1,0),P.OffWhite,P.Ink,P.Gold,12)
local pRes = B(gui,uo(220,38),P.Ink,P.Gold,P.Gold,12); pRes.AnchorPoint = v2(0.5,1); pRes.Position = u2(0.5,0,1,-22); pRes.Visible = false; pRes.ZIndex = 65

-- Обложка журнала (Фото-режим)
local coverLayer = F(gui, us(1,1), P.Ink, 1); coverLayer.Visible = false; coverLayer.Active = false; coverLayer.ZIndex = 40
local covTopScrim = F(coverLayer, u2(1,0,0,148), P.Ink, 0); covTopScrim.Position = uo(0,40)
local covScrimGrad = Instance.new("UIGradient", covTopScrim); covScrimGrad.Rotation = 90; covScrimGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.60, 0.48), NumberSequenceKeypoint.new(1, 1) })
local covBorder = F(coverLayer, u2(1,-24,1,-58), P.Ink, 1); covBorder.Position = uo(12,46); local covBStk = stk(covBorder, P.HotBerry, 2)
local covInner = F(coverLayer, u2(1,-40,1,-74), P.Ink, 1); covInner.Position = uo(20,54); covInner.Visible = false; local covIStk = stk(covInner, P.Gold, 1)
local covMast = L(coverLayer, u2(1,-60,0,66), uo(30,52), FM, 44, P.OffWhite, XC); covMast.TextStrokeTransparency = 0.45; covMast.TextStrokeColor3 = P.Ink
local covSubT = L(coverLayer, u2(1,-60,0,22), uo(30,118), FM, 12, P.HotBerry, XC); covSubT.TextStrokeTransparency = 0.5; covSubT.TextStrokeColor3 = P.Ink
local covTagL = L(coverLayer, uo(240,20), uo(34,56), FM, 11, P.Gold); covTagL.TextStrokeTransparency = 0.5; covTagL.TextStrokeColor3 = P.Ink
local covTagR = L(coverLayer, uo(220,20), u2(1,-254,0,56), FM, 11, P.LavenderGrey, XR); covTagR.TextStrokeTransparency = 0.5; covTagR.TextStrokeColor3 = P.Ink
local covBotL = F(coverLayer, uo(380,94), P.Ink, 1); covBotL.Position = u2(0,34,1,-204)
local covIssue = L(covBotL, u2(1,0,0,18), uo(0,0), FM, 11, P.HotBerry); covIssue.TextStrokeTransparency = 0.5; covIssue.TextStrokeColor3 = P.Ink
local covTheme = L(covBotL, u2(1,0,0,34), uo(0,18), FM, 26, P.OffWhite); covTheme.TextStrokeTransparency = 0.5; covTheme.TextStrokeColor3 = P.Ink
local covMeta = L(covBotL, u2(1,0,0,22), uo(0,54), FN, 13, P.LavenderGrey)
local covBar = F(coverLayer, uo(78,42), P.OffWhite, 0.08, nil, 2); covBar.Position = u2(1,-112,1,-158)
for i = 0, 10 do
	local stp = F(covBar, uo(if i % 3 == 0 then 3 else 1, 24), P.Ink, 0); stp.Position = uo(8 + i * 6, 4)
end
local covCode = L(covBar, u2(1,0,0,12), uo(0,28), FM, 8, P.Ink, XC); covCode.Text = "NO.01 // TK"
local covBrackets: {Frame} = {}
for _, bDef in { {0,34,0,34,0,0}, {1,-70,0,34,1,0}, {0,34,1,-70,0,1}, {1,-70,1,-70,1,1} } do
	local bh = F(coverLayer, uo(36,3), Color3.fromHex("#6ECBF5"), 0); bh.Position = u2(bDef[1],bDef[2],bDef[3],bDef[4]); bh.Visible = false
	local bv = F(coverLayer, uo(3,36), Color3.fromHex("#6ECBF5"), 0); bv.Position = u2(bDef[1],bDef[2]+(if bDef[5]==1 then 33 else 0),bDef[3],bDef[4]-(if bDef[6]==1 then 33 else 0)); bv.Visible = false
	table.insert(covBrackets, bh); table.insert(covBrackets, bv)
end

local photoDock = F(gui, uo(560,82), P.Charcoal, 0.06, nil, 10, P.Gold, 1.4); photoDock.AnchorPoint = v2(0.5,1); photoDock.Position = u2(0.5,0,1,-14); photoDock.Visible = false; photoDock.ZIndex = 65
local pCovRow = F(photoDock, u2(1,-20,0,30), P.Charcoal, 1); pCovRow.Position = uo(10,8); lay(pCovRow, 6, true, true)
local pCamRow = F(photoDock, u2(1,-20,0,30), P.Charcoal, 1); pCamRow.Position = uo(10,44); lay(pCamRow, 6, true, true)
local pMinBtn = B(gui, uo(52,32), P.Ink, P.Gold, P.Gold, 11); pMinBtn.Text = "UI"; pMinBtn.AnchorPoint = v2(1,1); pMinBtn.Position = u2(1,-16,1,-16); pMinBtn.Visible = false; pMinBtn.ZIndex = 66
local covBtns: {[string]: TextButton} = {}

local function applyCover(covId: string)
	activeCoverId = covId
	for id, b in covBtns do
		b.BackgroundColor3 = if id == covId then P.HotBerry else P.Panel
	end
	local rv, st, ru = lastRev or {}, lastSt or {}, lang == "RU"
	local r = rv.Result or {}
	local th = GC.GetThemeById(rv.ThemeId or st.ThemeId or "GOTH")
	local thName = if ru then th.TitleRU else th.Title
	local gr = tostring(r.Grade or "S")
	local ov = tostring(r.Overall or 90)
	local pName = string.upper(plr.DisplayName)
	local lvl = tonumber(rv.Level or st.Level) or 1
	local rRU, rEN = GC.GetRankForLevel(lvl)
	local rName = if ru then rRU else rEN

	for _, br in covBrackets do br.Visible = (covId == "CYBER_Y2K") end
	covTopScrim.Visible = (covId == "VOGUE_DARK" or covId == "GOLD_GALA")
	covBorder.Visible = (covId ~= "NONE")
	covInner.Visible = (covId == "GOLD_GALA")
	covMast.Visible = (covId == "VOGUE_DARK" or covId == "GOLD_GALA")
	covSubT.Visible = (covId == "VOGUE_DARK" or covId == "GOLD_GALA")
	covTagL.Visible = (covId == "ANIME_ZINE" or covId == "CYBER_Y2K")
	covTagR.Visible = (covId == "ANIME_ZINE" or covId == "CYBER_Y2K")
	covBotL.Visible = (covId ~= "NONE")
	covBar.Visible = (covId == "VOGUE_DARK" or covId == "ANIME_ZINE")

	if covId == "NONE" then return
	elseif covId == "VOGUE_DARK" then
		covBStk.Color = P.HotBerry; covBStk.Thickness = 2
		covMast.Text = "BACKSTAGE COUTURE"; covMast.TextColor3 = P.OffWhite
		covSubT.Text = "UNDERGROUND ATELIER  ·  EXCLUSIVE RUNWAY ISSUE"; covSubT.TextColor3 = P.HotBerry
		covIssue.Text = "ISSUE NO.01  ·  GRADE " .. gr; covIssue.TextColor3 = P.HotBerry
		covTheme.Text = thName; covTheme.TextColor3 = P.OffWhite
		covMeta.Text = pName .. "  //  " .. ov .. "/100  ·  " .. rName
	elseif covId == "ANIME_ZINE" then
		covBStk.Color = Color3.fromHex("#F07EA6"); covBStk.Thickness = 3
		covTagL.Text = "SHIBUYA // ZINE"; covTagL.TextColor3 = Color3.fromHex("#F07EA6")
		covTagR.Text = "★ GRADE " .. gr; covTagR.TextColor3 = P.Gold
		covIssue.Text = "VOL.01  ·  BACKSTAGE EDITION"; covIssue.TextColor3 = Color3.fromHex("#F07EA6")
		covTheme.Text = thName; covTheme.TextColor3 = P.OffWhite
		covMeta.Text = pName .. "  ·  " .. ov .. "%  ·  " .. rName
	elseif covId == "GOLD_GALA" then
		covBStk.Color = P.Gold; covBStk.Thickness = 2; covIStk.Color = P.Gold
		covMast.Text = "HAUTE COUTURE"; covMast.TextColor3 = P.Gold
		covSubT.Text = "COLLECTOR'S GOLDEN COVER  ·  " .. rName; covSubT.TextColor3 = P.OffWhite
		covIssue.Text = "★ " .. gr .. "  ·  " .. ov .. "/100"; covIssue.TextColor3 = P.Gold
		covTheme.Text = thName; covTheme.TextColor3 = P.Gold
		covMeta.Text = pName .. "  //  GALA ISSUE"
	elseif covId == "CYBER_Y2K" then
		covBStk.Color = Color3.fromHex("#6ECBF5"); covBStk.Thickness = 1.5
		covTagL.Text = "REC ● 4K  ·  60FPS"; covTagL.TextColor3 = Color3.fromHex("#6ECBF5")
		covTagR.Text = "F/1.4 · ISO 200"; covTagR.TextColor3 = Color3.fromHex("#6ECBF5")
		covIssue.Text = "CHROME 2099 // " .. gr; covIssue.TextColor3 = Color3.fromHex("#6ECBF5")
		covTheme.Text = thName; covTheme.TextColor3 = P.OffWhite
		covMeta.Text = pName .. "  ·  SCORE " .. ov .. "/100"
	end
end

local function isCoverUnlocked(cov: any): boolean
	if cov.MinLevel <= 1 and not cov.PassKey then return true end
	local st = lastSt or {}
	if cov.PassKey == "PhotoStudio" and st.HasPhotoStudio == true then return true end
	if (tonumber(st.Level) or 1) >= cov.MinLevel then return true end
	return false
end

for _, cov in GC.MagazineCovers do
	local cb = B(pCovRow, uo(98, 28), P.Panel, P.OffWhite, cov.Accent, 10)
	cb.Text = if lang == "RU" then cov.RU else cov.EN
	covBtns[cov.Id] = cb
	cb.MouseButton1Click:Connect(function()
		if not isCoverUnlocked(cov) then
			hLbl.Text = if lang == "RU" then ("★ НУЖЕН PHOTO STUDIO PRO ИЛИ LVL " .. cov.MinLevel) else ("★ REQUIRES PHOTO STUDIO PRO OR LVL " .. cov.MinLevel)
			hToast.Visible = true
			task.delay(2.2, function() if os.clock() >= hypeToastUntil then hToast.Visible = false end end)
			return
		end
		applyCover(cov.Id)
	end)
end

local pcPortrait = B(pCamRow, uo(84,28), P.Ink, P.OffWhite, P.LavenderGrey, 10); pcPortrait.Text = "ПОРТРЕТ"
local pcFull = B(pCamRow, uo(68,28), P.Ink, P.OffWhite, P.LavenderGrey, 10); pcFull.Text = "ВЕСЬ"
local pcLow = B(pCamRow, uo(56,28), P.Ink, P.OffWhite, P.LavenderGrey, 10); pcLow.Text = "НИЗ"
local pcZp = B(pCamRow, uo(36,28), P.Ink, P.Gold, P.Gold, 12); pcZp.Text = "+"
local pcZm = B(pCamRow, uo(36,28), P.Ink, P.Gold, P.Gold, 12); pcZm.Text = "-"
local pcHide = B(pCamRow, uo(88,28), P.Panel, P.LavenderGrey, P.DustyPlum, 10); pcHide.Text = "СКРЫТЬ UI"
local pcBack = B(pCamRow, uo(116,28), P.HotBerry, P.OffWhite, P.OffWhite, 10); pcBack.Text = "ИТОГИ →"

pcPortrait.MouseButton1Click:Connect(function() sPho:Fire("PRESET", "PORTRAIT") end)
pcFull.MouseButton1Click:Connect(function() sPho:Fire("PRESET", "FULL") end)
pcLow.MouseButton1Click:Connect(function() sPho:Fire("PRESET", "LOW") end)
pcZp.MouseButton1Click:Connect(function() sPho:Fire("ZOOM", 1) end)
pcZm.MouseButton1Click:Connect(function() sPho:Fire("ZOOM", -1) end)
pcHide.MouseButton1Click:Connect(function() photoDock.Visible = false; pMinBtn.Visible = true end)
pMinBtn.MouseButton1Click:Connect(function() pMinBtn.Visible = false; photoDock.Visible = true end)
local function exitPhotoMode(reopenModal: boolean)
	if not inPhotoMode then return end
	inPhotoMode = false; coverLayer.Visible = false; photoDock.Visible = false; pMinBtn.Visible = false
	sPho:Fire("EXIT")
	if reopenModal then modal.Visible = true end
end
pcBack.MouseButton1Click:Connect(function() exitPhotoMode(true) end)

local vDock = F(gui, uo(430,102), P.Charcoal, 0.05, nil, 10, P.HotBerry, 1.5); vDock.AnchorPoint = v2(0.5,1); vDock.Position = u2(0.5,0,1,-16); vDock.Visible = false; vDock.ZIndex = 60
local vTop = L(vDock,u2(1,-20,0,20),uo(10,6),FM,11,P.OffWhite,XC)
local vStR = F(vDock,u2(1,-20,0,34),P.Charcoal,1); vStR.Position = uo(10,28); lay(vStR,6,true,true)
local vInf = L(vDock,u2(1,-20,0,18),uo(10,36),FM,12,P.Gold,XC); vInf.Visible = false
local vRct = F(vDock,u2(1,-20,0,26),P.Charcoal,1); vRct.Position = uo(10,68); lay(vRct,8,true,true)

local function hideUI(keepV: boolean?)
	modal.Visible=false; pRes.Visible=false; qteBtn.Visible=false; qteActive=false
	qteHits = 0; qteBonus = 0; hypeVal = 0
	if inPhotoMode then exitPhotoMode(false) end
	if not keepV then vDock.Visible=false; hypeBar.Visible=false end
end
GC.GetClientSignal("HideRunwayUI").Event:Connect(function()
	curPh = "MENU"
	setMusicMode("MENU")
	hideUI(false)
end)
bMen.MouseButton1Click:Connect(function()
	local isOn = lastRev and lastRev.Result and lastRev.Result.IsOnline
	hideUI()
	if isOn then
		local r = Rem:FindFirstChild("StartOnlineShow")
		if r and r:IsA("RemoteEvent") then r:FireServer("LEAVE") end
	else
		evMenu:FireServer()
	end
end)
bPho.MouseButton1Click:Connect(function()
	modal.Visible = false; pRes.Visible = false
	inPhotoMode = true
	sPho:Fire("ENTER", lastRev and lastRev.ModelRig)
	applyCover(activeCoverId)
	coverLayer.Visible = true; photoDock.Visible = true; pMinBtn.Visible = false
end)
pRes.MouseButton1Click:Connect(function() pRes.Visible=false; modal.Visible=true end)
bRew.MouseButton1Click:Connect(function() sRew:Fire() end)
bNxt.MouseButton1Click:Connect(function()
	local isOn = lastRev and lastRev.Result and lastRev.Result.IsOnline
	if isOn then
		modal.Visible = false; pRes.Visible = true
	else
		hideUI(); evNext:FireServer()
	end
end)

local sBtns: {TextButton}, rBtns: {{b: TextButton, ru: string, en: string}} = {}, {}
local function paintS(n: number) for idx, b in sBtns do b.BackgroundColor3=if idx<=n then P.Gold else P.Panel; b.TextColor3=if idx<=n then P.Ink else P.OffWhite end end
for i = 1, 5 do
	local sb = B(vStR,uo(72,32),P.Panel,P.OffWhite,P.Gold,13); sb.Text = i.." ★"
	sb.MouseButton1Click:Connect(function()
		local r = Rem:FindFirstChild("CastRunwayVote")
		if r and r:IsA("RemoteEvent") and voteUid~=0 then
			r:FireServer(voteUid, i); paintS(i); hasVotedCur = true
			vTop.Text = (if lang=="RU" then "★ ОЦЕНКА " else "★ RATED ")..i.."/5 · +10 STITCH"
		end
	end)
	table.insert(sBtns, sb)
end
for _, rd in {{"FIRE","ОГОНЬ","FIRE"},{"FLASH","ВСПЫШКА","FLASH"},{"BRAVO","БРАВО","BRAVO"}} do
	local rb = B(vRct,uo(118,24),P.Ink,P.LavenderGrey,P.DustyPlum,10); rb.Text = rd[2]
	rb.MouseButton1Click:Connect(function()
		if os.clock()-lastReact<1.5 then return end; lastReact = os.clock()
		local rr = Rem:FindFirstChild("SendRunwayReaction"); if rr and rr:IsA("RemoteEvent") then rr:FireServer(rd[1]) end
	end)
	table.insert(rBtns, {b=rb, ru=rd[2], en=rd[3]})
end

task.spawn(function()
	while true do
		task.wait(0.25)
		if vDock.Visible and not hasVotedCur and voteEndTime > 0 then
			local left = math.max(0, math.ceil(voteEndTime - workspace:GetServerTimeNow()))
			if left ~= lastVoteSec then
				lastVoteSec = left
				vTop.Text = (if lang=="RU" then "НА ПОДИУМЕ // " else "ON RUNWAY // ")..voteName.." · "..tostring(left).."s"
			end
		end
	end
end)

local function hookRem(ch: Instance)
	if ch.Name=="OnlineShowSync" and ch:IsA("RemoteEvent") then
		ch.OnClientEvent:Connect(function(d: any)
			if type(d)~="table" or d.LobbyOnly then return end
			if d.State=="RUNWAY_WALK" and d.ContestantUserId then
				hideUI(true); setMusicMode("RUNWAY")
				local self = d.ContestantUserId == plr.UserId
				if voteUid ~= d.ContestantUserId then voteUid=d.ContestantUserId; hasVotedCur=false; paintS(0) end
				voteName = tostring(d.ContestantName or "MODEL")
				voteEndTime = tonumber(d.PhaseEndTime) or (workspace:GetServerTimeNow() + (tonumber(d.TimeLeft) or 13))
				lastVoteSec = -1
				local left = math.max(0, math.ceil(voteEndTime - workspace:GetServerTimeNow()))
				if not hasVotedCur then
					vTop.Text = (if lang=="RU" then "НА ПОДИУМЕ // " else "ON RUNWAY // ")..voteName.." · "..tostring(left).."s"
				end
				vStR.Visible = not self; vInf.Visible = self; vInf.Text = if lang=="RU" then "ТВОЙ ВЫХОД НА ПОДИУМ!" else "YOUR RUNWAY WALK!"; vDock.Visible = true
			elseif d.State=="PODIUM" then
				vDock.Visible = false; voteUid = 0; voteEndTime = 0; hasVotedCur = false
				setMusicMode("RUNWAY"); playApplauseSwell()
			elseif d.State=="DRESSING" or d.State=="INTERMISSION" then
				hideUI(false); voteUid = 0; voteEndTime = 0; hasVotedCur = false; if d.ThemeId then prepareRoundVenue(d.ThemeId, d.TwistId) end; setMusicMode("STUDIO")
			else
				hideUI(false); voteUid = 0; voteEndTime = 0; hasVotedCur = false; curPh = "MENU"
				setMusicMode("MENU"); sStu:Fire(false); sMen:Fire(true); sCam:Fire("MENU")
			end
		end)
	elseif ch.Name=="SendRunwayReaction" and ch:IsA("RemoteEvent") then
		ch.OnClientEvent:Connect(function(senderName: any, kind: any)
			local k = tostring(kind or "")
			if k == "FLASH" then flash() end
			addHype(14)
			if os.clock() < hypeToastUntil then return end
			local lbl = if k=="FIRE" then (if lang=="RU" then "ОГОНЬ!" else "FIRE!") elseif k=="FLASH" then (if lang=="RU" then "ВСПЫШКА!" else "FLASH!") else (if lang=="RU" then "БРАВО!" else "BRAVO!")
			hLbl.Text = "★ " .. tostring(senderName or "VIP") .. ": " .. lbl
			hToast.Visible = true
			local myT = os.clock() + 1.8
			task.delay(1.8, function() if os.clock() >= hypeToastUntil and hToast.Visible and os.clock() >= myT - 0.05 then hToast.Visible = false end end)
		end)
	elseif ch.Name=="RunwayShowEvent" and ch:IsA("RemoteEvent") then
		ch.OnClientEvent:Connect(function(ev: string, p: any)
			if ev=="HYPE_BURST" and type(p)=="table" then
				hypeToastUntil = os.clock() + 5.0
				hLbl.Text = (if lang=="RU" then "★ ХАЙП ЗАЛА ОТ " else "★ RUNWAY HYPE BY ")..tostring(p.host or "VIP").." · +"..tostring(p.bonusPct or 25).."% STITCH!"
				hToast.Visible = true; flash(); task.delay(5, function() if os.clock() >= hypeToastUntil - 0.05 then hToast.Visible = false end end)
			elseif ev=="RESET" then
				hideUI(false)
			end
		end)
	end
end
for _, ch in Rem:GetChildren() do hookRem(ch) end; Rem.ChildAdded:Connect(hookRem)

local function render(anim: boolean)
	if not lastRev or not lastRev.Result then return end
	local r, rv, st, ru = lastRev.Result, lastRev, lastSt or {}, lang=="RU"
	local th = GC.GetThemeById(rv.ThemeId or st.ThemeId or "GOTH")
	local gr = tostring(r.Grade or "B")
	local gc = if gr=="S+" or gr=="S" then P.Gold elseif gr=="A" then P.HotBerry elseif gr=="B" then P.LavenderGrey else P.DustyPlum
	strip.BackgroundColor3=gc; gSt.Color=gc; lGr.TextColor3=gc; lGr.Text=gr; lTot.Text=tostring(r.Overall or 0).." / 100"
	lIss.Text = if r.IsOnline and r.OnlinePlace then ((if ru then "ОНЛАЙН // #" else "ONLINE // #")..r.OnlinePlace.." · "..(if ru then th.TitleRU else th.Title)) else ("ISSUE // "..(if ru then th.TitleRU else th.Title))
	pSt.Text = "+"..tostring(rv.GrantedStitch or r.RewardStitch or 0).." STITCH"; pXP.Text = "+"..tostring(rv.GrantedXP or r.RewardXP or 0).." XP"
	local bb = r.BonusBreakdown or {}
	local twObj = GC.GetTwistById(r.TwistId or rv.TwistId)
	if rv.LeveledUp then pBn.Text=if ru then "НОВЫЙ УРОВЕНЬ!" else "LEVEL UP!"; pBn.Visible=true
	elseif twObj and twObj.Id ~= "NONE" then pBn.Text="★ "..(if ru then twObj.RU else twObj.EN); pBn.Visible=true
	elseif bb.HypeMult and bb.HypeMult>1 then pBn.Text="★ HYPE +25%"; pBn.Visible=true
	elseif st.IsVIP then pBn.Text="[VIP] x2"; pBn.Visible=true else pBn.Visible=false end

	local lvl, cxp, nxp = tonumber(rv.Level or st.Level) or 1, tonumber(rv.XP or st.XP) or 0, math.max(tonumber(rv.NextLevelXP or st.NextLevelXP) or 180, 1)
	local rRU, rEN = GC.GetRankForLevel(lvl)
	lRank.Text = string.format("LVL %d · %s (x%.2f)", lvl, if ru then rRU else rEN, tonumber(st.RankMult) or 1)
	lXPN.Text = cxp.." / "..nxp.." XP"
	local xf = math.clamp(cxp/nxp, 0.04, 1)
	if anim then xpFl.Size=us(0,1); tw(xpFl,0.65,{Size=us(xf,1)}) else xpFl.Size=us(xf,1) end

	local js = r.JudgeScores or rv.JudgeScores or {8,8,8}
	if r.IsOnline and r.OnlineAvgStars then
		jUI[1].t.Text=if ru then "МЕСТО" else "PLACE"; jUI[1].v.Text="#"..tostring(r.OnlinePlace or 1).."/"..tostring(r.OnlineTotal or 1); jUI[1].v.TextColor3=P.Gold
		jUI[2].t.Text=if ru then "ЗАЛ" else "AUDIENCE"; jUI[2].v.Text=string.format("★ %.1f", r.OnlineAvgStars); jUI[2].v.TextColor3=P.HotBerry
		jUI[3].t.Text=if ru then "ГОЛОСА" else "VOTES"; jUI[3].v.Text=tostring(r.OnlineVoteCount or 0); jUI[3].v.TextColor3=P.OffWhite
	else
		for i, jn in {"DIRECTOR","CHIEF CRITIC","HEAD STYLIST"} do
			jUI[i].t.Text=jn; jUI[i].v.Text=tostring(js[i] or 8).." / 10"; jUI[i].v.TextColor3=if (js[i] or 0)>=9 then P.Gold else P.OffWhite
		end
	end

	for i, m in MET do
		local val, ui = math.clamp(tonumber(r[m.k]) or 0, 0, 100), bUI[i]
		ui.n.Text = if i==5 and r.IsOnline then (if ru then "ОЦЕНКА ЗАЛА (★)" else "AUDIENCE (★)") else (if ru then m.ru else m.en)
		ui.p.Text = math.floor(val+0.5).."%"
		if anim then ui.f.Size=us(0,1); task.delay(0.06*i, function() tw(ui.f,0.5,{Size=us(val/100,1)}) end) else ui.f.Size=us(val/100,1) end
	end
	local tgs = r.MatchedTags or {"#BACKSTAGE"}
	for i = 1, 4 do if tgs[i] then tUI[i].Text=tostring(tgs[i]); tUI[i].Visible=true else tUI[i].Visible=false end end
	qLbl.Text = if ru then tostring(r.CritiqueRU or r.CuratorLineRU or "") else tostring(r.CritiqueEN or r.CuratorLine or "")
	bMen.Text=if ru then "В МЕНЮ" else "MENU"; bPho.Text=if ru then "ФОТО" else "PHOTO"
	bRew.Text=if ru then "НАГРАДЫ" else "REWARDS"
	bNxt.Text=if r.IsOnline then (if ru then "СМОТРЕТЬ ПОДИУМ" else "VIEW PODIUM") else (if ru then "СЛЕДУЮЩИЙ →" else "NEXT →")
	pRes.Text=if ru then "ПОКАЗАТЬ ИТОГИ" else "SHOW RESULTS"
end

sLng.Event:Connect(function(l: string)
	lang=l
	for _, rb in rBtns do rb.b.Text=if l=="RU" then rb.ru else rb.en end
	for _, cov in GC.MagazineCovers do if covBtns[cov.Id] then covBtns[cov.Id].Text = if l=="RU" then cov.RU else cov.EN end end
	pcPortrait.Text = if l=="RU" then "ПОРТРЕТ" else "PORTRAIT"
	pcFull.Text = if l=="RU" then "ВЕСЬ" else "FULL"
	pcLow.Text = if l=="RU" then "НИЗ" else "LOW"
	pcHide.Text = if l=="RU" then "СКРЫТЬ UI" else "HIDE UI"
	pcBack.Text = if l=="RU" then "ИТОГИ →" else "RESULTS →"
	if inPhotoMode then applyCover(activeCoverId) end
	if modal.Visible then render(false) end
end)
evReveal.OnClientEvent:Connect(function(d: any)
	if d and d.UpdateOnly == true then
		lastRev = d
		return
	end
	lastRev=d
	if d and d.Result and d.Result.IsOnline then return end
	curPh="RUNWAY"; setMusicMode("RUNWAY"); hideUI(true); qteHits=0; qteBonus=0; hypeVal=0; addHype(10); hypeBar.Visible=true; sStu:Fire(false); sMen:Fire(false)
	task.spawn(function() fade(0.12, function() sRun:Fire(d.ModelRig, d.PoseId) end) end)
	task.delay(4.4, function() if curPh=="RUNWAY" then startPhotoApexQTE() end end)
	for _, t in {4.6, 5.1, 5.8} do task.delay(t, function() if curPh=="RUNWAY" then flash() end end) end
	task.delay(5.8, function() if curPh=="RUNWAY" then playShutterVolley(5); duckMusic(1.6) end end)
end)
evState.OnClientEvent:Connect(function(st: any)
	if type(st)~="table" then return end
	if st.Phase==nil then
		if lastSt then for k, v in st do lastSt[k]=v end else lastSt=st end
		return
	end
	lastSt=st
	if st.ModelRig~=lastRig then lastRig=st.ModelRig; sMod:Fire(lastRig) end
	if st.Phase==curPh then
		if st.Phase=="MENU" then
			setMusicMode("MENU"); hideUI(); sStu:Fire(false); sMen:Fire(true); sCam:Fire("MENU")
		end
		return
	end; local pr = curPh; curPh = st.Phase
	if curPh=="MENU" then setMusicMode("MENU"); hideUI(); if pr~="" then task.spawn(fade,0.14,function() sStu:Fire(false); sMen:Fire(true); sCam:Fire("MENU") end) else sStu:Fire(false); sMen:Fire(true); sCam:Fire("MENU") end
	elseif curPh=="BACKSTAGE" then prepareRoundVenue(st.ThemeId, st.TwistId); setMusicMode("STUDIO"); hideUI(); task.spawn(fade,0.14,function() sMen:Fire(false); sStu:Fire(true); sCam:Fire("STUDIO"); if st.ThemeId then showTheme(st.ThemeId, st.TwistId) end end)
	elseif curPh=="RUNWAY" then setMusicMode("RUNWAY"); hideUI(true); sStu:Fire(false); sMen:Fire(false)
	elseif curPh=="RESULTS" then hideUI(); if lastRev then render(true); modal.Visible=true; local g = tostring(lastRev.Result and lastRev.Result.Grade or ""); if g == "S+" or g == "S" or g == "A" then playApplauseSwell() end end end
end)

