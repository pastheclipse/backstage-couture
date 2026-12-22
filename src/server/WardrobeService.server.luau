--!strict
local AssetService = game:GetService("AssetService")
local AvatarEditorService = game:GetService("AvatarEditorService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local evEquipAsset = remotes:WaitForChild("EquipAsset") :: RemoteEvent
local evCustomizeBody = remotes:WaitForChild("CustomizeBody") :: RemoteEvent
local evRotateModel = remotes:WaitForChild("RotateModel") :: RemoteEvent
local evResetModel = remotes:WaitForChild("ResetModel") :: RemoteEvent
local evRandomize = remotes:WaitForChild("RandomizeLook") :: RemoteEvent
local fnSearchCatalog = remotes:WaitForChild("SearchCatalog") :: RemoteFunction
local fnLookbook = remotes:WaitForChild("LookbookAction") :: RemoteFunction
local bus = ServerStorage:WaitForChild("_ServiceBus")
local fnData = bus:WaitForChild("DataService") :: BindableFunction

export type CatalogItem = { Id: number, Name: string, ItemType: string, AssetType: string, Category: string, Thumb: string }
type EquippedItem = { Key: string, Id: number, Name: string, Category: string, ItemType: string, AssetType: string, Tags: { string } }
type PlayerState = {
	Model: Model?, Desc: HumanoidDescription, Locked: boolean, YawDeg: number,
	BuildVersion: number, ForceShowHead: boolean, Equipped: { [string]: EquippedItem },
	LastReq: number, BusyRand: boolean, LastBodyIdx: number, LastFaceId: number,
	BodyBag: { number }, BodyBagPos: number,
}

local playerStates: { [Player]: PlayerState } = {}
local searchCache: { [string]: { CatalogItem } } = {}
local fastPoolByCat: { [string]: { CatalogItem } } = {}
local assetTypeCache: { [number]: number } = {}
local bundleCache: { [number]: HumanoidDescription } = {}
local warmBodyBundles: { number } = {}
local warmingBodies = false
local lastSearchAt: { [Player]: number } = {}

local AT_HEAD, AT_FACE = Enum.AssetType.Head.Value, Enum.AssetType.Face.Value
local AT_TORSO, AT_RARM, AT_LARM = Enum.AssetType.Torso.Value, Enum.AssetType.RightArm.Value, Enum.AssetType.LeftArm.Value
local AT_LLEG, AT_RLEG = Enum.AssetType.LeftLeg.Value, Enum.AssetType.RightLeg.Value
local AT_MOOD, AT_DYNHEAD = Enum.AssetType.MoodAnimation.Value, Enum.AssetType.DynamicHead.Value

-- 14 проверенных силуэтов R15 (официальные ассеты Roblox = 0 ошибок, 0 задержки!) + Shuffle-Bag без повторов
local RANDOM_BODIES = {
	{ Id = 1,  Name = "WOMAN EDITORIAL",   T = 86499666,   LA = 86499716,   RA = 86499698,   LL = 86499753,   RL = 86499793,   H = 1.04, W = 0.76, D = 0.76, BT = 0.88, Pr = 0.94, HS = 0.94 },
	{ Id = 2,  Name = "CITY LIFE SLEEK",   T = 2492674027, LA = 2492667589, RA = 2492669375, LL = 2492671662, RL = 2492670347, H = 1.05, W = 0.78, D = 0.78, BT = 0.96, Pr = 0.96, HS = 0.93 },
	{ Id = 3,  Name = "LINLIN ANIME",      T = 6494056892, LA = 6494051962, RA = 6494055013, LL = 6494053789, RL = 6494055897, H = 0.98, W = 0.78, D = 0.78, BT = 0.86, Pr = 0.88, HS = 0.98 },
	{ Id = 4,  Name = "SUMMER RUNWAY",     T = 3963485362, LA = 3963476651, RA = 3963481369, LL = 3963478953, RL = 3963484218, H = 1.11, W = 0.72, D = 0.72, BT = 0.98, Pr = 1.00, HS = 0.90 },
	{ Id = 5,  Name = "Y2K GIRL CLASSIC",  T = 48474356,   LA = 376547633,  RA = 376547341,  LL = 0,          RL = 0,          H = 0.99, W = 0.80, D = 0.80, BT = 0.70, Pr = 0.78, HS = 0.96 },
	{ Id = 6,  Name = "CHIBI PETITE",      T = 376547767,  LA = 376547633,  RA = 376547341,  LL = 376546668,  RL = 376547092,  H = 0.87, W = 0.84, D = 0.84, BT = 0.45, Pr = 0.50, HS = 1.06 },
	{ Id = 7,  Name = "COUTURE CURVY",     T = 86499666,   LA = 83001137,   RA = 83001181,   LL = 746826007,  RL = 746825633,  H = 1.01, W = 0.86, D = 0.84, BT = 0.82, Pr = 0.88, HS = 0.94 },
	{ Id = 8,  Name = "ROBLOXIAN 2.0",     T = 27112025,   LA = 27112052,   RA = 27112039,   LL = 27112056,   RL = 27112068,   H = 1.02, W = 0.84, D = 0.82, BT = 0.68, Pr = 0.76, HS = 0.96 },
	{ Id = 9,  Name = "ATHLETIC HERO",     T = 32336059,   LA = 32336182,   RA = 32336117,   LL = 32336243,   RL = 32336306,   H = 1.06, W = 0.88, D = 0.84, BT = 0.84, Pr = 0.90, HS = 0.93 },
	{ Id = 10, Name = "STREET BOY",        T = 376532000,  LA = 376530220,  RA = 376531012,  LL = 376531300,  RL = 376531703,  H = 1.00, W = 0.86, D = 0.84, BT = 0.62, Pr = 0.72, HS = 0.96 },
	{ Id = 11, Name = "TAILORED MAN",      T = 86500008,   LA = 86500054,   RA = 86500036,   LL = 86500064,   RL = 86500078,   H = 1.07, W = 0.92, D = 0.88, BT = 0.76, Pr = 0.84, HS = 0.94 },
	{ Id = 12, Name = "ANDROGYNOUS TALL",  T = 376532000,  LA = 27112052,   RA = 27112039,   LL = 27112056,   RL = 27112068,   H = 1.12, W = 0.74, D = 0.74, BT = 0.92, Pr = 0.96, HS = 0.90 },
	{ Id = 13, Name = "PORCELAIN DOLL",    T = 48474356,   LA = 86499716,   RA = 86499698,   LL = 746826007,  RL = 746825633,  H = 0.94, W = 0.76, D = 0.76, BT = 0.78, Pr = 0.80, HS = 1.00 },
	{ Id = 14, Name = "HARAJUKU BLOCKY",   T = 0,          LA = 0,          RA = 0,          LL = 0,          RL = 0,          H = 0.98, W = 0.88, D = 0.86, BT = 0.20, Pr = 0.25, HS = 0.98 },
}
local function nextBodyPreset(st: PlayerState)
	local n = #RANDOM_BODIES
	if not st.BodyBag or st.BodyBagPos <= 0 or st.BodyBagPos > n then
		local bag = table.create(n)
		for i = 1, n do bag[i] = i end
		for i = n, 2, -1 do local j = math.random(1, i); bag[i], bag[j] = bag[j], bag[i] end
		if n > 1 and bag[1] == st.LastBodyIdx then local sw = math.random(2, n); bag[1], bag[sw] = bag[sw], bag[1] end
		st.BodyBag = bag; st.BodyBagPos = 1
	end
	local idx = st.BodyBag[st.BodyBagPos]; st.BodyBagPos += 1; st.LastBodyIdx = idx
	return RANDOM_BODIES[idx]
end
local RANDOM_SKINS = { "#F4E4DF", "#E8CFC6", "#D9B4A4", "#C2917D", "#9B6A55", "#ECE2EA" }

local FACE_PRESETS: { CatalogItem } = {
	{ Id = 144075659, Name = "CLASSIC SMILE", ItemType = "FacePreset", AssetType = "Face", Category = "Face", Thumb = "rbxthumb://type=Asset&id=144075659&w=150&h=150" },
	{ Id = 86487700, Name = "WOMAN CLASSIC", ItemType = "FacePreset", AssetType = "Face", Category = "Face", Thumb = "rbxthumb://type=Asset&id=86487700&w=150&h=150" },
}
local ACCESSORY_TYPE_MAP: { [string]: Enum.AccessoryType } = {
	Hat = Enum.AccessoryType.Hat, HairAccessory = Enum.AccessoryType.Hair, FaceAccessory = Enum.AccessoryType.Face,
	NeckAccessory = Enum.AccessoryType.Neck, ShoulderAccessory = Enum.AccessoryType.Shoulder,
	FrontAccessory = Enum.AccessoryType.Front, BackAccessory = Enum.AccessoryType.Back, WaistAccessory = Enum.AccessoryType.Waist,
	TShirtAccessory = Enum.AccessoryType.TShirt, ShirtAccessory = Enum.AccessoryType.Shirt, PantsAccessory = Enum.AccessoryType.Pants,
	JacketAccessory = Enum.AccessoryType.Jacket, SweaterAccessory = Enum.AccessoryType.Sweater,
	ShortsAccessory = Enum.AccessoryType.Shorts, DressSkirtAccessory = Enum.AccessoryType.DressSkirt,
	EyebrowAccessory = Enum.AccessoryType.Eyebrow, EyelashAccessory = Enum.AccessoryType.Eyelash,
}
local KEYWORD_POOLS: { [string]: { string } } = {
	Body = { "anime", "woman", "doll", "chibi", "girl", "" },
	Face = { "anime face", "cute face", "kawaii face", "goth face", "blush face" },
	Hair = { "wolf cut", "anime hair", "y2k hair", "goth hair", "long hair" },
	Tops = { "goth corset", "y2k top", "anime shirt", "coquette top", "grunge hoodie" },
	Bottoms = { "goth skirt", "y2k pants", "plaid skirt", "baggy jeans", "cute skirt" },
	Dresses = { "goth dress", "anime dress", "coquette dress", "y2k dress", "dress" },
	FaceAcc = { "glasses", "piercing", "blush", "anime mask", "cyber visor" },
	HeadNeck = { "choker", "pearl necklace", "bow", "beret", "headphones" },
	Extra = { "wings", "bag", "cape", "plushie", "chain" },
}

local function makeCleanDesc(): HumanoidDescription
	local d = Instance.new("HumanoidDescription")
	d.Torso = 86499666; d.LeftArm = 83001137; d.RightArm = 83001181; d.LeftLeg = 746826007; d.RightLeg = 746825633
	d.BodyTypeScale = 0.86; d.ProportionScale = 0.94; d.WidthScale = 0.76; d.DepthScale = 0.76; d.HeightScale = 1.02; d.HeadScale = 0.94
	local skin = Color3.fromHex("#E8D4CE")
	d.HeadColor = skin; d.LeftArmColor = skin; d.RightArmColor = skin; d.LeftLegColor = skin; d.RightLegColor = skin; d.TorsoColor = Color3.fromHex("#1E1722")
	return d
end

local function sanitizeAccs(list: { any }): { any }
	local out = {}
	for i, a in list do
		if type(a) == "table" and type(a.AssetId) == "number" and a.AssetId > 0 then
			local lay = a.IsLayered == true
			local cp: any = { AssetId = a.AssetId, AccessoryType = a.AccessoryType, IsLayered = lay }
			if lay then cp.Order = a.Order or i; if type(a.Puffiness) == "number" then cp.Puffiness = a.Puffiness end end
			table.insert(out, cp)
		end
	end
	return out
end

local function sanitizeDesc(desc: HumanoidDescription)
	local seen: { [Enum.BodyPart]: boolean } = {}
	for _, ch in desc:GetChildren() do
		if ch:IsA("BodyPartDescription") then if seen[ch.BodyPart] then ch:Destroy() else seen[ch.BodyPart] = true end end
	end
end

local function clearBodyParts(desc: HumanoidDescription, bp: Enum.BodyPart?)
	for _, ch in desc:GetChildren() do
		if ch:IsA("BodyPartDescription") and (bp == nil or ch.BodyPart == bp) then ch:Destroy() end
	end
end

local function getAssetTypeId(id: number): number?
	if id <= 0 then return nil end
	if assetTypeCache[id] then return assetTypeCache[id] end
	local ok, info = pcall(function() return MarketplaceService:GetProductInfo(id, Enum.InfoType.Asset) end)
	if ok and type(info) == "table" and type(info.AssetTypeId) == "number" then assetTypeCache[id] = info.AssetTypeId; return info.AssetTypeId end
	return nil
end

local function shuffleList<T>(tbl: { T }): { T }
	local c = table.clone(tbl)
	for i = #c, 2, -1 do local j = math.random(1, i); c[i], c[j] = c[j], c[i] end
	return c
end

local function getState(p: Player): PlayerState
	local st = playerStates[p]
	if not st then
		st = { Model = nil, Desc = makeCleanDesc(), Locked = false, YawDeg = 0, BuildVersion = 0, ForceShowHead = false, Equipped = {}, LastReq = 0, BusyRand = false, LastBodyIdx = 1, LastFaceId = 0, BodyBag = {}, BodyBagPos = 0 }
		playerStates[p] = st
	end
	return st
end

local function hasBodyOrTop(st: PlayerState): boolean
	if st.Desc.Shirt > 0 then return true end
	for _, eq in st.Equipped do if eq.Category == "Body" or eq.Category == "Tops" or eq.Category == "Dresses" then return true end end
	return false
end

local function inferTags(name: string, cat: string): { string }
	local low = string.lower(name); local tags: { string } = {}
	local function add(t: string) for _, v in tags do if v == t then return end end; table.insert(tags, t) end
	if string.find(low, "goth") or string.find(low, "dark") or string.find(low, "black") or string.find(low, "гот") or string.find(low, "черн") then add("Dark"); add("Goth"); add("Edge") end
	if string.find(low, "anime") or string.find(low, "cute") or string.find(low, "doll") or string.find(low, "аниме") or string.find(low, "мил") then add("Anime"); add("Cute") end
	if string.find(low, "y2k") or string.find(low, "cyber") or string.find(low, "chrome") or string.find(low, "silver") then add("Y2K"); add("Chrome"); add("Edge") end
	if string.find(low, "wing") or string.find(low, "angel") or string.find(low, "demon") then add("Wings"); add("Fantasy"); add("Contrast") end
	if string.find(low, "pink") or string.find(low, "coquette") or string.find(low, "bow") then add("Pink"); add("Coquette"); add("Glam") end
	if cat == "FaceAcc" or cat == "HeadNeck" or cat == "Extra" then add("Accessories"); add("Edge") elseif cat ~= "Body" then add("Outfit") end
	if #tags == 0 then add("Outfit") end
	return tags
end

local function syncHeadVis(st: PlayerState)
	local rig = st.Model; if not rig or not rig.Parent then return end
	local head = rig:FindFirstChild("Head"); if not head or not head:IsA("BasePart") then return end
	local has3D = false
	for _, eq in st.Equipped do if eq.Category == "Face" and eq.ItemType == "Asset" then has3D = true; break end end
	local hide = has3D and (not st.ForceShowHead)
	head.Transparency = if hide then 1 else 0
	for _, ch in head:GetChildren() do if ch:IsA("Decal") then ch.Transparency = if hide then 1 else 0 end end
end

local function positionRig(rig: Model, yaw: number)
	local studio = Workspace:FindFirstChild("BackstageStudio")
	local seat = studio and studio:FindFirstChild("ModelSeat")
	if seat and seat:IsA("BasePart") then
		local hum = rig:FindFirstChildOfClass("Humanoid"); local hip = if hum then hum.HipHeight else 2.0
		local hrp = rig:FindFirstChild("HumanoidRootPart"); local hh = if hrp and hrp:IsA("BasePart") then hrp.Size.Y * 0.5 else 1.0
		rig:PivotTo(CFrame.new(seat.Position.X, seat.Position.Y + seat.Size.Y * 0.5 + hip + hh, seat.Position.Z) * CFrame.Angles(0, math.rad(yaw), 0))
	end
end

local function destroyPlayerModels(uid: number)
	local studio = Workspace:FindFirstChild("BackstageStudio"); local af = studio and studio:FindFirstChild("ActiveModels")
	if not af then return end
	for _, ch in af:GetChildren() do if ch:GetAttribute("OwnerUserId") == uid or string.find(ch.Name, tostring(uid), 1, true) then ch:Destroy() end end
end

local function notifyRound(p: Player, rig: Model?)
	local rb = bus:FindFirstChild("RoundManager")
	if rb and rb:IsA("BindableFunction") then
		if rig then pcall(function() rb:Invoke("UpdateModelRef", p, rig) end) end
		pcall(function() rb:Invoke("SyncPlayerState", p) end)
	end
end

local function createRigFastCascade(desc: HumanoidDescription): (Model?, HumanoidDescription?)
	local function tryC(cand: HumanoidDescription, ver: Enum.AssetTypeVerification, lbl: string): Model?
		sanitizeDesc(cand)
		local ok, res = pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(cand, Enum.HumanoidRigType.R15, ver) end)
		if ok and typeof(res) == "Instance" and res:IsA("Model") then return res end
		warn("[WardrobeService] " .. lbl .. " failed: " .. tostring(res)); return nil
	end
	local t1 = desc:Clone(); local m1 = tryC(t1, Enum.AssetTypeVerification.Always, "T1"); if m1 then return m1, t1 end; t1:Destroy()
	local t2 = desc:Clone(); t2.MoodAnimation = 0; if t2.Head > 0 then t2.Face = 0 end
	local m2 = tryC(t2, Enum.AssetTypeVerification.ClientOnly, "T2"); if m2 then return m2, t2 end; t2:Destroy()
	local t3 = Instance.new("HumanoidDescription")
	t3.Torso = desc.Torso; t3.LeftArm = desc.LeftArm; t3.RightArm = desc.RightArm; t3.LeftLeg = desc.LeftLeg; t3.RightLeg = desc.RightLeg
	t3.HeadScale = math.clamp(if desc.HeadScale > 0 then desc.HeadScale else 0.9, 0.55, 1.05)
	t3.HeightScale = if desc.HeightScale > 0 then desc.HeightScale else 1; t3.WidthScale = if desc.WidthScale > 0 then desc.WidthScale else 0.8; t3.DepthScale = if desc.DepthScale > 0 then desc.DepthScale else 0.8
	t3.BodyTypeScale = desc.BodyTypeScale; t3.ProportionScale = desc.ProportionScale
	t3.HeadColor = desc.HeadColor; t3.TorsoColor = desc.TorsoColor; t3.LeftArmColor = desc.LeftArmColor; t3.RightArmColor = desc.RightArmColor; t3.LeftLegColor = desc.LeftLegColor; t3.RightLegColor = desc.RightLegColor
	t3.Shirt = desc.Shirt; t3.Pants = desc.Pants; t3:SetAccessories(sanitizeAccs(desc:GetAccessories(true)), true)
	local m3 = tryC(t3, Enum.AssetTypeVerification.Always, "T3"); if m3 then return m3, t3 end; t3:Destroy()
	local t4 = makeCleanDesc()
	local m4 = tryC(t4, Enum.AssetTypeVerification.ClientOnly, "T4"); if m4 then return m4, t4 end; t4:Destroy()
	return nil, nil
end

local function rebuildRig(p: Player, st: PlayerState, skipNotify: boolean?)
	local studio = Workspace:FindFirstChild("BackstageStudio"); local af = studio and studio:FindFirstChild("ActiveModels")
	if not af then return end
	st.BuildVersion += 1; local ver = st.BuildVersion
	local snap = st.Desc:Clone()
	local rig, used = createRigFastCascade(snap); snap:Destroy()
	if ver ~= st.BuildVersion or not p.Parent then if rig then rig:Destroy() end; if used then used:Destroy() end; return end
	if not rig or not used then return end
	if st.Desc ~= used then st.Desc:Destroy(); st.Desc = used end
	destroyPlayerModels(p.UserId)
	rig.Name = "StudioModel_" .. p.UserId; rig:SetAttribute("OwnerUserId", p.UserId); rig:SetAttribute("DisplayName", "YUKI — 01")
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None; hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false); hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end
	local hrp = rig:FindFirstChild("HumanoidRootPart"); if hrp and hrp:IsA("BasePart") then hrp.Anchored = true end
	rig.Parent = af; positionRig(rig, st.YawDeg); st.Model = rig; syncHeadVis(st)
	rig:SetAttribute("LastEquipT", Workspace:GetServerTimeNow())
	task.delay(0.15, function() syncHeadVis(st) end)
	if not skipNotify then task.defer(notifyRound, p, rig) end
end

local function applyBodyBundle(st: PlayerState, bundleId: number): HumanoidDescription?
	local tmpl = bundleCache[bundleId]
	if not tmpl then
		local okD, det = pcall(function() return AssetService:GetBundleDetailsAsync(bundleId) end)
		if not okD or type(det) ~= "table" or type(det.Items) ~= "table" then return nil end
		local oid: number? = nil
		for _, it in det.Items do if it.Type == "UserOutfit" and tonumber(it.Id) then oid = tonumber(it.Id); break end end
		if oid then local okO, od = pcall(function() return Players:GetHumanoidDescriptionFromOutfitIdAsync(oid :: number) end); if okO and od then tmpl = od end end
		if not tmpl then
			local b = Instance.new("HumanoidDescription"); local checked = 0
			for _, it in det.Items do
				local tid = tonumber(it.Id)
				if it.Type == "Asset" and tid and checked < 8 then
					checked += 1; local at = getAssetTypeId(tid)
					if at == AT_DYNHEAD or at == AT_HEAD then b.Head = tid elseif at == AT_TORSO then b.Torso = tid elseif at == AT_LARM then b.LeftArm = tid elseif at == AT_RARM then b.RightArm = tid elseif at == AT_LLEG then b.LeftLeg = tid elseif at == AT_RLEG then b.RightLeg = tid elseif at == AT_MOOD then b.MoodAnimation = tid elseif at == AT_FACE then b.Face = tid end
				end
			end
			tmpl = b
		end
		sanitizeDesc(tmpl :: HumanoidDescription); bundleCache[bundleId] = (tmpl :: HumanoidDescription):Clone()
	else tmpl = tmpl:Clone() end
	local cur = st.Desc; local m = (tmpl :: HumanoidDescription):Clone(); sanitizeDesc(m)
	if not (m.HeadScale > 0) then m.HeadScale = 1 end; if not (m.HeightScale > 0) then m.HeightScale = 1 end; if not (m.WidthScale > 0) then m.WidthScale = 1 end; if not (m.DepthScale > 0) then m.DepthScale = 1 end
	m.Shirt = cur.Shirt; m.Pants = cur.Pants; m.GraphicTShirt = cur.GraphicTShirt
	local sk = cur.HeadColor; m.HeadColor = sk; m.TorsoColor = sk; m.LeftArmColor = sk; m.RightArmColor = sk; m.LeftLegColor = sk; m.RightLegColor = sk
	for _, ch in m:GetChildren() do if ch:IsA("BodyPartDescription") then ch.Color = sk end end
	if m.Head > 0 then m.Face = 0 else m.Face = cur.Face end
	local bFace, hasB, hasL = {}, false, false
	for _, a in (tmpl :: HumanoidDescription):GetAccessories(true) do
		if a.AssetId > 0 and (a.AccessoryType == Enum.AccessoryType.Eyebrow or a.AccessoryType == Enum.AccessoryType.Eyelash) then
			if a.AccessoryType == Enum.AccessoryType.Eyebrow then hasB = true else hasL = true end; table.insert(bFace, a)
		end
	end
	local fin = {}
	for _, a in cur:GetAccessories(true) do
		local pk = "Asset_" .. tostring(a.AssetId); local isOldF = st.Equipped[pk] and st.Equipped[pk].Category == "Face"
		if not isOldF and not (hasB and a.AccessoryType == Enum.AccessoryType.Eyebrow) and not (hasL and a.AccessoryType == Enum.AccessoryType.Eyelash) then table.insert(fin, a) end
	end
	for _, a in bFace do table.insert(fin, a) end
	for _, ch in m:GetChildren() do if ch:IsA("AccessoryDescription") then ch:Destroy() end end
	m:SetAccessories(sanitizeAccs(fin), true); (tmpl :: HumanoidDescription):Destroy()
	return m
end

local function runCatalogQuery(category: string, keyword: string, forceNew: boolean?): { CatalogItem }
	local typed = string.match(keyword, "^%s*(.-)%s*$") or ""
	if #typed == 0 and not forceNew and fastPoolByCat[category] and #fastPoolByCat[category] >= 10 then return shuffleList(fastPoolByCat[category]) end
	local kw = if #typed > 0 then typed else (KEYWORD_POOLS[category] or { "" })[math.random(1, #(KEYWORD_POOLS[category] or { "" }))]
	local ck = category .. "::" .. string.lower(kw)
	if searchCache[ck] then
		if #typed == 0 then fastPoolByCat[category] = searchCache[ck] end
		return if #typed == 0 or forceNew then shuffleList(searchCache[ck]) else searchCache[ck]
	end
	local res: { CatalogItem } = {}; local seen: { [string]: boolean } = {}
	if category == "Face" and #typed == 0 then for _, pr in FACE_PRESETS do table.insert(res, pr); seen["FacePreset_" .. pr.Id] = true end end
	local p = CatalogSearchParams.new(); p.SearchKeyword = kw; p.SortType = Enum.CatalogSortType.MostFavorited; p.Limit = 30
	local fType = "Asset"
	if category == "Body" then p.BundleTypes = { Enum.BundleType.BodyParts }; fType = "Bundle"
	elseif category == "Face" or category == "FaceAcc" then p.AssetTypes = { Enum.AvatarAssetType.FaceAccessory }
	elseif category == "Hair" then p.AssetTypes = { Enum.AvatarAssetType.HairAccessory }
	elseif category == "Tops" then p.AssetTypes = { Enum.AvatarAssetType.Shirt, Enum.AvatarAssetType.JacketAccessory, Enum.AvatarAssetType.SweaterAccessory }
	elseif category == "Bottoms" then p.AssetTypes = { Enum.AvatarAssetType.Pants, Enum.AvatarAssetType.PantsAccessory, Enum.AvatarAssetType.ShortsAccessory }
	elseif category == "Dresses" then p.AssetTypes = { Enum.AvatarAssetType.DressSkirtAccessory }
	elseif category == "HeadNeck" then p.AssetTypes = { Enum.AvatarAssetType.NeckAccessory, Enum.AvatarAssetType.Hat }
	else p.AssetTypes = { Enum.AvatarAssetType.BackAccessory, Enum.AvatarAssetType.ShoulderAccessory, Enum.AvatarAssetType.WaistAccessory } end
	local ok, pg = pcall(function() return AvatarEditorService:SearchCatalog(p) end)
	if ok and pg then
		local ok2, items = pcall(function() return pg:GetCurrentPage() end)
		if ok2 and type(items) == "table" then
			for _, e in items do
				local id = tonumber(e.Id)
				if id and id > 0 then
					local k = fType .. "_" .. id
					if not seen[k] then
						seen[k] = true
						table.insert(res, { Id = id, Name = tostring(e.Name or "ITEM"), ItemType = fType, AssetType = tostring(e.AssetType or category), Category = category, Thumb = string.format("rbxthumb://type=%s&id=%d&w=150&h=150", if fType == "Bundle" then "BundleThumbnail" else "Asset", id) })
					end
				end
			end
		end
	end
	if #res > 0 then searchCache[ck] = res; if #typed == 0 then fastPoolByCat[category] = res end end
	return if #typed == 0 or forceNew then shuffleList(res) else res
end

local function applyFastInPlace(p: Player, st: PlayerState)
	local rig = st.Model; local hum = rig and rig:FindFirstChildOfClass("Humanoid")
	if not rig or not hum then return end
	sanitizeDesc(st.Desc)
	local ok, err = pcall(function() hum:ApplyDescription(st.Desc) end)
	if not ok then
		warn("[WardrobeService] FastApply err: " .. tostring(err))
		local acc = st.Desc:GetAccessories(true)
		if #acc > 0 then table.remove(acc, #acc); st.Desc:SetAccessories(sanitizeAccs(acc), true); pcall(function() hum:ApplyDescription(st.Desc) end) end
	end
	positionRig(rig, st.YawDeg); syncHeadVis(st)
	rig:SetAttribute("LastEquipT", Workspace:GetServerTimeNow())
	task.delay(0.18, function() syncHeadVis(st) end)
	task.defer(notifyRound, p, rig)
end

local function equipCatalogItem(p: Player, item: any)
	local st = getState(p); if st.Locked or not st.Model then return end
	if item.ToggleHeadless then st.ForceShowHead = not st.ForceShowHead; syncHeadVis(st); return end
	local desc = st.Desc; local needsRebuild = false
	local id, cat, itType, aType, name = tonumber(item.Id) or 0, tostring(item.Category or "Extra"), tostring(item.ItemType or "Asset"), tostring(item.AssetType or ""), tostring(item.Name or "ITEM")
	if item.ClearCategory then
		if cat == "Body" then clearBodyParts(desc, nil); desc.Torso = 86499666; desc.LeftArm = 83001137; desc.RightArm = 83001181; desc.LeftLeg = 746826007; desc.RightLeg = 746825633; desc.Head = 0; desc.MoodAnimation = 0; needsRebuild = true
		elseif cat == "Face" then desc.Face = 0; st.ForceShowHead = false; local kept = {}; for _, a in desc:GetAccessories(true) do local k = "Asset_" .. a.AssetId; if not (st.Equipped[k] and st.Equipped[k].Category == "Face") then table.insert(kept, a) end end; desc:SetAccessories(sanitizeAccs(kept), true)
		elseif cat == "Hair" then local kept = {}; for _, a in desc:GetAccessories(true) do if a.AccessoryType ~= Enum.AccessoryType.Hair then table.insert(kept, a) end end; desc:SetAccessories(sanitizeAccs(kept), true)
		elseif cat == "Tops" then
			desc.Shirt = 0
			local kept = {}
			for _, a in desc:GetAccessories(true) do
				local k = "Asset_" .. a.AssetId
				local isTopEq = st.Equipped[k] and st.Equipped[k].Category == "Tops"
				local at = a.AccessoryType
				local isTopAT = (at == Enum.AccessoryType.Shirt or at == Enum.AccessoryType.TShirt or at == Enum.AccessoryType.Jacket or at == Enum.AccessoryType.Sweater)
				if not isTopEq and not isTopAT then table.insert(kept, a) end
			end
			desc:SetAccessories(sanitizeAccs(kept), true)
			for k, eq in st.Equipped do if eq.Category == "Tops" then st.Equipped[k] = nil end end
			if not hasBodyOrTop(st) then desc.TorsoColor = Color3.fromHex("#1E1722") end
		elseif cat == "Bottoms" then
			desc.Pants = 0
			local kept = {}
			for _, a in desc:GetAccessories(true) do
				local k = "Asset_" .. a.AssetId
				local isBotEq = st.Equipped[k] and st.Equipped[k].Category == "Bottoms"
				local at = a.AccessoryType
				local isBotAT = (at == Enum.AccessoryType.Pants or at == Enum.AccessoryType.Shorts)
				if not isBotEq and not isBotAT then table.insert(kept, a) end
			end
			desc:SetAccessories(sanitizeAccs(kept), true)
		else local kept = {}; for _, a in desc:GetAccessories(true) do local k = "Asset_" .. a.AssetId; if not (st.Equipped[k] and st.Equipped[k].Category == cat) then table.insert(kept, a) end end; desc:SetAccessories(sanitizeAccs(kept), true) end
		for k, eq in st.Equipped do if eq.Category == cat then st.Equipped[k] = nil end end
	elseif id > 0 then
		local key = itType .. "_" .. id
		if itType == "FacePreset" or aType == "Face" then
			local kept = {}; for _, a in desc:GetAccessories(true) do local k = "Asset_" .. a.AssetId; if not (st.Equipped[k] and st.Equipped[k].Category == "Face") then table.insert(kept, a) end end
			desc:SetAccessories(sanitizeAccs(kept), true); clearBodyParts(desc, Enum.BodyPart.Head); desc.Head = 0; desc.MoodAnimation = 0; desc.Face = id; st.ForceShowHead = false; needsRebuild = true
			for k, eq in st.Equipped do if eq.Category == "Face" then st.Equipped[k] = nil end end
			st.Equipped[key] = { Key = key, Id = id, Name = name, Category = "Face", ItemType = itType, AssetType = "Face", Tags = inferTags(name, "Face") }
		elseif itType == "Bundle" and cat == "Body" then
			local md = applyBodyBundle(st, id)
			if md then st.Desc:Destroy(); st.Desc = md; desc = md; st.ForceShowHead = false; needsRebuild = true; for k, eq in st.Equipped do if eq.Category == "Body" or eq.Category == "Face" then st.Equipped[k] = nil end end; st.Equipped[key] = { Key = key, Id = id, Name = name, Category = "Body", ItemType = itType, AssetType = aType, Tags = inferTags(name, "Body") } end
		elseif aType == "Shirt" then
			local togglingOff = (desc.Shirt == id)
			for k, eq in st.Equipped do if eq.AssetType == "Shirt" then st.Equipped[k] = nil end end
			desc.Shirt = if togglingOff then 0 else id
			if desc.Shirt > 0 then
				desc.TorsoColor = desc.HeadColor
				st.Equipped[key] = { Key = key, Id = id, Name = name, Category = cat, ItemType = itType, AssetType = aType, Tags = inferTags(name, cat) }
			elseif not hasBodyOrTop(st) then
				desc.TorsoColor = Color3.fromHex("#1E1722")
			end
		elseif aType == "Pants" then
			local togglingOff = (desc.Pants == id)
			for k, eq in st.Equipped do if eq.AssetType == "Pants" then st.Equipped[k] = nil end end
			desc.Pants = if togglingOff then 0 else id
			if desc.Pants > 0 then
				st.Equipped[key] = { Key = key, Id = id, Name = name, Category = cat, ItemType = itType, AssetType = aType, Tags = inferTags(name, cat) }
			end
		else
			local acc = desc:GetAccessories(true); local rem = false
			for i = #acc, 1, -1 do if acc[i].AssetId == id then table.remove(acc, i); rem = true end end
			if rem then st.Equipped[key] = nil
			else
				if cat == "Face" then
					for j = #acc, 1, -1 do local pk = "Asset_" .. acc[j].AssetId; if st.Equipped[pk] and st.Equipped[pk].Category == "Face" then table.remove(acc, j); st.Equipped[pk] = nil end end
					for k, eq in st.Equipped do if eq.Category == "Face" then st.Equipped[k] = nil end end; desc.Face = 0; st.ForceShowHead = false
				else
					local prof = fnData:Invoke("GetProfile", p)
					local maxAccs = if prof and prof.OwnedPasses and prof.OwnedPasses.ExtraLayers then 18 else 10
					if #acc >= maxAccs then return end
				end
				local at = ACCESSORY_TYPE_MAP[aType] or (if cat == "Hair" then Enum.AccessoryType.Hair else Enum.AccessoryType.Hat)
				local lay = (at == Enum.AccessoryType.Jacket or at == Enum.AccessoryType.Sweater or at == Enum.AccessoryType.DressSkirt or at == Enum.AccessoryType.Shirt or at == Enum.AccessoryType.Pants or at == Enum.AccessoryType.TShirt)
				table.insert(acc, { AssetId = id, AccessoryType = at, IsLayered = lay, Order = if lay then #acc + 1 else nil })
				st.Equipped[key] = { Key = key, Id = id, Name = name, Category = cat, ItemType = itType, AssetType = aType, Tags = inferTags(name, cat) }
			end
			desc:SetAccessories(sanitizeAccs(acc), true)
		end
	end
	if needsRebuild then rebuildRig(p, st, false) else applyFastInPlace(p, st) end
end

-- МГНОВЕННЫЙ СЛУЧАЙНЫЙ (< 1 сек!): меняет ФОРМУ ТЕЛА + 3D-АНИМЕ ЛИЦО + ВОЛОСЫ + ОДЕЖДУ + АКСЕССУАРЫ!
evRandomize.OnServerEvent:Connect(function(p: Player)
	local st = getState(p); if st.Locked or not st.Model or st.BusyRand then return end
	st.BusyRand = true; local t0 = os.clock()
	local cats = { "Face", "Hair", "Tops", "Bottoms", "HeadNeck" }
	local pending = 0
	for _, c in cats do
		if not fastPoolByCat[c] or #fastPoolByCat[c] == 0 then
			pending += 1; task.spawn(function() runCatalogQuery(c, "", false); pending -= 1 end)
		end
	end
	local dl = os.clock() + 3.0; while pending > 0 and os.clock() < dl do task.wait(0.05) end

	local desc = st.Desc
	local hadCustomHead = (desc.Head > 0) or (desc:FindFirstChildOfClass("BodyPartDescription") ~= nil)
	clearBodyParts(desc, nil); desc.Head = 0; desc.Face = 0; desc.MoodAnimation = 0; desc.Shirt = 0; desc.Pants = 0; desc.GraphicTShirt = 0; st.ForceShowHead = false
	table.clear(st.Equipped)

	-- 1. Новая форма тела из 14-силуэтной колоды Shuffle-Bag (без повторов!) + кеш бандлов каталога
	local skin = Color3.fromHex(RANDOM_SKINS[math.random(1, #RANDOM_SKINS)])
	desc.HeadColor = skin; desc.TorsoColor = skin; desc.LeftArmColor = skin; desc.RightArmColor = skin; desc.LeftLegColor = skin; desc.RightLegColor = skin
	local chosenBodyName = ""
	local usedWarm = false
	if #warmBodyBundles > 0 and math.random() < 0.25 then
		local bid = warmBodyBundles[math.random(1, #warmBodyBundles)]
		local tmpl = bundleCache[bid]
		if tmpl and tmpl.Torso > 0 then
			desc.Torso = tmpl.Torso; desc.LeftArm = tmpl.LeftArm; desc.RightArm = tmpl.RightArm
			desc.LeftLeg = tmpl.LeftLeg; desc.RightLeg = tmpl.RightLeg
			desc.HeightScale = math.clamp(tmpl.HeightScale, 0.88, 1.12)
			desc.WidthScale = math.clamp(tmpl.WidthScale, 0.70, 0.96)
			desc.DepthScale = math.clamp(tmpl.DepthScale, 0.70, 0.96)
			desc.BodyTypeScale = tmpl.BodyTypeScale; desc.ProportionScale = tmpl.ProportionScale
			desc.HeadScale = math.clamp(tmpl.HeadScale, 0.88, 1.06)
			st.Equipped["Bundle_" .. bid] = { Key = "Bundle_" .. bid, Id = bid, Name = "CATALOG BODY", Category = "Body", ItemType = "Bundle", AssetType = "Body", Tags = { "Anime", "Outfit" } }
			chosenBodyName = "BUNDLE#" .. bid; usedWarm = true
		end
	end
	if not usedWarm then
		local bp = nextBodyPreset(st)
		desc.Torso = bp.T; desc.LeftArm = bp.LA; desc.RightArm = bp.RA; desc.LeftLeg = bp.LL; desc.RightLeg = bp.RL
		desc.HeightScale = bp.H; desc.WidthScale = bp.W; desc.DepthScale = bp.D; desc.BodyTypeScale = bp.BT; desc.ProportionScale = bp.Pr; desc.HeadScale = bp.HS
		st.Equipped["BodyPreset_" .. bp.Id] = { Key = "BodyPreset_" .. bp.Id, Id = bp.Id, Name = bp.Name, Category = "Body", ItemType = "BodyPreset", AssetType = "Body", Tags = { "Anime", "Outfit" } }
		chosenBodyName = bp.Name
	end
	if not warmingBodies and #warmBodyBundles < 4 and fastPoolByCat.Body and #fastPoolByCat.Body > 0 then
		warmingBodies = true
		task.spawn(function()
			local added = 0
			for _, it in fastPoolByCat.Body do
				if added >= 6 or #warmBodyBundles >= 6 then break end
				if it.ItemType == "Bundle" and it.Id > 0 and not bundleCache[it.Id] then
					local okW, tmpD = pcall(function() return applyBodyBundle(st, it.Id) end)
					if okW and typeof(tmpD) == "Instance" then tmpD:Destroy() end
					if bundleCache[it.Id] and bundleCache[it.Id].Torso > 0 then
						table.insert(warmBodyBundles, it.Id); added += 1
					end
				end
			end
			warmingBodies = false
		end)
	end

	-- 2. 3D-аниме лицо + волосы + верх + низ + аксессуар
	local accs = {}
	for _, c in cats do
		local pool = fastPoolByCat[c]
		if pool and #pool > 0 then
			local picked = pool[math.random(1, #pool)]
			if c == "Face" then
				local f3d = {}
				for _, x in pool do if x.ItemType == "Asset" and x.Id > 0 and x.Id ~= st.LastFaceId then table.insert(f3d, x) end end
				if #f3d > 0 then picked = f3d[math.random(1, #f3d)]; st.LastFaceId = picked.Id end
			elseif c == "Tops" or c == "Bottoms" then
				local wt = if c == "Tops" then "Shirt" else "Pants"
				local fast2D = {}; for _, x in pool do if x.AssetType == wt then table.insert(fast2D, x) end end
				if #fast2D > 0 then picked = fast2D[math.random(1, #fast2D)] end
			end
			local k = picked.ItemType .. "_" .. picked.Id
			if c == "Face" and picked.ItemType == "FacePreset" then desc.Face = picked.Id
			elseif picked.AssetType == "Shirt" then desc.Shirt = picked.Id
			elseif picked.AssetType == "Pants" then desc.Pants = picked.Id
			else
				local at = ACCESSORY_TYPE_MAP[picked.AssetType]
				if not at and c == "Hair" then at = Enum.AccessoryType.Hair end
				if at then
					local lay = (at == Enum.AccessoryType.Jacket or at == Enum.AccessoryType.Sweater or at == Enum.AccessoryType.DressSkirt or at == Enum.AccessoryType.Shirt or at == Enum.AccessoryType.Pants)
					table.insert(accs, { AssetId = picked.Id, AccessoryType = at, IsLayered = lay })
				end
			end
			st.Equipped[k] = { Key = k, Id = picked.Id, Name = picked.Name, Category = c, ItemType = picked.ItemType, AssetType = picked.AssetType, Tags = inferTags(picked.Name, c) }
		end
	end
	desc:SetAccessories(sanitizeAccs(accs), true)
	if hadCustomHead then rebuildRig(p, st, false) else applyFastInPlace(p, st) end
	st.BusyRand = false
	print(string.format("[WardrobeService] СЛУЧАЙНЫЙ (%s) готов за %.2f сек!", chosenBodyName, os.clock() - t0))
end)

evResetModel.OnServerEvent:Connect(function(p: Player)
	local st = getState(p); if st.Locked then return end
	st.Desc:Destroy(); st.Desc = makeCleanDesc(); st.YawDeg = 0; st.ForceShowHead = false; table.clear(st.Equipped)
	rebuildRig(p, st, false)
end)

evCustomizeBody.OnServerEvent:Connect(function(p: Player, pl: any)
	if type(pl) ~= "table" then return end
	local st = getState(p); if st.Locked or not st.Model then return end
	local rig = st.Model; local hum = rig:FindFirstChildOfClass("Humanoid"); if not hum then return end
	if type(pl.SkinHex) == "string" then
		local ok, col = pcall(Color3.fromHex, pl.SkinHex)
		if ok then
			local bOn = hasBodyOrTop(st)
			st.Desc.HeadColor = col; st.Desc.LeftArmColor = col; st.Desc.RightArmColor = col; st.Desc.LeftLegColor = col; st.Desc.RightLegColor = col
			if bOn then st.Desc.TorsoColor = col end
			for _, ch in st.Desc:GetChildren() do if ch:IsA("BodyPartDescription") then ch.Color = col end end
			local bc = rig:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors", rig)
			bc.HeadColor3 = col; bc.LeftArmColor3 = col; bc.RightArmColor3 = col; bc.LeftLegColor3 = col; bc.RightLegColor3 = col
			if bOn then bc.TorsoColor3 = col end
		end
	end
	local function setS(nm: string, v: number) local nv = hum:FindFirstChild(nm) or Instance.new("NumberValue", hum); nv.Name = nm; if nv:IsA("NumberValue") then nv.Value = v end end
	if type(pl.Height) == "number" then local v = math.clamp(pl.Height, 0.85, 1.18); st.Desc.HeightScale = v; setS("BodyHeightScale", v) end
	if type(pl.Width) == "number" then local v = math.clamp(pl.Width, 0.65, 1.08); st.Desc.WidthScale = v; st.Desc.DepthScale = v; setS("BodyWidthScale", v); setS("BodyDepthScale", v) end
	positionRig(rig, st.YawDeg)
end)

evRotateModel.OnServerEvent:Connect(function(p: Player, pl: any)
	local st = getState(p); if st.Locked or not st.Model or type(pl) ~= "table" then return end
	if pl.Reset then st.YawDeg = 0 elseif type(pl.Delta) == "number" then st.YawDeg = (st.YawDeg + math.clamp(pl.Delta, -90, 90)) % 360 end
	positionRig(st.Model, st.YawDeg)
end)

fnSearchCatalog.OnServerInvoke = function(p: Player, cat: any, kw: any, forceNew: any)
	if type(cat) ~= "string" then return {} end
	local cleanKw = if type(kw) == "string" then string.sub(kw, 1, 40) else ""
	local typed = string.match(cleanKw, "^%s*(.-)%s*$") or ""
	local ck = cat .. "::" .. string.lower(typed)
	local cached = (if #typed == 0 and forceNew ~= true and fastPoolByCat[cat] and #fastPoolByCat[cat] >= 10 then true else (searchCache[ck] ~= nil))
	if not cached then
		local now = os.clock()
		if now - (lastSearchAt[p] or 0) < 0.35 then return {} end
		lastSearchAt[p] = now
	end
	return runCatalogQuery(cat, cleanKw, forceNew == true)
end

local function serializeOutfit(st: PlayerState, slotName: string)
	local d = st.Desc
	local accs = {}
	for i, a in d:GetAccessories(true) do
		if a.AssetId and a.AssetId > 0 then
			local atName = if typeof(a.AccessoryType) == "EnumItem" then a.AccessoryType.Name else "Hat"
			table.insert(accs, { Id = a.AssetId, AT = atName, Lay = a.IsLayered == true, Ord = a.Order or i })
		end
	end
	local eqCopy = {}
	local count = 0
	for k, e in st.Equipped do
		count += 1
		eqCopy[k] = {
			Key = e.Key, Id = e.Id, Name = e.Name, Category = e.Category,
			ItemType = e.ItemType, AssetType = e.AssetType, Tags = table.clone(e.Tags or {}),
		}
	end
	return {
		Name = slotName,
		SavedAt = os.time(),
		ItemCount = count,
		Body = {
			T = d.Torso, LA = d.LeftArm, RA = d.RightArm, LL = d.LeftLeg, RL = d.RightLeg,
			Head = d.Head, Face = d.Face, Shirt = d.Shirt, Pants = d.Pants, GraphicTShirt = d.GraphicTShirt,
			H = d.HeightScale, W = d.WidthScale, D = d.DepthScale,
			BT = d.BodyTypeScale, Pr = d.ProportionScale, HS = d.HeadScale,
			SkinHex = d.HeadColor:ToHex(), TorsoHex = d.TorsoColor:ToHex(),
			ForceShowHead = st.ForceShowHead == true,
		},
		Accs = accs,
		Equipped = eqCopy,
	}
end

local function applyOutfitSnapshot(p: Player, st: PlayerState, snap: any): (boolean, string)
	if st.Locked or not st.Model then return false, "ДОСТУПНО ТОЛЬКО В СТУДИИ" end
	if type(snap) ~= "table" or type(snap.Body) ~= "table" then return false, "СЛОТ ПУСТ" end
	local b = snap.Body
	local d = Instance.new("HumanoidDescription")
	d.Torso = tonumber(b.T) or 86499666
	d.LeftArm = tonumber(b.LA) or 83001137
	d.RightArm = tonumber(b.RA) or 83001181
	d.LeftLeg = tonumber(b.LL) or 746826007
	d.RightLeg = tonumber(b.RL) or 746825633
	d.Head = tonumber(b.Head) or 0
	d.Face = tonumber(b.Face) or 0
	d.Shirt = tonumber(b.Shirt) or 0
	d.Pants = tonumber(b.Pants) or 0
	d.GraphicTShirt = tonumber(b.GraphicTShirt) or 0
	d.HeightScale = math.clamp(tonumber(b.H) or 1.02, 0.85, 1.18)
	d.WidthScale = math.clamp(tonumber(b.W) or 0.76, 0.65, 1.08)
	d.DepthScale = math.clamp(tonumber(b.D) or 0.76, 0.65, 1.08)
	d.BodyTypeScale = math.clamp(tonumber(b.BT) or 0.86, 0, 1)
	d.ProportionScale = math.clamp(tonumber(b.Pr) or 0.94, 0, 1)
	d.HeadScale = math.clamp(tonumber(b.HS) or 0.94, 0.55, 1.15)
	local okSk, sk = pcall(Color3.fromHex, tostring(b.SkinHex or "E8D4CE"))
	if not okSk then sk = Color3.fromHex("#E8D4CE") end
	local okTr, tr = pcall(Color3.fromHex, tostring(b.TorsoHex or "1E1722"))
	if not okTr then tr = sk end
	d.HeadColor = sk; d.LeftArmColor = sk; d.RightArmColor = sk; d.LeftLegColor = sk; d.RightLegColor = sk; d.TorsoColor = tr

	local accs = {}
	if type(snap.Accs) == "table" then
		for i, a in snap.Accs do
			local aid = tonumber(a.Id) or 0
			if aid > 0 then
				local atEnum: Enum.AccessoryType = Enum.AccessoryType.Hat
				local okE, found = pcall(function() return (Enum.AccessoryType :: any)[tostring(a.AT or "Hat")] end)
				if okE and typeof(found) == "EnumItem" then atEnum = found :: Enum.AccessoryType end
				local lay = a.Lay == true
				table.insert(accs, { AssetId = aid, AccessoryType = atEnum, IsLayered = lay, Order = if lay then (tonumber(a.Ord) or i) else nil })
			end
		end
	end
	d:SetAccessories(sanitizeAccs(accs), true)

	local newEq: { [string]: EquippedItem } = {}
	if type(snap.Equipped) == "table" then
		for k, e in snap.Equipped do
			if type(e) == "table" then
				newEq[tostring(k)] = {
					Key = tostring(e.Key or k), Id = tonumber(e.Id) or 0, Name = tostring(e.Name or "ITEM"),
					Category = tostring(e.Category or "Extra"), ItemType = tostring(e.ItemType or "Asset"),
					AssetType = tostring(e.AssetType or ""), Tags = if type(e.Tags) == "table" then table.clone(e.Tags) else {},
				}
			end
		end
	end
	st.Desc:Destroy()
	st.Desc = d
	st.Equipped = newEq
	st.ForceShowHead = b.ForceShowHead == true
	rebuildRig(p, st, false)
	return true, "ОБРАЗ ЗАГРУЖЕН!"
end

fnLookbook.OnServerInvoke = function(p: Player, action: any, slotIdx: any, customName: any)
	local act = tostring(action or "LIST")
	if act == "LIST" then
		return fnData:Invoke("GetLookbook", p)
	elseif act == "SAVE" then
		local st = getState(p)
		if not st.Model then return false, "СНАЧАЛА ВОЙДИ В СТУДИЮ", fnData:Invoke("GetLookbook", p) end
		local idx = math.floor(tonumber(slotIdx) or 0)
		local rawNm = if type(customName) == "string" then string.match(customName, "^%s*(.-)%s*$") or "" else ""
		local nm = if #rawNm > 0 then string.sub(rawNm, 1, 22) else ("ОБРАЗ #" .. idx)
		local snap = serializeOutfit(st, nm)
		local ok, msg = fnData:Invoke("SaveLookbookSlot", p, idx, snap)
		return ok, msg, fnData:Invoke("GetLookbook", p)
	elseif act == "LOAD" then
		local st = getState(p)
		local idx = math.floor(tonumber(slotIdx) or 0)
		local lb = fnData:Invoke("GetLookbook", p)
		local snap = lb and lb.Slots and lb.Slots[tostring(idx)]
		if not snap then return false, "СЛОТ ПУСТ", lb end
		local ok, msg = applyOutfitSnapshot(p, st, snap)
		return ok, msg, lb
	elseif act == "DELETE" then
		local idx = math.floor(tonumber(slotIdx) or 0)
		local ok, msg = fnData:Invoke("DeleteLookbookSlot", p, idx)
		return ok, msg, fnData:Invoke("GetLookbook", p)
	end
	return false, "UNKNOWN", fnData:Invoke("GetLookbook", p)
end

evEquipAsset.OnServerEvent:Connect(function(p: Player, pl: any)
	if type(pl) ~= "table" then return end
	local st = getState(p); if os.clock() - st.LastReq < 0.15 then return end
	st.LastReq = os.clock(); equipCatalogItem(p, pl)
end)

Players.PlayerRemoving:Connect(function(p: Player)
	destroyPlayerModels(p.UserId); lastSearchAt[p] = nil; local st = playerStates[p]; if st and st.Desc then st.Desc:Destroy() end; playerStates[p] = nil
end)

local NPC_BODIES = {
	{ T = 86499666, LA = 83001137, RA = 83001181, LL = 746826007, RL = 746825633, H = 1.03, W = 0.76, D = 0.76, BT = 0.88, Pr = 0.95, HS = 0.94 },
	{ T = 86499666, LA = 0, RA = 0, LL = 746826007, RL = 746825633, H = 1.06, W = 0.75, D = 0.75, BT = 0.90, Pr = 0.92, HS = 0.92 },
	{ T = 48474356, LA = 83001137, RA = 83001181, LL = 0, RL = 0, H = 1.00, W = 0.78, D = 0.78, BT = 0.72, Pr = 0.80, HS = 0.96 },
	{ T = 86499666, LA = 83001137, RA = 83001181, LL = 746826007, RL = 746825633, H = 0.92, W = 0.80, D = 0.80, BT = 0.65, Pr = 0.62, HS = 1.00 },
	{ T = 0, LA = 0, RA = 0, LL = 0, RL = 0, H = 1.07, W = 0.84, D = 0.84, BT = 0.88, Pr = 0.94, HS = 0.92 },
	{ T = 0, LA = 0, RA = 0, LL = 0, RL = 0, H = 1.01, W = 0.90, D = 0.90, BT = 0.56, Pr = 0.56, HS = 0.96 },
	{ T = 86499666, LA = 83001137, RA = 83001181, LL = 746826007, RL = 746825633, H = 1.10, W = 0.72, D = 0.72, BT = 0.96, Pr = 1.00, HS = 0.88 },
	{ T = 48474356, LA = 0, RA = 0, LL = 0, RL = 0, H = 0.97, W = 0.82, D = 0.82, BT = 0.62, Pr = 0.72, HS = 0.96 },
}
local NPC_BAD_WORDS = {
	"aura","meme","santa","christmas","luffy","straw","spider","venom","worm","text",
	"sign","sword","katana","weapon","rainbow","fire","clown","troll","blood","question",
	"skull","scary","zombie","noob","goofy","silly","demon","horror","spooky","monster",
	"creepy","alien","robot","banana","sus","ohio","skibidi","doge","glitch","kanji","effect","flame",
	"cat ears","cat ear","кошачьи",
	"blush","freckle","lash","eyelash","makeup","tears","scar","bandaid","sticker","cloud","bubble","sphere","balloon",
}
local function isCleanFashionItem(name: string): boolean
	local low = string.lower(tostring(name or ""))
	for _, w in NPC_BAD_WORDS do
		if string.find(low, w, 1, true) then return false end
	end
	return true
end
local function filterCleanPool(pool: { CatalogItem }?, wantAssetType: string?): { CatalogItem }
	local out = {}
	for _, it in (pool or {}) do
		if it and it.Id > 0 and isCleanFashionItem(it.Name) then
			if wantAssetType == nil or it.AssetType == wantAssetType then table.insert(out, it) end
		end
	end
	return out
end
local function buildRandomNpcDescription(allowMale: boolean): (HumanoidDescription, boolean)
	local bIdx = if allowMale then math.random(1, #NPC_BODIES) else math.random(1, 4)
	local bp = NPC_BODIES[bIdx]
	local d = Instance.new("HumanoidDescription")
	d.Torso = bp.T; d.LeftArm = bp.LA; d.RightArm = bp.RA; d.LeftLeg = bp.LL; d.RightLeg = bp.RL
	d.HeightScale = bp.H; d.WidthScale = bp.W; d.DepthScale = bp.D; d.BodyTypeScale = bp.BT; d.ProportionScale = bp.Pr; d.HeadScale = bp.HS
	local sk = Color3.fromHex(RANDOM_SKINS[math.random(1, #RANDOM_SKINS)])
	d.HeadColor = sk; d.LeftArmColor = sk; d.RightArmColor = sk; d.LeftLegColor = sk; d.RightLegColor = sk; d.TorsoColor = sk
	local shirts = filterCleanPool(fastPoolByCat.Tops, "Shirt")
	local pants = filterCleanPool(fastPoolByCat.Bottoms, "Pants")
	d.Shirt = if #shirts > 0 then shirts[math.random(1, #shirts)].Id else 144076358
	d.Pants = if #pants > 0 then pants[math.random(1, #pants)].Id else 144076760
	local accs = {}
	local hairPool = filterCleanPool(fastPoolByCat.Hair, nil)
	if #hairPool > 0 then
		local h = hairPool[math.random(1, #hairPool)]
		if h.AssetType == "HairAccessory" or h.AssetType == "" then
			table.insert(accs, { AssetId = h.Id, AccessoryType = Enum.AccessoryType.Hair, IsLayered = false })
		end
	end
	local has3D = false
	local f3d = {}
	for _, it in filterCleanPool(fastPoolByCat.Face, nil) do
		if it.ItemType == "Asset" and ACCESSORY_TYPE_MAP[it.AssetType] ~= nil then table.insert(f3d, it) end
	end
	if #f3d > 0 then
		local picked = f3d[math.random(1, #f3d)]
		table.insert(accs, { AssetId = picked.Id, AccessoryType = ACCESSORY_TYPE_MAP[picked.AssetType], IsLayered = false })
		d.Face = 0; has3D = true
	else
		d.Face = 86487700
	end
	local hnPool = {}
	for _, it in filterCleanPool(fastPoolByCat.HeadNeck, nil) do
		if ACCESSORY_TYPE_MAP[it.AssetType] ~= nil then table.insert(hnPool, it) end
	end
	if #hnPool > 0 and math.random() < 0.45 then
		local picked = hnPool[math.random(1, #hnPool)]
		table.insert(accs, { AssetId = picked.Id, AccessoryType = ACCESSORY_TYPE_MAP[picked.AssetType], IsLayered = false })
	end
	local faPool = {}
	for _, it in filterCleanPool(fastPoolByCat.FaceAcc, nil) do
		if ACCESSORY_TYPE_MAP[it.AssetType] ~= nil then table.insert(faPool, it) end
	end
	if #faPool > 0 and (not has3D) and math.random() < 0.35 then
		local picked = faPool[math.random(1, #faPool)]
		table.insert(accs, { AssetId = picked.Id, AccessoryType = ACCESSORY_TYPE_MAP[picked.AssetType], IsLayered = false })
	end
	d:SetAccessories(sanitizeAccs(accs), true)
	return d, has3D
end

local function syncRigHeadVisibility(targetRig: Model, preferHide: boolean)
	local hasFull3DFace = false
	if preferHide then
		for _, a in targetRig:GetChildren() do
			if a:IsA("Accessory") and (a.AccessoryType == Enum.AccessoryType.Face or a.AccessoryType == Enum.AccessoryType.Hat) then
				local h = a:FindFirstChild("Handle")
				if h and h:IsA("BasePart") and h.Size.X >= 0.85 and h.Size.Y >= 0.75 and h.Size.Z >= 0.18 then
					hasFull3DFace = true; break
				end
			end
		end
	end
	local hd = targetRig:FindFirstChild("Head")
	if hd and hd:IsA("BasePart") then
		hd.Transparency = if hasFull3DFace then 1 else 0
		local faceDecal: Decal? = nil
		for _, ch in hd:GetChildren() do
			if ch:IsA("Decal") then
				ch.Transparency = if hasFull3DFace then 1 else 0
				if ch.Name == "face" then faceDecal = ch end
			end
		end
		if not hasFull3DFace then
			if not faceDecal then
				faceDecal = Instance.new("Decal"); faceDecal.Name = "face"; faceDecal.Face = Enum.NormalId.Front; faceDecal.Parent = hd
			end
			if faceDecal.Texture == "" or faceDecal.Texture == "rbxassetid://0" then
				faceDecal.Texture = "rbxassetid://86487700"
			end
			faceDecal.Transparency = 0
		end
	end
end

local fnW = (bus:FindFirstChild("WardrobeService") or Instance.new("BindableFunction", bus)) :: BindableFunction
fnW.Name = "WardrobeService"
fnW.OnInvoke = function(action: string, p: Player, a1: any, a2: any): any
	if action == "GetRandomCatalogPool" then
		return {
			Hair = fastPoolByCat.Hair or {},
			Tops = fastPoolByCat.Tops or {},
			Bottoms = fastPoolByCat.Bottoms or {},
			HeadNeck = fastPoolByCat.HeadNeck or {},
		}
	elseif action == "ApplySnapshotToModel" then
		local targetRig = a1 :: Model?
		local snap = a2
		if not targetRig or not targetRig.Parent then return false end
		local hum = targetRig:FindFirstChildOfClass("Humanoid")
		if not hum then return false end
		local d: HumanoidDescription
		local has3DFace = false
		if type(snap) == "table" and type(snap.Body) == "table" then
			local b = snap.Body
			d = Instance.new("HumanoidDescription")
			d.Torso = tonumber(b.T) or 86499666; d.LeftArm = tonumber(b.LA) or 83001137; d.RightArm = tonumber(b.RA) or 83001181
			d.LeftLeg = tonumber(b.LL) or 746826007; d.RightLeg = tonumber(b.RL) or 746825633
			d.Head = tonumber(b.Head) or 0; d.Face = tonumber(b.Face) or 0; d.Shirt = tonumber(b.Shirt) or 0; d.Pants = tonumber(b.Pants) or 0
			d.HeightScale = math.clamp(tonumber(b.H) or 1.02, 0.85, 1.18)
			d.WidthScale = math.clamp(tonumber(b.W) or 0.76, 0.65, 1.08)
			d.DepthScale = math.clamp(tonumber(b.D) or 0.76, 0.65, 1.08)
			d.BodyTypeScale = math.clamp(tonumber(b.BT) or 0.86, 0, 1)
			d.ProportionScale = math.clamp(tonumber(b.Pr) or 0.94, 0, 1)
			d.HeadScale = math.clamp(tonumber(b.HS) or 0.94, 0.55, 1.15)
			local okSk, sk = pcall(Color3.fromHex, tostring(b.SkinHex or "E8D4CE")); if not okSk then sk = Color3.fromHex("#E8D4CE") end
			local okTr, tr = pcall(Color3.fromHex, tostring(b.TorsoHex or b.SkinHex or "E8D4CE")); if not okTr then tr = sk end
			d.HeadColor = sk; d.LeftArmColor = sk; d.RightArmColor = sk; d.LeftLegColor = sk; d.RightLegColor = sk; d.TorsoColor = tr
			local accs = {}
			if type(snap.Accs) == "table" then
				for i, a in snap.Accs do
					local aid = tonumber(a.Id) or 0
					if aid > 0 then
						local atEnum = Enum.AccessoryType.Hat
						local okE, f = pcall(function() return (Enum.AccessoryType :: any)[tostring(a.AT or "Hat")] end)
						if okE and typeof(f) == "EnumItem" then atEnum = f :: Enum.AccessoryType end
						table.insert(accs, { AssetId = aid, AccessoryType = atEnum, IsLayered = a.Lay == true, Order = if a.Lay == true then i else nil })
					end
				end
			end
			d:SetAccessories(sanitizeAccs(accs), true)
			has3DFace = (d.Face == 0)
		else
			local npcD, is3D = buildRandomNpcDescription(false)
			d = npcD; has3DFace = is3D
		end
		sanitizeDesc(d)
		local okA = pcall(function() hum:ApplyDescription(d) end)
		d:Destroy()
		syncRigHeadVisibility(targetRig, has3DFace)
		targetRig:SetAttribute("RigVisualVersion", (tonumber(targetRig:GetAttribute("RigVisualVersion")) or 0) + 1)
		return okA
	elseif action == "RestyleNPC" then
		local targetRig = a1 :: Model?
		if not targetRig or not targetRig.Parent then return false end
		local hum = targetRig:FindFirstChildOfClass("Humanoid")
		local hrp = targetRig:FindFirstChild("HumanoidRootPart")
		if not hum or not hrp then return false end
		local baseCF = targetRig:GetAttribute("BaseCF")
		if typeof(baseCF) ~= "CFrame" then baseCF = (hrp :: BasePart).CFrame end
		local phone = targetRig:FindFirstChild("PhoneProp", true)
		if phone then phone.Parent = nil end
		local npcD, is3D = buildRandomNpcDescription(true)
		sanitizeDesc(npcD)
		local okA = pcall(function() hum:ApplyDescription(npcD) end)
		npcD:Destroy()
		syncRigHeadVisibility(targetRig, is3D)
		local newHrp = targetRig:FindFirstChild("HumanoidRootPart")
		if newHrp and newHrp:IsA("BasePart") then
			newHrp.Anchored = true
			targetRig:PivotTo(baseCF :: CFrame)
		end
		if phone and phone:IsA("BasePart") then
			local lh = targetRig.Parent and (targetRig:FindFirstChild("LeftHand") or targetRig:FindFirstChild("LeftUpperArm") or newHrp)
			if lh and lh:IsA("BasePart") then
				for _, w in phone:GetChildren() do if w:IsA("WeldConstraint") or w:IsA("Weld") then w:Destroy() end end
				phone.Anchored = false; phone.CanCollide = false; phone.Massless = true
				phone.CFrame = lh.CFrame * CFrame.new(0, -0.1, -0.35)
				phone.Parent = targetRig
				local wc = Instance.new("WeldConstraint"); wc.Name = "PhonePropWeld"; wc.Part0 = lh; wc.Part1 = phone; wc.Parent = phone
			else
				phone:Destroy()
			end
		end
		targetRig:SetAttribute("RigVisualVersion", (tonumber(targetRig:GetAttribute("RigVisualVersion")) or 0) + 1)
		return okA
	end
	local st = getState(p)
	if action == "SaveCurrentAsLastOutfit" then
		if not st.Model then return false end
		local snap = serializeOutfit(st, "LAST LOOK")
		fnData:Invoke("SaveLastOutfit", p, snap)
		return true
	elseif action == "BindFreshModel" then
		table.clear(st.Equipped); st.Desc:Destroy(); st.Desc = makeCleanDesc(); st.YawDeg = 0; st.ForceShowHead = false; st.Locked = false; st.Model = nil
		destroyPlayerModels(p.UserId); rebuildRig(p, st, true); return st.Model
	elseif action == "ClearModel" then destroyPlayerModels(p.UserId); st.Model = nil; return true
	elseif action == "GetCurrentModel" then return st.Model
	elseif action == "SetLocked" then st.Locked = a1 == true; if st.Locked and st.Model then st.YawDeg = 0; positionRig(st.Model, 0) end; return true
	elseif action == "GetEquippedMeta" then
		local meta, eqMap = {}, {}
		for k, e in st.Equipped do eqMap[k] = true; table.insert(meta, { AssetId = k, Name = e.Name, Category = e.Category, Tags = e.Tags, EdgeBonus = 8 }) end
		return meta, eqMap
	end
	return nil
end

task.spawn(function()
	task.wait(1.0)
	for _, c in { "Face", "Hair", "Tops", "Bottoms", "HeadNeck", "FaceAcc" } do
		pcall(runCatalogQuery, c, "", false); task.wait(0.85)
	end
end)

