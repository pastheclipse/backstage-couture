--!strict
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local evStartSession = Remotes:WaitForChild("StartSession") :: RemoteEvent
local evReturnMenu = Remotes:WaitForChild("ReturnToMenu") :: RemoteEvent
local evEquipAsset = Remotes:WaitForChild("EquipAsset") :: RemoteEvent
local evCustomizeBody = Remotes:WaitForChild("CustomizeBody") :: RemoteEvent
local evRotateModel = Remotes:WaitForChild("RotateModel") :: RemoteEvent
local evResetModel = Remotes:WaitForChild("ResetModel") :: RemoteEvent
local evRandomize = Remotes:WaitForChild("RandomizeLook") :: RemoteEvent
local evSubmitLook = Remotes:WaitForChild("SubmitLook") :: RemoteEvent
local evStateSync = Remotes:WaitForChild("StateSync") :: RemoteEvent

local fnSearchCatalog = Remotes:WaitForChild("SearchCatalog") :: RemoteFunction
local fnGetProg = Remotes:WaitForChild("GetProgression") :: RemoteFunction
local fnClaimDaily = Remotes:WaitForChild("ClaimDaily") :: RemoteFunction
local fnClaimQuest = Remotes:WaitForChild("ClaimQuest") :: RemoteFunction
local fnBuyStore = Remotes:WaitForChild("BuyStoreItem") :: RemoteFunction
local fnBuyStitch = Remotes:WaitForChild("BuyStitchItem") :: RemoteFunction
local fnEquipStitch = Remotes:WaitForChild("EquipStitchItem") :: RemoteFunction
local fnUseBoost = Remotes:WaitForChild("UseRoundBoost") :: RemoteFunction
local fnLookbook = Remotes:WaitForChild("LookbookAction") :: RemoteFunction
local fnGetLB = Remotes:WaitForChild("GetLeaderboard") :: RemoteFunction
local evSetMenuMode = Remotes:WaitForChild("SetMenuShowcaseMode") :: RemoteEvent

local sigCamPreset = GameConfig.GetClientSignal("Camera_SetPreset")
local sigCamZoom = GameConfig.GetClientSignal("Camera_Zoom")
local sigHideHud = GameConfig.GetClientSignal("UI_SetStudioVisible")
local sigShowMenu = GameConfig.GetClientSignal("UI_SetMenuVisible")
local sigOpenRewards = GameConfig.GetClientSignal("UI_OpenRewards")
local sigLangChanged = GameConfig.GetClientSignal("Settings_LangChanged")
local sigMusicChanged = GameConfig.GetClientSignal("Settings_MusicChanged")
local sigSettings = GameConfig.GetClientSignal("Settings_Updated")
local sigFade = GameConfig.GetClientSignal("Transition_Fade")

local C = {
	Void = Color3.fromHex("#08080A"), Ink = Color3.fromHex("#101014"), Surface = Color3.fromHex("#18181E"),
	SurfaceHi = Color3.fromHex("#24242D"), Plum = Color3.fromHex("#343440"), Crimson = Color3.fromHex("#FF2E5B"),
	CrimsonDark = Color3.fromHex("#2A161D"), Rose = Color3.fromHex("#FF6B8B"), Silver = Color3.fromHex("#A6A6B4"),
	Ivory = Color3.fromHex("#F6F5F2"), Gold = Color3.fromHex("#E8C987"), Mint = Color3.fromHex("#4AE3B5"),
	InkDark = Color3.fromHex("#0C0C10"),
}

local lang = "RU"
local LOC: { [string]: { [string]: string } } = {
	RU = {
		ISSUE = "ВЫПУСК №02  •  TOKYO ARASAKA EDITION", TAGLINE = "СОЗДАЙ ОБРАЗ. ПОКОРИ ПОДИУМ. СТАНЬ ИКОНОЙ.",
		M_PLAY = "01  /  СОЛО-ПОКАЗ (4 МИН)", M_ONLINE = "02  /  ОНЛАЙН-ШОУ (6 МИН)", M_TOP = "03  /  ЗАЛ СЛАВЫ (ТОП)", M_REW = "04  /  НАГРАДЫ И КВЕСТЫ", M_SHOP = "05  /  БУТИК STITCH & VIP", M_SET = "06  /  НАСТРОЙКИ",
		PASS_HDR = "ПРОПУСК СТИЛИСТА", SETTINGS = "НАСТРОЙКИ СИСТЕМЫ", REWARDS = "НАГРАДЫ И ЗАДАНИЯ", STORE = "БУТИК STITCH & VIP",
		BACK_MENU = "ВЫЙТИ В ГЛАВНОЕ МЕНЮ", LANG_LBL = "ЯЗЫК ИНТЕРФЕЙСА", LANG_VAL = "РУССКИЙ",
		GFX_LBL = "КАЧЕСТВО ГРАФИКИ", GFX3 = "УЛЬТРА", GFX2 = "СРЕДНЕЕ", GFX1 = "БЫСТРО",
		GRAIN_LBL = "ПЛЁНОЧНОЕ ЗЕРНО", MUSIC_LBL = "МУЗЫКА И ЗВУК", ON = "ВКЛ", OFF = "ВЫКЛ", SEARCH = "Поиск в каталоге Roblox...",
		SET_SEC_AUD = "01 // АУДИО", SET_SEC_GFX = "02 // ГРАФИКА И ОПТИМИЗАЦИЯ", SET_SEC_SYS = "03 // СИСТЕМА",
		MUS_VOL = "ГРОМКОСТЬ МУЗЫКИ", SFX_VOL = "ГРОМКОСТЬ ЭФФЕКТОВ", TRK_LBL = "ТРЕК ПОДИУМА",
		SHD_LBL = "ДИНАМИЧЕСКИЕ ТЕНИ", PFX_LBL = "BLOOM И РАЗМЫТИЕ (DOF)", PRT_LBL = "ЧАСТИЦЫ И СПЕЦЭФФЕКТЫ",
		CRD_LBL = "ЗРИТЕЛИ В ЗАЛЕ", CRD2 = "ВСЕ 27", CRD1 = "1-Й РЯД", CRD0 = "МИНИМУМ", RFL_LBL = "ОТРАЖЕНИЯ ПОДИУМА",
		GO = "НАЙТИ", CLEAR = "СНЯТЬ", HEAD_TOG = "ГОЛОВА", NEW_SHUF = "НОВЫЕ", RESET = "СБРОС", RANDOM = "СЛУЧАЙНЫЙ", RUNWAY = "НА ПОДИУМ →",
		SKIN = "ОТТЕНОК КОЖИ", TALL_P = "РОСТ +", TALL_M = "РОСТ −", WIDE_P = "ШИРИНА +", WIDE_M = "ШИРИНА −",
		LOADING = "Ищем...", FOUND = "Вещей: ", HINT = "ЛКМ / ПКМ — вращать 360°  •  Колёсико — зум",
		CAM_FULL = "ВЕСЬ", CAM_FACE = "ЛИЦО", CAM_UPPER = "ВЕРХ", CAM_LEGS = "НИЗ", CAM_RST = "СБРОС",
		DAILY = "7-ДНЕВНЫЙ КАЛЕНДАРЬ", QUESTS = "ЗАДАНИЯ", CLAIM = "ЗАБРАТЬ", CLAIMED = "ПОЛУЧЕНО", WAIT = "ЗАВТРА",
		BUY = "КУПИТЬ", OWNED = "АКТИВНО", EQUIP = "НАДЕТЬ",
		LOOKBOOK = "ЛУКБУК (ОБРАЗЫ)", SAVE = "СОХР", LOAD = "НАДЕТЬ", EMPTY_SLOT = "ПУСТО", PRO_LOCK = "ОТКРЫТЬ (+6)",
		CAT_Body = "ТЕЛО", CAT_Face = "ЛИЦО", CAT_Hair = "ВОЛОСЫ", CAT_Tops = "ВЕРХ", CAT_Bottoms = "НИЗ",
		CAT_Dresses = "ПЛАТЬЯ", CAT_FaceAcc = "ЛИЦО-АКС", CAT_HeadNeck = "ГОЛОВА", CAT_Extra = "ЭКСТРА",
	},
	EN = {
		ISSUE = "ISSUE NO.02  •  TOKYO ARASAKA EDITION", TAGLINE = "STYLE THE LOOK. OWN THE CATWALK. BECOME AN ICON.",
		M_PLAY = "01  /  SOLO CAREER (4 MIN)", M_ONLINE = "02  /  ONLINE SHOW (6 MIN)", M_TOP = "03  /  HALL OF FAME", M_REW = "04  /  REWARDS & QUESTS", M_SHOP = "05  /  STITCH BOUTIQUE & VIP", M_SET = "06  /  SETTINGS",
		PASS_HDR = "BACKSTAGE PRESS PASS", SETTINGS = "SYSTEM SETTINGS", REWARDS = "REWARDS & QUESTS", STORE = "STITCH BOUTIQUE & VIP",
		BACK_MENU = "MAIN MENU", LANG_LBL = "LANGUAGE", LANG_VAL = "ENGLISH",
		GFX_LBL = "GRAPHICS", GFX3 = "ULTRA", GFX2 = "MEDIUM", GFX1 = "FAST (FPS)",
		GRAIN_LBL = "FILM GRAIN", MUSIC_LBL = "MUSIC & SFX", ON = "ON", OFF = "OFF", SEARCH = "Search catalog...",
		SET_SEC_AUD = "01 // AUDIO", SET_SEC_GFX = "02 // GRAPHICS & FPS", SET_SEC_SYS = "03 // SYSTEM",
		MUS_VOL = "MUSIC VOLUME", SFX_VOL = "SFX VOLUME", TRK_LBL = "RUNWAY TRACK",
		SHD_LBL = "DYNAMIC SHADOWS", PFX_LBL = "BLOOM & DEPTH OF FIELD", PRT_LBL = "PARTICLES & STAGE FX",
		CRD_LBL = "RUNWAY CROWD", CRD2 = "ALL 27", CRD1 = "FRONT ROW", CRD0 = "MINIMAL", RFL_LBL = "RUNWAY REFLECTIONS",
		GO = "GO", CLEAR = "CLEAR", HEAD_TOG = "HEAD", NEW_SHUF = "NEW", RESET = "RESET", RANDOM = "RANDOM", RUNWAY = "TO RUNWAY →",
		SKIN = "SKIN TONE", TALL_P = "HEIGHT +", TALL_M = "HEIGHT −", WIDE_P = "WIDTH +", WIDE_M = "WIDTH −",
		LOADING = "Loading...", FOUND = "Items: ", HINT = "DRAG TO ORBIT 360°  •  SCROLL TO ZOOM",
		CAM_FULL = "FULL", CAM_FACE = "FACE", CAM_UPPER = "TOP", CAM_LEGS = "LEGS", CAM_RST = "RESET",
		DAILY = "7-DAY CALENDAR", QUESTS = "QUESTS", CLAIM = "CLAIM", CLAIMED = "CLAIMED", WAIT = "TOMORROW",
		BUY = "BUY", OWNED = "ACTIVE", EQUIP = "EQUIP",
		LOOKBOOK = "LOOKBOOK (SAVED)", SAVE = "SAVE", LOAD = "LOAD", EMPTY_SLOT = "EMPTY", PRO_LOCK = "UNLOCK (+6)",
		CAT_Body = "BODY", CAT_Face = "FACE", CAT_Hair = "HAIR", CAT_Tops = "TOPS", CAT_Bottoms = "BOTTOMS",
		CAT_Dresses = "DRESSES", CAT_FaceAcc = "FACE ACC", CAT_HeadNeck = "HEAD", CAT_Extra = "EXTRA",
	},
}
local function T(k: string): string return (LOC[lang] and LOC[lang][k]) or k end
local function corner(p: GuiObject, r: number) local c = Instance.new("UICorner", p); c.CornerRadius = UDim.new(0, r); return c end
local function stroke(p: GuiObject, col: Color3, th: number?, tr: number?): UIStroke
	local s = Instance.new("UIStroke", p); s.Color = col; s.Thickness = th or 1; s.Transparency = tr or 0; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; return s
end
local function pillBtn(txt: string, sz: UDim2, bg: Color3, borderCol: Color3?, r: number?): TextButton
	local b = Instance.new("TextButton"); b.Size = sz; b.BackgroundColor3 = bg; b.Text = txt; b.Font = Enum.Font.Montserrat; b.TextSize = 11; b.TextColor3 = C.Ivory; b.AutoButtonColor = false
	corner(b, r or 8); local st = stroke(b, borderCol or C.Plum, 1, 0.25); local base = bg
	b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.14), { BackgroundColor3 = base:Lerp(C.Ivory, 0.14) }):Play(); TweenService:Create(st, TweenInfo.new(0.14), { Color = C.Ivory, Transparency = 0 }):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.18), { BackgroundColor3 = base }):Play(); TweenService:Create(st, TweenInfo.new(0.18), { Color = borderCol or C.Plum, Transparency = 0.25 }):Play() end)
	return b
end

local function edBtn(txt: string, sz: UDim2, bg: Color3, accentCol: Color3?, r: number?, accentSide: string?): TextButton
	local acc = accentCol or C.Crimson
	local b = Instance.new("TextButton"); b.Size = sz; b.BackgroundColor3 = bg; b.Text = txt; b.Font = Enum.Font.Montserrat; b.TextSize = 11; b.TextColor3 = C.Ivory; b.AutoButtonColor = false; b.BorderSizePixel = 0
	corner(b, r or 5); local st = stroke(b, acc, 1, 0.35)
	if accentSide == "LEFT" then
		local bar = Instance.new("Frame", b); bar.Name = "AccentBar"; bar.Size = UDim2.new(0, 3, 1, -8); bar.Position = UDim2.fromOffset(0, 4); bar.BackgroundColor3 = acc; bar.BorderSizePixel = 0
	elseif accentSide == "BOTTOM" then
		local bar = Instance.new("Frame", b); bar.Name = "AccentBar"; bar.Size = UDim2.new(1, -6, 0, 2); bar.Position = UDim2.new(0, 3, 1, -2); bar.BackgroundColor3 = acc; bar.BorderSizePixel = 0
	end
	b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.08 }):Play(); TweenService:Create(st, TweenInfo.new(0.12), { Color = C.Ivory, Transparency = 0 }):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.16), { BackgroundTransparency = 0 }):Play(); TweenService:Create(st, TweenInfo.new(0.16), { Color = acc, Transparency = 0.35 }):Play() end)
	return b
end

local topInsetY = math.max(56, GuiService:GetGuiInset().Y + 4)
local oldG = playerGui:FindFirstChild("BackstageUI"); if oldG then oldG:Destroy() end
local gui = Instance.new("ScreenGui"); gui.Name = "BackstageUI"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.DisplayOrder = 10; gui.Parent = playerGui

local dither = Instance.new("ImageLabel", gui)
dither.Size = UDim2.fromScale(1, 1); dither.BackgroundTransparency = 1; dither.Image = GameConfig.Assets.DitherGrainTexture
dither.ScaleType = Enum.ScaleType.Tile; dither.TileSize = UDim2.fromOffset(128, 128); dither.ResampleMode = Enum.ResamplerMode.Pixelated
dither.ImageTransparency = 0.92; dither.ZIndex = 100; dither.Active = false; dither.Interactable = false

local toast = Instance.new("TextLabel", gui)
toast.Size = UDim2.fromOffset(360, 38); toast.Position = UDim2.new(0.5, 0, 0, topInsetY + 6); toast.AnchorPoint = Vector2.new(0.5, 0)
toast.BackgroundColor3 = C.Crimson; toast.TextColor3 = C.Ivory; toast.Font = Enum.Font.Montserrat; toast.TextSize = 12; toast.Visible = false; toast.ZIndex = 95
corner(toast, 19); stroke(toast, C.Ivory, 1.2)
local toastTok = 0
local function showToast(msg: string) toastTok += 1; local mt = toastTok; toast.Text = "★  " .. msg; toast.Visible = true; task.delay(2.4, function() if toastTok == mt then toast.Visible = false end end) end

local activeTwistId = "NONE"
local lastEquippedCosmetics: { [string]: string }? = nil
local function applyActiveFilter()
	local flId = if lastEquippedCosmetics and lastEquippedCosmetics.Filters then lastEquippedCosmetics.Filters else "raw_studio"
	GameConfig.GetClientSignal("Filter_Changed"):Fire(activeTwistId, flId)
	local cc = Lighting:FindFirstChild("EditorialCC")
	if not cc or not cc:IsA("ColorCorrectionEffect") then return end
	if activeTwistId == "MONOCHROME" then
		cc.Saturation = -0.92; cc.Contrast = 0.14; cc.Brightness = 0.03; cc.TintColor = Color3.fromRGB(246, 246, 252)
		return
	end
	for _, fl in GameConfig.Progression.Shop.Filters do
		if fl.Id == flId then cc.Saturation = fl.Sat; cc.Contrast = fl.Con; cc.Brightness = fl.Bri; cc.TintColor = fl.Tint; break end
	end
end

local applyBackstageAtelierLook: () -> ()
do
	local curV, curT = "TOKYO", "GOTH"
	applyBackstageAtelierLook = function()
		local studio = workspace:FindFirstChild("BackstageStudio")
		if not studio then return end
		local eqBd = if lastEquippedCosmetics then lastEquippedCosmetics.Backdrops else "backstage_noir"
		local pal: any = nil
		if eqBd and eqBd ~= "backstage_noir" then
			for _, bd in GameConfig.Progression.Shop.Backdrops do
				if bd.Id == eqBd then pal = { Wall = bd.Wall, Accent = bd.Accent, Key = bd.Key, Rim = bd.Rim, WinSky = bd.Accent }; break end
			end
		end
		if not pal then
			local base = (GameConfig.VenueStudioPalettes and GameConfig.VenueStudioPalettes[curV]) or {
				Wall = Color3.fromRGB(182, 168, 152), Accent = Color3.fromRGB(160, 146, 130), Trim = Color3.fromRGB(218, 184, 118),
				Floor = Color3.fromRGB(168, 156, 142), WinSky = Color3.fromRGB(214, 178, 148),
				Key = Color3.fromRGB(255, 240, 224), Rim = Color3.fromRGB(255, 222, 186), Fill = Color3.fromRGB(240, 224, 212),
			}
			local tv = GameConfig.GetThemeVisual(curT)
			pal = {
				Wall = base.Wall, Accent = base.Accent, Trim = base.Trim, Floor = base.Floor,
				WinSky = base.WinSky:Lerp(tv.Neon, 0.20),
				Key = base.Key, Rim = base.Rim:Lerp(tv.Rim, 0.28), Fill = base.Fill,
			}
		end
		local ti = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local decor = studio:FindFirstChild("StudioDecor")
		if decor then
			for _, p in decor:GetDescendants() do
				if p:IsA("BasePart") then
					local n = p.Name
					if string.find(n, "Wall") or n == "BackdropCenter" or n == "ArchPanel" or n == "ArchPanelSemi" then
						TweenService:Create(p, ti, { Color = pal.Wall }):Play()
					elseif string.find(n, "Wainscot") or string.find(n, "Curtain") or string.find(n, "Pilaster") then
						TweenService:Create(p, ti, { Color = pal.Accent }):Play()
					elseif pal.Trim and (string.find(n, "Gold") or string.find(n, "Crown") or string.find(n, "CeilTrim") or string.find(n, "ArchRib") or n == "ArchSpringline") then
						TweenService:Create(p, ti, { Color = pal.Trim }):Play()
					elseif pal.Floor and n == "Floor" then
						TweenService:Create(p, ti, { Color = pal.Floor }):Play()
					elseif pal.WinSky and string.find(n, "WinSky") then
						TweenService:Create(p, ti, { Color = pal.WinSky }):Play()
					end
				end
			end
		end
		local function twL(pn: string, col: Color3?)
			if not col then return end
			local prt = studio:FindFirstChild(pn); local lt = prt and prt:FindFirstChildWhichIsA("Light")
			if lt then TweenService:Create(lt, ti, { Color = col }):Play() end
		end
		twL("KeyLightPart", pal.Key); twL("RimLightPart", pal.Rim); twL("LavenderFillPart", pal.Fill or pal.Rim); twL("RoomFillLight", pal.Key)
	end
	GameConfig.GetClientSignal("Studio_ThemeSync").Event:Connect(function(vId: string, tId: string)
		curV = tostring(vId or "TOKYO")
		curT = tostring(tId or "GOTH")
		applyBackstageAtelierLook()
	end)
end

local function applyCosmeticsVisuals(eq: { [string]: string }?)
	if not eq then return end
	lastEquippedCosmetics = eq
	applyBackstageAtelierLook()
	applyActiveFilter()
end

-- 1. ГЛАВНОЕ МЕНЮ
local menuScreen = Instance.new("Frame", gui); menuScreen.Size = UDim2.fromScale(1, 1); menuScreen.BackgroundTransparency = 1; menuScreen.ZIndex = 20
do
	local vigLeft = Instance.new("Frame", menuScreen); vigLeft.Size = UDim2.new(0.56, 0, 1, 0); vigLeft.BackgroundColor3 = C.Void; vigLeft.BorderSizePixel = 0
	local vg = Instance.new("UIGradient", vigLeft); vg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.55, 0.25), NumberSequenceKeypoint.new(1, 1) })
	local lineL = Instance.new("Frame", menuScreen); lineL.Size = UDim2.new(0, 2, 0.72, 0); lineL.Position = UDim2.new(0.032, 0, 0.52, 0); lineL.AnchorPoint = Vector2.new(0, 0.5); lineL.BackgroundColor3 = C.Crimson; lineL.BorderSizePixel = 0
end

local passCard = Instance.new("Frame", menuScreen); passCard.Size = UDim2.fromOffset(265, 74); passCard.Position = UDim2.new(1, -24, 0, topInsetY + 6); passCard.AnchorPoint = Vector2.new(1, 0); passCard.BackgroundColor3 = C.Ink; passCard.BackgroundTransparency = 0; corner(passCard, 10); stroke(passCard, C.Gold, 1.2, 0.25)
do local pStr = Instance.new("Frame", passCard); pStr.Size = UDim2.new(0, 5, 1, -16); pStr.Position = UDim2.fromOffset(8, 8); pStr.BackgroundColor3 = C.Gold; pStr.BorderSizePixel = 0; corner(pStr, 3) end
local passHdr = Instance.new("TextLabel", passCard); passHdr.Size = UDim2.new(1, -28, 0, 14); passHdr.Position = UDim2.fromOffset(22, 8); passHdr.BackgroundTransparency = 1; passHdr.TextXAlignment = Enum.TextXAlignment.Left; passHdr.Font = Enum.Font.Nunito; passHdr.TextSize = 10; passHdr.TextColor3 = C.Silver
local passRank = Instance.new("TextLabel", passCard); passRank.Size = UDim2.new(1, -28, 0, 22); passRank.Position = UDim2.fromOffset(22, 23); passRank.BackgroundTransparency = 1; passRank.TextXAlignment = Enum.TextXAlignment.Left; passRank.Font = Enum.Font.Montserrat; passRank.TextSize = 13; passRank.TextColor3 = C.Ivory
local passStitch = Instance.new("TextLabel", passCard); passStitch.Size = UDim2.new(1, -28, 0, 18); passStitch.Position = UDim2.fromOffset(22, 47); passStitch.BackgroundTransparency = 1; passStitch.TextXAlignment = Enum.TextXAlignment.Left; passStitch.Font = Enum.Font.Montserrat; passStitch.TextSize = 12; passStitch.TextColor3 = C.Gold

local menuWrap = Instance.new("Frame", menuScreen); menuWrap.Size = UDim2.new(0, 420, 0, 500); menuWrap.Position = UDim2.new(0.05, 0, 0.52, 0); menuWrap.AnchorPoint = Vector2.new(0, 0.5); menuWrap.BackgroundTransparency = 1
local issuePill = Instance.new("TextLabel", menuWrap); issuePill.AutomaticSize = Enum.AutomaticSize.X; issuePill.Size = UDim2.fromOffset(0, 22); issuePill.BackgroundColor3 = C.Ivory; issuePill.TextColor3 = C.InkDark; issuePill.Font = Enum.Font.Montserrat; issuePill.TextSize = 10; corner(issuePill, 3)
do local ipPad = Instance.new("UIPadding", issuePill); ipPad.PaddingLeft, ipPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10) end
do local bigTitle = Instance.new("TextLabel", menuWrap); bigTitle.Size = UDim2.new(1, 0, 0, 120); bigTitle.Position = UDim2.fromOffset(0, 28); bigTitle.BackgroundTransparency = 1; bigTitle.TextXAlignment = Enum.TextXAlignment.Left; bigTitle.Font = Enum.Font.Montserrat; bigTitle.TextSize = 52; bigTitle.LineHeight = 0.90; bigTitle.TextColor3 = C.Ivory; bigTitle.Text = "BACKSTAGE\nCOUTURE" end
local tagline = Instance.new("TextLabel", menuWrap); tagline.Size = UDim2.new(1, 0, 0, 20); tagline.Position = UDim2.fromOffset(2, 152); tagline.BackgroundTransparency = 1; tagline.TextXAlignment = Enum.TextXAlignment.Left; tagline.Font = Enum.Font.Montserrat; tagline.TextSize = 10; tagline.TextColor3 = C.Silver

local function menuNavItem(yPos: number, isHero: boolean, accent: Color3): TextButton
	local holder = Instance.new("Frame", menuWrap); holder.Size = UDim2.new(0, if isHero then 352 else 318, 0, if isHero then 48 else 40); holder.Position = UDim2.fromOffset(0, yPos); holder.BackgroundTransparency = 1
	local b = Instance.new("TextButton", holder); b.Size = UDim2.fromScale(1, 1); b.BackgroundColor3 = if isHero then C.Ivory else C.Ink; b.BackgroundTransparency = if isHero then 0 else 0.14
	b.TextXAlignment = Enum.TextXAlignment.Left; b.Font = Enum.Font.Montserrat; b.TextSize = if isHero then 14 else 12; b.TextColor3 = if isHero then C.InkDark else C.Ivory; b.AutoButtonColor = false; corner(b, 4)
	local bPad = Instance.new("UIPadding", b); bPad.PaddingLeft = UDim.new(0, 18)
	local bar = Instance.new("Frame", b); bar.Size = UDim2.new(0, 3, 1, -12); bar.Position = UDim2.new(0, -10, 0.5, 0); bar.AnchorPoint = Vector2.new(0, 0.5); bar.BackgroundColor3 = accent; bar.BorderSizePixel = 0
	local st = stroke(b, if isHero then C.Gold else accent, if isHero then 1.4 else 1, if isHero then 0.1 else 0.45)
	b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.16, Enum.EasingStyle.Quint), { Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 0 }):Play(); TweenService:Create(st, TweenInfo.new(0.16), { Transparency = 0, Color = if isHero then C.Gold else C.Ivory }):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.20, Enum.EasingStyle.Quint), { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = if isHero then 0 else 0.14 }):Play(); TweenService:Create(st, TweenInfo.new(0.20), { Transparency = if isHero then 0.1 else 0.45, Color = if isHero then C.Gold else accent }):Play() end)
	return b
end
local btnPlay = menuNavItem(184, true, C.Crimson)
local btnOnline = menuNavItem(240, false, C.Gold)
local btnMenuTop = menuNavItem(286, false, C.Gold)
local btnMenuRew = menuNavItem(332, false, C.Crimson)
local btnMenuShop = menuNavItem(378, false, C.Silver)
local btnMenuSet = menuNavItem(424, false, C.Plum)

local menuShowcaseMode = "RANDOM"
local VENUE_MODES = { "AUTO", "TOKYO", "PARIS", "MILAN", "CATHEDRAL" }
local venueOverrideIdx = 1
local btnVenueMode = edBtn("", UDim2.fromOffset(258, 34), C.Ink, C.Crimson, 4, "LEFT")
btnVenueMode.Position = UDim2.new(1, -24, 1, -64); btnVenueMode.AnchorPoint = Vector2.new(1, 1); btnVenueMode.TextSize = 10; btnVenueMode.Parent = menuScreen
local rebuildTheme: () -> ()
local function updateVenueBtn()
	local m = VENUE_MODES[venueOverrideIdx] or "AUTO"
	if m == "AUTO" then
		btnVenueMode.Text = if lang == "RU" then "ПОДИУМ: АВТО (ПО ТЕМЕ)" else "RUNWAY: AUTO (BY THEME)"
	else
		local vn = GameConfig.Venues[m]
		local nm = if vn then (if lang == "RU" then vn.NameRU else vn.NameEN) else m
		btnVenueMode.Text = (if lang == "RU" then "ПОДИУМ: " else "RUNWAY: ") .. nm
	end
end
btnVenueMode.Activated:Connect(function()
	venueOverrideIdx = (venueOverrideIdx % #VENUE_MODES) + 1
	updateVenueBtn()
	GameConfig.GetClientSignal("Venue_Override"):Fire(VENUE_MODES[venueOverrideIdx])
	if rebuildTheme then rebuildTheme() end
end)

local btnShowcaseMode = edBtn("ВИТРИНА: СЛУЧАЙНЫЙ ОБРАЗ", UDim2.fromOffset(258, 34), C.Ink, C.Gold, 4, "LEFT")
btnShowcaseMode.Position = UDim2.new(1, -24, 1, -22); btnShowcaseMode.AnchorPoint = Vector2.new(1, 1); btnShowcaseMode.TextSize = 10; btnShowcaseMode.Parent = menuScreen
local function updateShowcaseBtn()
	if menuShowcaseMode == "LAST" then
		btnShowcaseMode.Text = if lang == "RU" then "ВИТРИНА: МОЙ ПОСЛЕДНИЙ ОБРАЗ" else "SHOWCASE: MY LAST LOOK"
	else
		btnShowcaseMode.Text = if lang == "RU" then "ВИТРИНА: СЛУЧАЙНЫЙ ОБРАЗ" else "SHOWCASE: RANDOM LOOK"
	end
end
btnShowcaseMode.Activated:Connect(function()
	menuShowcaseMode = if menuShowcaseMode == "RANDOM" then "LAST" else "RANDOM"
	updateShowcaseBtn()
	evSetMenuMode:FireServer(menuShowcaseMode)
end)

-- 2. МОДАЛКИ (sharp editorial atelier style)
local function createModal(w: number, h: number): (Frame, ScrollingFrame, TextLabel, () -> ())
	local bg = Instance.new("Frame", gui); bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = C.Void; bg.BackgroundTransparency = 1; bg.Visible = false; bg.ZIndex = 70
	local box = Instance.new("Frame", bg); box.Size = UDim2.fromOffset(w, h); box.Position = UDim2.fromScale(0.5, 0.5); box.AnchorPoint = Vector2.new(0.5, 0.5); box.BackgroundColor3 = C.Ink; box.ClipsDescendants = true; corner(box, 6); stroke(box, C.Plum, 1.2, 0.15)
	local tlA = Instance.new("Frame", box); tlA.Size = UDim2.new(0.72, 0, 0, 3); tlA.BackgroundColor3 = C.Crimson; tlA.BorderSizePixel = 0
	local tlB = Instance.new("Frame", box); tlB.Size = UDim2.new(0.28, 0, 0, 3); tlB.Position = UDim2.new(0.72, 0, 0, 0); tlB.BackgroundColor3 = C.Gold; tlB.BorderSizePixel = 0
	local hdr = Instance.new("Frame", box); hdr.Size = UDim2.new(1, 0, 0, 56); hdr.Position = UDim2.fromOffset(0, 3); hdr.BackgroundColor3 = C.Surface; hdr.BorderSizePixel = 0
	local sub = Instance.new("TextLabel", hdr); sub.Size = UDim2.new(1, -72, 0, 14); sub.Position = UDim2.fromOffset(18, 9); sub.BackgroundTransparency = 1; sub.TextXAlignment = Enum.TextXAlignment.Left; sub.Font = Enum.Font.Montserrat; sub.TextSize = 9; sub.TextColor3 = C.Gold; sub.Text = "BACKSTAGE COUTURE  //  ATELIER"
	local title = Instance.new("TextLabel", hdr); title.Size = UDim2.new(1, -72, 0, 26); title.Position = UDim2.fromOffset(18, 23); title.BackgroundTransparency = 1; title.TextXAlignment = Enum.TextXAlignment.Left; title.Font = Enum.Font.Montserrat; title.TextSize = 17; title.TextColor3 = C.Ivory
	local hdrLine = Instance.new("Frame", hdr); hdrLine.Size = UDim2.new(1, 0, 0, 1); hdrLine.Position = UDim2.new(0, 0, 1, -1); hdrLine.BackgroundColor3 = C.Plum; hdrLine.BorderSizePixel = 0
	local closeB = edBtn("X", UDim2.fromOffset(32, 32), C.SurfaceHi, C.Silver, 4); closeB.TextSize = 13; closeB.Position = UDim2.new(1, -14, 0.5, 0); closeB.AnchorPoint = Vector2.new(1, 0.5); closeB.Parent = hdr
	closeB.Activated:Connect(function() bg.Visible = false end)
	local body = Instance.new("ScrollingFrame", box); body.Size = UDim2.new(1, -28, 1, -72); body.Position = UDim2.fromOffset(14, 65); body.BackgroundTransparency = 1; body.ScrollBarThickness = 3; body.ScrollBarImageColor3 = C.Crimson; body.CanvasSize = UDim2.fromOffset(0, 0); body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	return bg, body, title, function()
		bg.BackgroundTransparency = 1; box.Position = UDim2.fromScale(0.5, 0.53); bg.Visible = true
		TweenService:Create(bg, TweenInfo.new(0.2), { BackgroundTransparency = 0.36 }):Play()
		TweenService:Create(box, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	end
end

local curState = { Stitch = 200, Level = 1, RankRU = "СТАЖЁР", RankEN = "INTERN", IsVIP = false, RankMult = 1.0, PrestigeStars = 0 }
local hudWallet: TextLabel
local function updateWallet()
	local rName = if lang == "RU" then curState.RankRU else curState.RankEN
	local starsStr = if curState.PrestigeStars > 0 then (" " .. string.rep("★", math.min(5, curState.PrestigeStars))) else ""
	local vipTag = if curState.IsVIP then "[VIP] " else ""
	local multTag = if curState.RankMult > 1.01 then string.format(" (x%.2f)", curState.RankMult) else ""
	if hudWallet then hudWallet.Text = string.format("%sL%d · ★%d", if curState.IsVIP then "VIP " else "", curState.Level, curState.Stitch) end
	passRank.Text = string.format("%sLVL %d · %s%s", vipTag, curState.Level, rName, starsStr)
	passStitch.Text = string.format("★ %d STITCH%s", curState.Stitch, multTag)
end

local modalTok = { rew = 0, shop = 0, lb = 0, look = 0 }
local rewModal, rewBody, rewTitle, openRew = createModal(600, 512)
do local rewList = Instance.new("UIListLayout", rewBody); rewList.Padding = UDim.new(0, 8); rewList.SortOrder = Enum.SortOrder.LayoutOrder end
local function refreshRewards()
	modalTok.rew += 1; local myTok = modalTok.rew
	for _, ch in rewBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
	rewTitle.Text = T("REWARDS")
	local ll = Instance.new("TextLabel", rewBody); ll.LayoutOrder = 1; ll.Size = UDim2.new(1, 0, 0, 28); ll.BackgroundTransparency = 1; ll.Font = Enum.Font.Montserrat; ll.TextSize = 12; ll.TextColor3 = C.Silver; ll.Text = "..."
	task.spawn(function()
		local ok, data = pcall(function() return fnGetProg:InvokeServer() end)
		if myTok ~= modalTok.rew then return end
		for _, ch in rewBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
		if not ok or type(data) ~= "table" or type(data.Profile) ~= "table" then return end
		local prof = data.Profile
		curState.Stitch = prof.Stitch or 200; curState.Level = prof.Level or 1; curState.RankRU = prof.RankRU or "СТАЖЁР"; curState.RankEN = prof.RankEN or "INTERN"; curState.RankMult = prof.RankMult or 1; curState.PrestigeStars = prof.PrestigeStars or 0; curState.IsVIP = prof.OwnedPasses and prof.OwnedPasses.VIP == true
		updateWallet()

		-- 1. Rank hero card with real XP bar
		local rc = Instance.new("Frame", rewBody); rc.LayoutOrder = 1; rc.Size = UDim2.new(1, 0, 0, 76); rc.BackgroundColor3 = C.SurfaceHi; corner(rc, 5); stroke(rc, C.Gold, 1.1, 0.25)
		local rBar = Instance.new("Frame", rc); rBar.Size = UDim2.new(0, 4, 1, 0); rBar.BackgroundColor3 = C.Gold; rBar.BorderSizePixel = 0
		local rl = Instance.new("TextLabel", rc); rl.Size = UDim2.new(1, -28, 0, 22); rl.Position = UDim2.fromOffset(16, 10); rl.BackgroundTransparency = 1; rl.TextXAlignment = Enum.TextXAlignment.Left; rl.Font = Enum.Font.Montserrat; rl.TextSize = 13; rl.TextColor3 = C.Gold; rl.Text = string.format("LVL %d · %s  (x%.2f STITCH)", prof.Level or 1, if lang == "RU" then prof.RankRU else prof.RankEN, prof.RankMult or 1)
		local xl = Instance.new("TextLabel", rc); xl.Size = UDim2.new(1, -28, 0, 16); xl.Position = UDim2.fromOffset(16, 33); xl.BackgroundTransparency = 1; xl.TextXAlignment = Enum.TextXAlignment.Left; xl.Font = Enum.Font.Nunito; xl.TextSize = 11; xl.TextColor3 = C.Silver
		local curXP, nextXP = tonumber(prof.XP) or 0, math.max(tonumber(prof.NextLevelXP) or 180, 1)
		xl.Text = string.format(if lang == "RU" then "XP: %d / %d  •  Показов: %d  •  Рекорд: %d%%" else "XP: %d / %d  •  Shows: %d  •  Best: %d%%", curXP, nextXP, prof.ShowsCompleted or 0, prof.BestOverall or 0)
		local xpTr = Instance.new("Frame", rc); xpTr.Size = UDim2.new(1, -30, 0, 7); xpTr.Position = UDim2.fromOffset(16, 56); xpTr.BackgroundColor3 = C.Void; xpTr.BorderSizePixel = 0; corner(xpTr, 3)
		local xpFl = Instance.new("Frame", xpTr); xpFl.Size = UDim2.fromScale(math.clamp(curXP / nextXP, 0.03, 1), 1); xpFl.BackgroundColor3 = C.Crimson; xpFl.BorderSizePixel = 0; corner(xpFl, 3)

		-- 2. 7-Day Calendar section
		local dt = Instance.new("TextLabel", rewBody); dt.LayoutOrder = 2; dt.Size = UDim2.new(1, 0, 0, 18); dt.BackgroundTransparency = 1; dt.TextXAlignment = Enum.TextXAlignment.Left; dt.Font = Enum.Font.Montserrat; dt.TextSize = 10; dt.TextColor3 = C.Gold; dt.Text = "01 // " .. T("DAILY")
		local dRow = Instance.new("Frame", rewBody); dRow.LayoutOrder = 3; dRow.Size = UDim2.new(1, 0, 0, 76); dRow.BackgroundTransparency = 1
		local dG = Instance.new("UIGridLayout", dRow); dG.CellSize = UDim2.new(0.134, 0, 1, 0); dG.CellPadding = UDim2.fromOffset(5, 0)
		for day = 1, 7 do
			local isCur = day == data.NextDailyDay
			local isDone = day < data.NextDailyDay
			local isJackpot = (day == 7)
			local cell = Instance.new("Frame", dRow)
			cell.BackgroundColor3 = if isCur and data.CanClaimDaily then C.Crimson elseif isDone then C.SurfaceHi elseif isJackpot then C.SurfaceHi else C.Surface
			corner(cell, 5); stroke(cell, if isCur or isJackpot then C.Gold elseif isDone then C.Mint else C.Plum, if isCur or isJackpot then 1.4 else 1)
			local dl = Instance.new("TextLabel", cell); dl.Size = UDim2.new(1, 0, 0, 18); dl.Position = UDim2.fromOffset(0, 7); dl.BackgroundTransparency = 1; dl.Font = Enum.Font.Montserrat; dl.TextSize = 9; dl.TextColor3 = if isJackpot then C.Gold else C.Silver; dl.Text = "DAY " .. day
			local vl = Instance.new("TextLabel", cell); vl.Size = UDim2.new(1, 0, 0, 28); vl.Position = UDim2.fromOffset(0, 26); vl.BackgroundTransparency = 1; vl.Font = Enum.Font.Montserrat; vl.TextSize = 13; vl.TextColor3 = if isJackpot then C.Gold else C.Ivory; vl.Text = "+" .. GameConfig.DailyRewards[day]
			local st = Instance.new("TextLabel", cell); st.Size = UDim2.new(1, 0, 0, 14); st.Position = UDim2.fromOffset(0, 56); st.BackgroundTransparency = 1; st.Font = Enum.Font.Nunito; st.TextSize = 9; st.TextColor3 = if isDone then C.Mint else C.Gold
			st.Text = if isDone then "✓" elseif isCur and data.CanClaimDaily then "★" else ""
		end
		local cBtn = edBtn(if data.CanClaimDaily then T("CLAIM") .. " — DAY " .. data.NextDailyDay else T("WAIT"), UDim2.new(1, 0, 0, 36), if data.CanClaimDaily then C.Crimson else C.Surface, if data.CanClaimDaily then C.Gold else C.Plum, 4, "LEFT"); cBtn.LayoutOrder = 4; cBtn.Parent = rewBody
		cBtn.Activated:Connect(function() local cOk, msg = fnClaimDaily:InvokeServer(); showToast(tostring(msg)); if cOk then refreshRewards() end end)

		-- 3. Quests section with mini progress bars
		local qt = Instance.new("TextLabel", rewBody); qt.LayoutOrder = 5; qt.Size = UDim2.new(1, 0, 0, 18); qt.BackgroundTransparency = 1; qt.TextXAlignment = Enum.TextXAlignment.Left; qt.Font = Enum.Font.Montserrat; qt.TextSize = 10; qt.TextColor3 = C.Gold; qt.Text = "02 // " .. T("QUESTS")
		for idx, q in GameConfig.Quests do
			local cur = tonumber(prof[q.StatKey]) or 0; local done = cur >= q.Target; local claimed = prof.ClaimedQuests and prof.ClaimedQuests[q.Id] == true
			local barCol = if claimed then C.Mint elseif done then C.Gold else C.Plum
			local row = Instance.new("Frame", rewBody); row.LayoutOrder = 5 + idx; row.Size = UDim2.new(1, 0, 0, 66); row.BackgroundColor3 = C.Surface; corner(row, 5); stroke(row, if done and not claimed then C.Gold else C.Plum, 1, 0.25)
			local sBar = Instance.new("Frame", row); sBar.Size = UDim2.new(0, 4, 1, 0); sBar.BackgroundColor3 = barCol; sBar.BorderSizePixel = 0
			local ql = Instance.new("TextLabel", row); ql.Size = UDim2.new(1, -138, 0, 20); ql.Position = UDim2.fromOffset(14, 7); ql.BackgroundTransparency = 1; ql.TextXAlignment = Enum.TextXAlignment.Left; ql.Font = Enum.Font.Montserrat; ql.TextSize = 12; ql.TextColor3 = C.Ivory; ql.Text = if lang == "RU" then q.TitleRU else q.TitleEN
			local sl = Instance.new("TextLabel", row); sl.Size = UDim2.new(1, -138, 0, 16); sl.Position = UDim2.fromOffset(14, 27); sl.BackgroundTransparency = 1; sl.TextXAlignment = Enum.TextXAlignment.Left; sl.Font = Enum.Font.Nunito; sl.TextSize = 10; sl.TextColor3 = C.Gold; sl.Text = string.format("%d/%d  •  +%d STITCH  +%d XP", math.min(cur, q.Target), q.Target, q.RewardStitch, q.RewardXP)
			local qTr = Instance.new("Frame", row); qTr.Size = UDim2.new(1, -142, 0, 5); qTr.Position = UDim2.fromOffset(14, 49); qTr.BackgroundColor3 = C.Void; qTr.BorderSizePixel = 0; corner(qTr, 2)
			local qFl = Instance.new("Frame", qTr); qFl.Size = UDim2.fromScale(math.clamp(cur / math.max(q.Target, 1), 0.04, 1), 1); qFl.BackgroundColor3 = barCol; qFl.BorderSizePixel = 0; corner(qFl, 2)
			local qb = edBtn(if claimed then T("CLAIMED") elseif done then T("CLAIM") else string.format("%d/%d", math.min(cur, q.Target), q.Target), UDim2.fromOffset(106, 30), if done and not claimed then C.Crimson elseif claimed then C.SurfaceHi else C.Ink, if done and not claimed then C.Gold elseif claimed then C.Mint else C.Plum, 4); qb.TextSize = 10; qb.Position = UDim2.new(1, -12, 0.5, 0); qb.AnchorPoint = Vector2.new(1, 0.5); qb.Parent = row
			if done and not claimed then qb.Activated:Connect(function() local qOk, msg = fnClaimQuest:InvokeServer(q.Id); showToast(tostring(msg)); if qOk then refreshRewards() end end) end
		end
	end)
end

local shopModal, shopBody, shopTitle, openShop = createModal(620, 520)
do local shopList = Instance.new("UIListLayout", shopBody); shopList.Padding = UDim.new(0, 8); shopList.SortOrder = Enum.SortOrder.LayoutOrder end
local activeShopTab = "Poses"
local function refreshShop()
	modalTok.shop += 1; local myTok = modalTok.shop
	for _, ch in shopBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
	shopTitle.Text = T("STORE")
	task.spawn(function()
		local ok, data = pcall(function() return fnGetProg:InvokeServer() end)
		if myTok ~= modalTok.shop then return end
		for _, ch in shopBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
		local prof = if ok and type(data) == "table" then data.Profile else nil
		local owned = if prof and prof.OwnedCosmetics then prof.OwnedCosmetics else {}
		local eq = if prof and prof.EquippedCosmetics then prof.EquippedCosmetics else {}
		local passes = if prof and prof.OwnedPasses then prof.OwnedPasses else {}
		local myRank = if prof then (prof.RankId or 1) else 1
		if prof then curState.Stitch = prof.Stitch or 200; curState.Level = prof.Level or 1; curState.RankRU = prof.RankRU or "СТАЖЁР"; curState.RankEN = prof.RankEN or "INTERN"; curState.RankMult = prof.RankMult or 1; curState.PrestigeStars = prof.PrestigeStars or 0; curState.IsVIP = passes.VIP == true; updateWallet(); applyCosmeticsVisuals(eq) end

		-- 1. Balance strip
		local balBar = Instance.new("Frame", shopBody); balBar.LayoutOrder = 1; balBar.Size = UDim2.new(1, 0, 0, 38); balBar.BackgroundColor3 = C.SurfaceHi; corner(balBar, 5); stroke(balBar, C.Gold, 1, 0.35)
		local bStr = Instance.new("Frame", balBar); bStr.Size = UDim2.new(0, 4, 1, 0); bStr.BackgroundColor3 = C.Gold; bStr.BorderSizePixel = 0
		local bl = Instance.new("TextLabel", balBar); bl.Size = UDim2.new(0.6, 0, 1, 0); bl.Position = UDim2.fromOffset(14, 0); bl.BackgroundTransparency = 1; bl.TextXAlignment = Enum.TextXAlignment.Left; bl.Font = Enum.Font.Montserrat; bl.TextSize = 12; bl.TextColor3 = C.Gold; bl.Text = string.format("★ %d STITCH", curState.Stitch)
		local br = Instance.new("TextLabel", balBar); br.Size = UDim2.new(0.38, -14, 1, 0); br.Position = UDim2.new(1, -14, 0, 0); br.AnchorPoint = Vector2.new(1, 0); br.BackgroundTransparency = 1; br.TextXAlignment = Enum.TextXAlignment.Right; br.Font = Enum.Font.Montserrat; br.TextSize = 10; br.TextColor3 = C.Silver; br.Text = string.format("%sLVL %d · %s", if curState.IsVIP then "[VIP] " else "", curState.Level, if lang == "RU" then curState.RankRU else curState.RankEN)

		-- 2. Sharp underlined tab bar
		local tabBar = Instance.new("Frame", shopBody); tabBar.LayoutOrder = 2; tabBar.Size = UDim2.new(1, 0, 0, 34); tabBar.BackgroundTransparency = 1
		local tG = Instance.new("UIGridLayout", tabBar); tG.CellSize = UDim2.new(0.192, 0, 1, 0); tG.CellPadding = UDim2.fromOffset(5, 0)
		for _, stTab in { { "Poses", "ПОЗЫ", "POSES" }, { "Backdrops", "ФОНЫ", "STUDIO" }, { "Auras", "АУРЫ", "AURAS" }, { "Filters", "ФИЛЬТРЫ", "FILTERS" }, { "Boosts", "БУСТ & VIP", "VIP" } } do
			local isA = (activeShopTab == stTab[1])
			local tb = edBtn(if lang == "RU" then stTab[2] else stTab[3], UDim2.fromOffset(80, 32), if isA then C.Crimson else C.Surface, if isA then C.Gold else C.Plum, 4, "BOTTOM"); tb.TextSize = 10; tb.Parent = tabBar
			tb.Activated:Connect(function() activeShopTab = stTab[1]; refreshShop() end)
		end

		if activeShopTab ~= "Boosts" then
			local gF = Instance.new("Frame", shopBody); gF.LayoutOrder = 3; gF.Size = UDim2.new(1, 0, 0, 0); gF.AutomaticSize = Enum.AutomaticSize.Y; gF.BackgroundTransparency = 1
			local sG = Instance.new("UIGridLayout", gF); sG.CellSize = UDim2.new(0.49, 0, 0, 96); sG.CellPadding = UDim2.fromOffset(8, 8)
			for _, item in (GameConfig.Progression.Shop[activeShopTab] or {}) do
				local isOwned = owned[activeShopTab] and owned[activeShopTab][item.Id] == true
				local isEq = eq[activeShopTab] == item.Id
				local locked = myRank < item.MinRank
				local swCol = if item.Wall then item.Wall elseif item.C0 then item.C0 elseif item.Tint then item.Tint elseif isEq then C.Gold else C.Crimson
				local card = Instance.new("Frame", gF); card.BackgroundColor3 = if isEq then C.SurfaceHi else C.Surface; corner(card, 5); stroke(card, if isEq then C.Gold elseif isOwned then C.Mint else C.Plum, if isEq then 1.4 else 1)
				local sw = Instance.new("Frame", card); sw.Size = UDim2.new(0, 5, 1, 0); sw.BackgroundColor3 = swCol; sw.BorderSizePixel = 0
				local tl = Instance.new("TextLabel", card); tl.Size = UDim2.new(1, -20, 0, 20); tl.Position = UDim2.fromOffset(14, 8); tl.BackgroundTransparency = 1; tl.TextXAlignment = Enum.TextXAlignment.Left; tl.TextTruncate = Enum.TextTruncate.AtEnd; tl.Font = Enum.Font.Montserrat; tl.TextSize = 11; tl.TextColor3 = if isEq then C.Gold else C.Ivory; tl.Text = (if isEq then "★ " else "") .. (if lang == "RU" then item.RU else item.EN)
				local dl = Instance.new("TextLabel", card); dl.Size = UDim2.new(1, -20, 0, 28); dl.Position = UDim2.fromOffset(14, 28); dl.BackgroundTransparency = 1; dl.TextXAlignment = Enum.TextXAlignment.Left; dl.TextYAlignment = Enum.TextYAlignment.Top; dl.TextWrapped = true; dl.Font = Enum.Font.Nunito; dl.TextSize = 10; dl.TextColor3 = C.Silver; dl.Text = if lang == "RU" then item.DescRU else item.DescEN
				local btnTxt = if isEq then T("OWNED") elseif isOwned then T("EQUIP") elseif locked then ("РАНГ " .. item.MinRank .. "+") else ("★ " .. item.Cost)
				local bb = edBtn(btnTxt, UDim2.fromOffset(112, 26), if isEq then C.Plum elseif isOwned then C.CrimsonDark elseif locked then C.Ink else C.Crimson, if isEq then C.Gold elseif isOwned then C.Mint else C.Gold, 4); bb.TextSize = 10; bb.Position = UDim2.new(1, -10, 1, -8); bb.AnchorPoint = Vector2.new(1, 1); bb.Parent = card
				bb.Activated:Connect(function()
					if isEq then return end
					local rOk, msg = if isOwned then fnEquipStitch:InvokeServer(activeShopTab, item.Id) else fnBuyStitch:InvokeServer(activeShopTab, item.Id)
					showToast(tostring(msg)); if rOk then refreshShop() end
				end)
			end
		else
			local h1 = Instance.new("TextLabel", shopBody); h1.LayoutOrder = 3; h1.Size = UDim2.new(1, 0, 0, 18); h1.BackgroundTransparency = 1; h1.TextXAlignment = Enum.TextXAlignment.Left; h1.Font = Enum.Font.Montserrat; h1.TextSize = 10; h1.TextColor3 = C.Mint; h1.Text = if lang == "RU" then "01 // БУСТЫ НА РАУНД" else "01 // ROUND BOOSTS"
			local bGrid = Instance.new("Frame", shopBody); bGrid.LayoutOrder = 4; bGrid.Size = UDim2.new(1, 0, 0, 0); bGrid.AutomaticSize = Enum.AutomaticSize.Y; bGrid.BackgroundTransparency = 1
			local bgL = Instance.new("UIGridLayout", bGrid); bgL.CellSize = UDim2.new(0.49, 0, 0, 88); bgL.CellPadding = UDim2.fromOffset(8, 8)
			for _, boost in GameConfig.Progression.Boosts do
				local card = Instance.new("Frame", bGrid); card.BackgroundColor3 = C.Surface; corner(card, 5); stroke(card, C.Mint, 1, 0.3)
				local sw = Instance.new("Frame", card); sw.Size = UDim2.new(0, 5, 1, 0); sw.BackgroundColor3 = C.Mint; sw.BorderSizePixel = 0
				local tl = Instance.new("TextLabel", card); tl.Size = UDim2.new(1, -20, 0, 18); tl.Position = UDim2.fromOffset(14, 8); tl.BackgroundTransparency = 1; tl.TextXAlignment = Enum.TextXAlignment.Left; tl.Font = Enum.Font.Montserrat; tl.TextSize = 11; tl.TextColor3 = C.Mint; tl.Text = if lang == "RU" then boost.RU else boost.EN
				local dl = Instance.new("TextLabel", card); dl.Size = UDim2.new(1, -20, 0, 26); dl.Position = UDim2.fromOffset(14, 28); dl.BackgroundTransparency = 1; dl.TextXAlignment = Enum.TextXAlignment.Left; dl.TextWrapped = true; dl.Font = Enum.Font.Nunito; dl.TextSize = 10; dl.TextColor3 = C.Silver; dl.Text = if lang == "RU" then boost.DescRU else boost.DescEN
				local bb = edBtn("★ " .. boost.Cost, UDim2.fromOffset(106, 26), C.Crimson, C.Mint, 4); bb.TextSize = 10; bb.Position = UDim2.new(1, -10, 1, -8); bb.AnchorPoint = Vector2.new(1, 1); bb.Parent = card
				bb.Activated:Connect(function() local uOk, msg = fnUseBoost:InvokeServer(boost.Id); showToast(tostring(msg)); if uOk then refreshShop() end end)
			end

			local h2 = Instance.new("TextLabel", shopBody); h2.LayoutOrder = 5; h2.Size = UDim2.new(1, 0, 0, 18); h2.BackgroundTransparency = 1; h2.TextXAlignment = Enum.TextXAlignment.Left; h2.Font = Enum.Font.Montserrat; h2.TextSize = 10; h2.TextColor3 = C.Gold; h2.Text = if lang == "RU" then "02 // VIP ПРОПУСКИ И STITCH ПАКИ" else "02 // VIP PASSES & STITCH PACKS"
			local pGrid = Instance.new("Frame", shopBody); pGrid.LayoutOrder = 6; pGrid.Size = UDim2.new(1, 0, 0, 0); pGrid.AutomaticSize = Enum.AutomaticSize.Y; pGrid.BackgroundTransparency = 1
			local pgL = Instance.new("UIGridLayout", pGrid); pgL.CellSize = UDim2.new(0.49, 0, 0, 96); pgL.CellPadding = UDim2.fromOffset(8, 8)
			for _, prod in GameConfig.StoreProducts do
				local isOwned = prod.PassKey ~= nil and passes[prod.PassKey] == true
				local isPass = (prod.Kind == "GamePass")
				local card = Instance.new("Frame", pGrid); card.BackgroundColor3 = if isPass then C.SurfaceHi else C.Surface; corner(card, 5); stroke(card, if isPass then C.Gold else C.Plum, 1.1, 0.2)
				local sw = Instance.new("Frame", card); sw.Size = UDim2.new(0, 5, 1, 0); sw.BackgroundColor3 = if isPass then C.Gold else C.Crimson; sw.BorderSizePixel = 0
				local tl = Instance.new("TextLabel", card); tl.Size = UDim2.new(1, -20, 0, 20); tl.Position = UDim2.fromOffset(14, 8); tl.BackgroundTransparency = 1; tl.TextXAlignment = Enum.TextXAlignment.Left; tl.TextTruncate = Enum.TextTruncate.AtEnd; tl.Font = Enum.Font.Montserrat; tl.TextSize = 11; tl.TextColor3 = if isPass then C.Gold else C.Ivory; tl.Text = if lang == "RU" then prod.TitleRU else prod.TitleEN
				local dl = Instance.new("TextLabel", card); dl.Size = UDim2.new(1, -20, 0, 30); dl.Position = UDim2.fromOffset(14, 28); dl.BackgroundTransparency = 1; dl.TextXAlignment = Enum.TextXAlignment.Left; dl.TextYAlignment = Enum.TextYAlignment.Top; dl.TextWrapped = true; dl.Font = Enum.Font.Nunito; dl.TextSize = 10; dl.TextColor3 = C.Silver; dl.Text = if lang == "RU" then prod.DescRU else prod.DescEN
				local bb = edBtn(if isOwned then T("OWNED") else (T("BUY") .. " " .. prod.PriceRobux .. " R$"), UDim2.fromOffset(118, 26), if isOwned then C.Plum else C.Crimson, if isPass then C.Gold else C.Ivory, 4); bb.TextSize = 10; bb.Position = UDim2.new(1, -10, 1, -8); bb.AnchorPoint = Vector2.new(1, 1); bb.Parent = card
				if not isOwned then bb.Activated:Connect(function() local bOk, msg = fnBuyStore:InvokeServer(prod.Id); showToast(tostring(msg)); if bOk then refreshShop() end end) end
			end
		end
	end)
end

local setModal, setBody, setTitle, openSet = createModal(500, 512)
do local sL = Instance.new("UIListLayout", setBody); sL.Padding = UDim.new(0, 7); sL.SortOrder = Enum.SortOrder.LayoutOrder end

local function settingSection(order: number): TextLabel
	local l = Instance.new("TextLabel", setBody); l.Size = UDim2.new(1, 0, 0, 18); l.BackgroundTransparency = 1; l.LayoutOrder = order
	l.TextXAlignment = Enum.TextXAlignment.Left; l.Font = Enum.Font.Montserrat; l.TextSize = 10; l.TextColor3 = C.Gold
	return l
end

local function settingRow(order: number): (TextLabel, TextButton)
	local r = Instance.new("Frame", setBody); r.Size = UDim2.new(1, 0, 0, 38); r.BackgroundColor3 = C.Surface; r.LayoutOrder = order; corner(r, 5); stroke(r, C.Plum, 1, 0.35)
	local lbl = Instance.new("TextLabel", r); lbl.Size = UDim2.new(0.60, 0, 1, 0); lbl.Position = UDim2.fromOffset(12, 0); lbl.BackgroundTransparency = 1; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Font = Enum.Font.Montserrat; lbl.TextSize = 10; lbl.TextColor3 = C.Ivory
	local btn = edBtn("", UDim2.fromOffset(132, 26), C.Crimson, C.Ivory, 4); btn.TextSize = 10; btn.Position = UDim2.new(1, -8, 0.5, 0); btn.AnchorPoint = Vector2.new(1, 0.5); btn.Parent = r
	return lbl, btn
end

local function settingSlider(order: number, initVal: number, onChange: (number) -> ()): (TextLabel, (number) -> ())
	local r = Instance.new("Frame", setBody); r.Size = UDim2.new(1, 0, 0, 44); r.BackgroundColor3 = C.Surface; r.LayoutOrder = order; corner(r, 5); stroke(r, C.Plum, 1, 0.35)
	local lbl = Instance.new("TextLabel", r); lbl.Size = UDim2.new(0.68, 0, 0, 18); lbl.Position = UDim2.fromOffset(12, 4); lbl.BackgroundTransparency = 1; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Font = Enum.Font.Montserrat; lbl.TextSize = 10; lbl.TextColor3 = C.Ivory
	local pct = Instance.new("TextLabel", r); pct.Size = UDim2.new(0.28, -12, 0, 18); pct.Position = UDim2.new(1, -12, 0, 4); pct.AnchorPoint = Vector2.new(1, 0); pct.BackgroundTransparency = 1; pct.TextXAlignment = Enum.TextXAlignment.Right; pct.Font = Enum.Font.Montserrat; pct.TextSize = 10; pct.TextColor3 = C.Gold
	local track = Instance.new("TextButton", r); track.Size = UDim2.new(1, -24, 0, 8); track.Position = UDim2.fromOffset(12, 27); track.BackgroundColor3 = C.Void; track.Text = ""; track.AutoButtonColor = false; corner(track, 4); stroke(track, C.Plum, 1, 0.4)
	local fill = Instance.new("Frame", track); fill.Size = UDim2.fromScale(initVal, 1); fill.BackgroundColor3 = C.Crimson; fill.BorderSizePixel = 0; corner(fill, 4)
	local knob = Instance.new("Frame", track); knob.Size = UDim2.fromOffset(14, 14); knob.AnchorPoint = Vector2.new(0.5, 0.5); knob.Position = UDim2.fromScale(initVal, 0.5); knob.BackgroundColor3 = C.Gold; knob.BorderSizePixel = 0; corner(knob, 7)

	local function setVisual(v: number)
		local cv = math.clamp(v, 0, 1)
		fill.Size = UDim2.fromScale(cv, 1)
		knob.Position = UDim2.fromScale(cv, 0.5)
		pct.Text = math.floor(cv * 100 + 0.5) .. "%"
	end
	setVisual(initVal)

	local dragging = false
	local function applyFromX(absX: number)
		local w = math.max(track.AbsoluteSize.X, 1)
		local frac = math.clamp((absX - track.AbsolutePosition.X) / w, 0, 1)
		setVisual(frac)
		onChange(frac)
	end
	track.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true; applyFromX(inp.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(inp)
		if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			applyFromX(inp.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	return lbl, setVisual
end

local gfxCfg = {
	Preset = 3,
	Shadows = true,
	PostFX = true,
	Particles = true,
	CrowdMode = 2,
	Reflections = true,
	Grain = true,
	MusicVol = (GameConfig.AudioDefaults and GameConfig.AudioDefaults.MusicVol) or 0.35,
	SfxVol = (GameConfig.AudioDefaults and GameConfig.AudioDefaults.SfxVol) or 0.50,
	TrackMode = "AUTO",
	TrackIndex = 0,
}
local musicOn = true

local SUI: { [string]: any } = {}
SUI.secAud = settingSection(1)
SUI.lblSetTrk, SUI.btnTrk = settingRow(4)
SUI.btnTrk.Size = UDim2.fromOffset(172, 26)
SUI.secGfx = settingSection(5)
SUI.lblSetGfx, SUI.btnGfx = settingRow(6)
SUI.lblSetShd, SUI.btnShd = settingRow(7)
SUI.lblSetPfx, SUI.btnPfx = settingRow(8)
SUI.lblSetPrt, SUI.btnPrt = settingRow(9)
SUI.lblSetCrd, SUI.btnCrd = settingRow(10)
SUI.lblSetRfl, SUI.btnRfl = settingRow(11)
SUI.secSys = settingSection(12)
SUI.lblSetGrain, SUI.btnGrain = settingRow(13)
SUI.lblSetLang, SUI.btnLang = settingRow(14)
local btnSetMenu = edBtn("", UDim2.new(1, 0, 0, 38), C.CrimsonDark, C.Rose, 5, "LEFT"); btnSetMenu.LayoutOrder = 15; btnSetMenu.Parent = setBody

local function setToggleVisual(btn: TextButton, isOn: boolean)
	btn.Text = T(if isOn then "ON" else "OFF")
	btn.BackgroundColor3 = if isOn then C.Crimson else C.SurfaceHi
end

local function applyAllSettings()
	-- 1. Real dynamic shadows
	Lighting.GlobalShadows = gfxCfg.Shadows
	local rz = workspace:FindFirstChild("RunwayZone")
	local blr = rz and rz:FindFirstChild("BacklightRig")
	if blr then
		for _, ln in { "HeroRunwayKey", "FinalePoseKey" } do
			local lp = blr:FindFirstChild(ln); local lt = lp and lp:FindFirstChildOfClass("SpotLight")
			if lt then lt.Shadows = gfxCfg.Shadows end
		end
	end
	local bs = workspace:FindFirstChild("BackstageStudio")
	local klt = bs and bs:FindFirstChild("KeyLightPart"); local kl = klt and klt:FindFirstChildOfClass("SpotLight")
	if kl then kl.Shadows = gfxCfg.Shadows end

	-- 2. Real Post-FX (Bloom + DOF; Atmosphere density & Runway reflections managed by CameraController per venue)
	local dof = Lighting:FindFirstChild("PortraitDOF"); if dof and dof:IsA("DepthOfFieldEffect") then dof.Enabled = gfxCfg.PostFX and (gfxCfg.Preset >= 2) end
	local bl = Lighting:FindFirstChild("EditorialBloom"); if bl and bl:IsA("BloomEffect") then bl.Enabled = gfxCfg.PostFX end

	-- 3. Film grain
	dither.Visible = gfxCfg.Grain

	-- 5. Sync UI buttons
	SUI.btnGfx.Text = T("GFX" .. gfxCfg.Preset)
	SUI.btnGfx.BackgroundColor3 = if gfxCfg.Preset == 3 then C.Crimson elseif gfxCfg.Preset == 2 then C.Plum else C.SurfaceHi
	setToggleVisual(SUI.btnShd, gfxCfg.Shadows)
	setToggleVisual(SUI.btnPfx, gfxCfg.PostFX)
	setToggleVisual(SUI.btnPrt, gfxCfg.Particles)
	SUI.btnCrd.Text = T("CRD" .. gfxCfg.CrowdMode)
	SUI.btnCrd.BackgroundColor3 = if gfxCfg.CrowdMode == 2 then C.Crimson elseif gfxCfg.CrowdMode == 1 then C.Plum else C.SurfaceHi
	if gfxCfg.TrackMode == "AUTO" or gfxCfg.TrackIndex == 0 then
		SUI.btnTrk.Text = if lang == "RU" then "АВТО · ПО ЗАЛУ" else "AUTO · VENUE MIX"
		SUI.btnTrk.BackgroundColor3 = C.Plum
	else
		local tr = GameConfig.RunwayTracks and GameConfig.RunwayTracks[gfxCfg.TrackIndex]
		if tr then SUI.btnTrk.Text = if lang == "RU" then tr.NameRU else tr.NameEN; SUI.btnTrk.BackgroundColor3 = C.SurfaceHi end
	end
	setToggleVisual(SUI.btnRfl, gfxCfg.Reflections)
	setToggleVisual(SUI.btnGrain, gfxCfg.Grain)

	-- 6. Broadcast Particles / Crowd / Audio Volumes to CameraController & RunwayController
	sigSettings:Fire(gfxCfg)
end

SUI.lblMusVol = settingSlider(2, gfxCfg.MusicVol, function(v)
	gfxCfg.MusicVol = v; musicOn = v > 0.01; sigMusicChanged:Fire(musicOn); sigSettings:Fire(gfxCfg)
end)
SUI.lblSfxVol = settingSlider(3, gfxCfg.SfxVol, function(v)
	gfxCfg.SfxVol = v; sigSettings:Fire(gfxCfg)
end)

SUI.btnGfx.Activated:Connect(function()
	gfxCfg.Preset = if gfxCfg.Preset == 3 then 2 elseif gfxCfg.Preset == 2 then 1 else 3
	if gfxCfg.Preset == 3 then
		gfxCfg.Shadows = true; gfxCfg.PostFX = true; gfxCfg.Particles = true; gfxCfg.CrowdMode = 2; gfxCfg.Reflections = true
	elseif gfxCfg.Preset == 2 then
		gfxCfg.Shadows = true; gfxCfg.PostFX = true; gfxCfg.Particles = true; gfxCfg.CrowdMode = 1; gfxCfg.Reflections = false
	else
		gfxCfg.Shadows = false; gfxCfg.PostFX = false; gfxCfg.Particles = false; gfxCfg.CrowdMode = 0; gfxCfg.Reflections = false
	end
	applyAllSettings()
end)
SUI.btnShd.Activated:Connect(function() gfxCfg.Shadows = not gfxCfg.Shadows; applyAllSettings() end)
SUI.btnPfx.Activated:Connect(function() gfxCfg.PostFX = not gfxCfg.PostFX; applyAllSettings() end)
SUI.btnPrt.Activated:Connect(function() gfxCfg.Particles = not gfxCfg.Particles; applyAllSettings() end)
SUI.btnCrd.Activated:Connect(function() gfxCfg.CrowdMode = if gfxCfg.CrowdMode == 2 then 1 elseif gfxCfg.CrowdMode == 1 then 0 else 2; applyAllSettings() end)
SUI.btnRfl.Activated:Connect(function() gfxCfg.Reflections = not gfxCfg.Reflections; applyAllSettings() end)
SUI.btnTrk.Activated:Connect(function()
	local n = if GameConfig.RunwayTracks then #GameConfig.RunwayTracks else 0
	gfxCfg.TrackIndex = (gfxCfg.TrackIndex + 1) % (n + 1)
	gfxCfg.TrackMode = if gfxCfg.TrackIndex == 0 then "AUTO" else "LOCKED"
	applyAllSettings()
end)
SUI.btnGrain.Activated:Connect(function() gfxCfg.Grain = not gfxCfg.Grain; applyAllSettings() end)
local inOnlineMode = false
local onlineReadySent = false
local phaseEndTime = 0
local lastShownSec = -1
local onlinePlayerCount = 0
local evStartOnline = Remotes:FindFirstChild("StartOnlineShow") :: RemoteEvent?
if not evStartOnline then
	local conn
	conn = Remotes.ChildAdded:Connect(function(ch)
		if ch.Name == "StartOnlineShow" and ch:IsA("RemoteEvent") then evStartOnline = ch; conn:Disconnect() end
	end)
end

-- Онлайн: окно голосования за тему (INTERMISSION) + верхняя плашка Топ-3 Подиума
local onlineInterFrame = Instance.new("Frame", gui)
onlineInterFrame.Size = UDim2.fromOffset(490, 290); onlineInterFrame.Position = UDim2.fromScale(0.5, 0.5); onlineInterFrame.AnchorPoint = Vector2.new(0.5, 0.5)
onlineInterFrame.BackgroundColor3 = C.Ink; onlineInterFrame.BackgroundTransparency = 0.06; onlineInterFrame.Visible = false; onlineInterFrame.ZIndex = 45
corner(onlineInterFrame, 12); stroke(onlineInterFrame, C.Gold, 1.5, 0.1)
local oiHdr = Instance.new("TextLabel", onlineInterFrame); oiHdr.Size = UDim2.new(1, -28, 0, 22); oiHdr.Position = UDim2.fromOffset(14, 14); oiHdr.BackgroundTransparency = 1; oiHdr.Font = Enum.Font.Montserrat; oiHdr.TextSize = 11; oiHdr.TextColor3 = C.Gold; oiHdr.Text = "ОНЛАЙН-ШОУ  •  ВЫБОР ТЕМЫ"
local oiTimer = Instance.new("TextLabel", onlineInterFrame); oiTimer.Size = UDim2.new(1, -28, 0, 34); oiTimer.Position = UDim2.fromOffset(14, 36); oiTimer.BackgroundTransparency = 1; oiTimer.Font = Enum.Font.Montserrat; oiTimer.TextSize = 26; oiTimer.TextColor3 = C.Ivory; oiTimer.Text = "00:12"
local oiSub = Instance.new("TextLabel", onlineInterFrame); oiSub.Size = UDim2.new(1, -28, 0, 18); oiSub.Position = UDim2.fromOffset(14, 72); oiSub.BackgroundTransparency = 1; oiSub.Font = Enum.Font.Nunito; oiSub.TextSize = 12; oiSub.TextColor3 = C.Silver; oiSub.Text = ""
local oiChoices = Instance.new("Frame", onlineInterFrame); oiChoices.Size = UDim2.new(1, -28, 0, 118); oiChoices.Position = UDim2.fromOffset(14, 100); oiChoices.BackgroundTransparency = 1
local oiCL = Instance.new("UIListLayout", oiChoices); oiCL.Padding = UDim.new(0, 6); oiCL.SortOrder = Enum.SortOrder.LayoutOrder
local oiThemeBtns: { TextButton } = {}
local oiThemeIds: { string } = {}
local myThemeVote = ""
for i = 1, 3 do
	local tb = pillBtn("", UDim2.new(1, 0, 0, 34), C.Surface, C.Plum, 8); tb.LayoutOrder = i; tb.TextSize = 12; tb.Parent = oiChoices
	tb.Activated:Connect(function()
		if evStartOnline and oiThemeIds[i] then
			myThemeVote = oiThemeIds[i]
			evStartOnline:FireServer("VOTE_THEME", oiThemeIds[i])
			for j, b in oiThemeBtns do b.BackgroundColor3 = if j == i then C.Crimson else C.Surface end
		end
	end)
	table.insert(oiThemeBtns, tb)
end
local podiumBar = Instance.new("Frame", gui)
podiumBar.Size = UDim2.fromOffset(560, 44); podiumBar.Position = UDim2.new(0.5, 0, 0, topInsetY + 6); podiumBar.AnchorPoint = Vector2.new(0.5, 0)
podiumBar.BackgroundColor3 = C.Ink; podiumBar.BackgroundTransparency = 0.02; podiumBar.Visible = false; podiumBar.ZIndex = 42
corner(podiumBar, 22); stroke(podiumBar, C.Gold, 1.5, 0.1)
local podiumLbl = Instance.new("TextLabel", podiumBar); podiumLbl.Size = UDim2.new(1, -24, 1, 0); podiumLbl.Position = UDim2.fromOffset(12, 0); podiumLbl.BackgroundTransparency = 1; podiumLbl.Font = Enum.Font.Montserrat; podiumLbl.TextSize = 12; podiumLbl.TextColor3 = Color3.fromRGB(255, 232, 165); podiumLbl.TextTruncate = Enum.TextTruncate.AtEnd; podiumLbl.Text = ""

local oiFoot = Instance.new("Frame", onlineInterFrame); oiFoot.Size = UDim2.new(1, -28, 0, 38); oiFoot.Position = UDim2.new(0, 14, 1, -50); oiFoot.BackgroundTransparency = 1
local oiLeave = pillBtn("ВЫЙТИ", UDim2.new(0.38, -4, 1, 0), C.SurfaceHi, C.Silver, 8); oiLeave.Parent = oiFoot
local oiSkip = pillBtn("НАЧАТЬ СЕЙЧАС →", UDim2.new(0.62, -4, 1, 0), C.Crimson, C.Gold, 8); oiSkip.Position = UDim2.new(0.38, 8, 0, 0); oiSkip.Visible = false; oiSkip.Parent = oiFoot
oiLeave.Activated:Connect(function() onlineInterFrame.Visible = false; podiumBar.Visible = false; inOnlineMode = false; onlineReadySent = false; menuScreen.Visible = true; if evStartOnline then evStartOnline:FireServer("LEAVE") end end)
oiSkip.Activated:Connect(function() if evStartOnline then evStartOnline:FireServer("SKIP_INTERMISSION") end end)

local function updateOnlineBtnText()
	local base = T("M_ONLINE")
	if onlinePlayerCount > 0 then
		btnOnline.Text = string.format("%s  ·  %d/12", base, onlinePlayerCount)
	else
		btnOnline.Text = base
	end
end

local lbModal, lbBody, lbTitle, openLB = createModal(600, 520)
do local lbList = Instance.new("UIListLayout", lbBody); lbList.Padding = UDim.new(0, 8); lbList.SortOrder = Enum.SortOrder.LayoutOrder end
local activeLBSort = "Wins"
local function refreshLB()
	modalTok.lb += 1; local myTok = modalTok.lb
	for _, ch in lbBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
	lbTitle.Text = if lang == "RU" then "ЗАЛ СЛАВЫ  •  ТОП СТИЛИСТОВ" else "HALL OF FAME  •  TOP STYLISTS"
	task.spawn(function()
		local ok, rows = pcall(function() return fnGetLB:InvokeServer(activeLBSort) end)
		if myTok ~= modalTok.lb then return end
		for _, ch in lbBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
		local tabs = Instance.new("Frame", lbBody); tabs.LayoutOrder = 1; tabs.Size = UDim2.new(1, 0, 0, 34); tabs.BackgroundTransparency = 1
		local tG = Instance.new("UIGridLayout", tabs); tG.CellSize = UDim2.new(0.49, 0, 1, 0); tG.CellPadding = UDim2.fromOffset(8, 0)
		for _, td in { { "Wins", "ПО ПОБЕДАМ", "BY WINS" }, { "Level", "ПО УРОВНЮ", "BY LEVEL" } } do
			local isA = (activeLBSort == td[1])
			local tb = edBtn(if lang == "RU" then td[2] else td[3], UDim2.fromOffset(120, 32), if isA then C.Ivory else C.Surface, if isA then C.Gold else C.Plum, 4, "BOTTOM")
			tb.TextColor3 = if isA then C.InkDark else C.Ivory; tb.TextSize = 11; tb.Parent = tabs
			tb.Activated:Connect(function() activeLBSort = td[1]; refreshLB() end)
		end
		local list = if ok and type(rows) == "table" then rows else {}
		if #list == 0 then
			local em = Instance.new("TextLabel", lbBody); em.LayoutOrder = 2; em.Size = UDim2.new(1, 0, 0, 44); em.BackgroundTransparency = 1; em.Font = Enum.Font.Montserrat; em.TextSize = 12; em.TextColor3 = C.Silver
			em.Text = if lang == "RU" then "Пока нет записей — проведи первый показ!" else "No entries yet — complete your first show!"
			return
		end
		for idx, row in list do
			local rc = if idx == 1 then C.Gold elseif idx == 2 then C.Ivory elseif idx == 3 then C.Crimson else C.Plum
			local f = Instance.new("Frame", lbBody); f.LayoutOrder = 1 + idx; f.Size = UDim2.new(1, 0, 0, 48); f.BackgroundColor3 = if idx <= 3 then C.SurfaceHi else C.Surface; corner(f, 5); stroke(f, rc, if idx <= 3 then 1.3 else 1, if idx <= 3 then 0.1 else 0.35)
			local bar = Instance.new("Frame", f); bar.Size = UDim2.new(0, 4, 1, 0); bar.BackgroundColor3 = rc; bar.BorderSizePixel = 0
			local rk = Instance.new("TextLabel", f); rk.Size = UDim2.fromOffset(44, 48); rk.Position = UDim2.fromOffset(10, 0); rk.BackgroundTransparency = 1; rk.Font = Enum.Font.Montserrat; rk.TextSize = 15; rk.TextColor3 = rc; rk.Text = "#" .. idx
			local nm = Instance.new("TextLabel", f); nm.Size = UDim2.new(0.45, 0, 0, 22); nm.Position = UDim2.fromOffset(56, 6); nm.BackgroundTransparency = 1; nm.TextXAlignment = Enum.TextXAlignment.Left; nm.TextTruncate = Enum.TextTruncate.AtEnd; nm.Font = Enum.Font.Montserrat; nm.TextSize = 13; nm.TextColor3 = C.Ivory; nm.Text = tostring(row.Name or "STYLIST")
			local ti = Instance.new("TextLabel", f); ti.Size = UDim2.new(0.48, 0, 0, 16); ti.Position = UDim2.fromOffset(56, 26); ti.BackgroundTransparency = 1; ti.TextXAlignment = Enum.TextXAlignment.Left; ti.Font = Enum.Font.Nunito; ti.TextSize = 10; ti.TextColor3 = C.Gold; ti.Text = tostring(if lang == "RU" then (row.RankRU or "СТАЖЁР") else (row.RankEN or "INTERN"))
			local st = Instance.new("TextLabel", f); st.Size = UDim2.new(0.36, -14, 1, 0); st.Position = UDim2.new(1, -14, 0, 0); st.AnchorPoint = Vector2.new(1, 0); st.BackgroundTransparency = 1; st.TextXAlignment = Enum.TextXAlignment.Right; st.Font = Enum.Font.Montserrat; st.TextSize = 12; st.TextColor3 = if activeLBSort == "Wins" then C.Gold else C.Ivory
			st.Text = string.format("★ %dW   ·   LVL %d", tonumber(row.Wins) or 0, tonumber(row.Level) or 1)
		end
	end)
end

btnMenuTop.Activated:Connect(function() openLB(); refreshLB() end)
btnMenuRew.Activated:Connect(function() openRew(); refreshRewards() end)
btnMenuShop.Activated:Connect(function() openShop(); refreshShop() end)
btnMenuSet.Activated:Connect(function() btnSetMenu.Visible = false; setTitle.Text = T("SETTINGS"); openSet() end)
sigOpenRewards.Event:Connect(function() openRew(); refreshRewards() end)

-- 3. СТУДИЙНЫЙ HUD
local studioHud = Instance.new("Frame", gui); studioHud.Size = UDim2.fromScale(1, 1); studioHud.BackgroundTransparency = 1; studioHud.Visible = false; studioHud.ZIndex = 10
local currentThemeObj: any = GameConfig.Themes[1]; local currentChecklist: { [string]: boolean }? = nil
local lookModal, lookBody, lookTitle, openLook = createModal(580, 480)
do local lookList = Instance.new("UIListLayout", lookBody); lookList.Padding = UDim.new(0, 8); lookList.SortOrder = Enum.SortOrder.LayoutOrder end
local function refreshLookbook()
	modalTok.look += 1; local myTok = modalTok.look
	for _, ch in lookBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
	lookTitle.Text = T("LOOKBOOK")
	task.spawn(function()
		local ok, lb = pcall(function() return fnLookbook:InvokeServer("LIST") end)
		if myTok ~= modalTok.look then return end
		for _, ch in lookBody:GetChildren() do if not ch:IsA("UIListLayout") then ch:Destroy() end end
		if not ok or type(lb) ~= "table" then return end
		local slots = lb.Slots or {}
		local maxSlots = tonumber(lb.MaxSlots) or 2
		local hasPro = lb.HasPro == true

		local hdr = Instance.new("Frame", lookBody); hdr.Size = UDim2.new(1, 0, 0, 40); hdr.BackgroundColor3 = C.SurfaceHi; corner(hdr, 8); stroke(hdr, if hasPro then C.Gold else C.Rose, 1.1, 0.25)
		local hl = Instance.new("TextLabel", hdr); hl.Size = UDim2.new(1, -150, 1, 0); hl.Position = UDim2.fromOffset(12, 0); hl.BackgroundTransparency = 1; hl.TextXAlignment = Enum.TextXAlignment.Left; hl.Font = Enum.Font.Montserrat; hl.TextSize = 11; hl.TextColor3 = if hasPro then C.Gold else C.Ivory
		hl.Text = if hasPro then (if lang == "RU" then "СЛОТОВ: 8 / 8  [LOOKBOOK PRO]" else "SLOTS: 8 / 8  [LOOKBOOK PRO]") else (if lang == "RU" then "СЛОТЫ: 2 БЕСПЛАТНО + 6 PRO" else "SLOTS: 2 FREE + 6 PRO")
		if not hasPro then
			local up = pillBtn("PRO +6", UDim2.fromOffset(92, 26), C.Crimson, C.Gold, 13); up.TextSize = 10; up.Position = UDim2.new(1, -8, 0.5, 0); up.AnchorPoint = Vector2.new(1, 0.5); up.Parent = hdr
			up.Activated:Connect(function() lookModal.Visible = false; activeShopTab = "Boosts"; openShop(); refreshShop() end)
		end

		local gridF = Instance.new("Frame", lookBody); gridF.Size = UDim2.new(1, 0, 0, 344); gridF.BackgroundTransparency = 1
		local lg = Instance.new("UIGridLayout", gridF); lg.CellSize = UDim2.new(0.49, 0, 0, 78); lg.CellPadding = UDim2.fromOffset(8, 8)
		for i = 1, 8 do
			local unlocked = i <= maxSlots
			local snap = slots[tostring(i)]
			local hasSnap = type(snap) == "table"
			local card = Instance.new("Frame", gridF); card.BackgroundColor3 = if not unlocked then C.Void elseif hasSnap then C.SurfaceHi else C.Surface; corner(card, 5)
			stroke(card, if not unlocked then C.Plum elseif hasSnap then C.Gold else C.Silver, if hasSnap then 1.3 else 1, if not unlocked then 0.5 else 0.25)
			local title = Instance.new("TextLabel", card); title.Size = UDim2.new(1, -18, 0, 18); title.Position = UDim2.fromOffset(10, 8); title.BackgroundTransparency = 1; title.TextXAlignment = Enum.TextXAlignment.Left; title.Font = Enum.Font.Montserrat; title.TextSize = 11
			title.TextColor3 = if not unlocked then C.Silver elseif hasSnap then C.Gold else C.Ivory
			title.Text = string.format("#%d  %s", i, if not unlocked then "[PRO]" elseif hasSnap then tostring(snap.Name or ("LOOK #" .. i)) else T("EMPTY_SLOT"))
			local sub = Instance.new("TextLabel", card); sub.Size = UDim2.new(1, -18, 0, 14); sub.Position = UDim2.fromOffset(10, 26); sub.BackgroundTransparency = 1; sub.TextXAlignment = Enum.TextXAlignment.Left; sub.Font = Enum.Font.Nunito; sub.TextSize = 10; sub.TextColor3 = C.Silver
			sub.Text = if not unlocked then (if lang == "RU" then "Требуется Lookbook Pro" else "Requires Lookbook Pro") elseif hasSnap then string.format("%d %s", tonumber(snap.ItemCount) or 0, if lang == "RU" then "вещей" else "items") else (if lang == "RU" then "Свободный слот" else "Ready to save")

			if unlocked then
				local bSv = edBtn(T("SAVE"), UDim2.fromOffset(72, 24), C.CrimsonDark, C.Rose, 4); bSv.TextSize = 9; bSv.Position = UDim2.fromOffset(10, 46); bSv.Parent = card
				bSv.Activated:Connect(function()
					local sOk, msg = fnLookbook:InvokeServer("SAVE", i, (currentThemeObj and (if lang == "RU" then currentThemeObj.TitleRU else currentThemeObj.TitleEN)) or ("LOOK #" .. i))
					showToast(tostring(msg)); if sOk then refreshLookbook() end
				end)
				local bLd = edBtn(T("LOAD"), UDim2.fromOffset(74, 24), if hasSnap then C.Crimson else C.Ink, if hasSnap then C.Gold else C.Plum, 4); bLd.TextSize = 9; bLd.Position = UDim2.fromOffset(88, 46); bLd.Parent = card
				if hasSnap then
					bLd.Activated:Connect(function()
						local lOk, msg = fnLookbook:InvokeServer("LOAD", i)
						showToast(tostring(msg)); if lOk then lookModal.Visible = false end
					end)
					local bDl = edBtn("X", UDim2.fromOffset(26, 24), C.Ink, C.Silver, 4); bDl.TextSize = 10; bDl.Position = UDim2.new(1, -10, 0, 46); bDl.AnchorPoint = Vector2.new(1, 0); bDl.Parent = card
					bDl.Activated:Connect(function()
						local dOk, msg = fnLookbook:InvokeServer("DELETE", i)
						showToast(tostring(msg)); if dOk then refreshLookbook() end
					end)
				end
			else
				local bUn = edBtn(T("PRO_LOCK"), UDim2.new(1, -20, 0, 24), C.Surface, C.Gold, 4); bUn.TextSize = 9; bUn.Position = UDim2.fromOffset(10, 46); bUn.Parent = card
				bUn.Activated:Connect(function() lookModal.Visible = false; activeShopTab = "Boosts"; openShop(); refreshShop() end)
			end
		end
	end)
end

local topRibbon = Instance.new("Frame", studioHud); topRibbon.Size = UDim2.new(1, -24, 0, 58); topRibbon.Position = UDim2.new(0.5, 0, 0, topInsetY); topRibbon.AnchorPoint = Vector2.new(0.5, 0); topRibbon.BackgroundColor3 = C.Ink; topRibbon.BackgroundTransparency = 0.06; corner(topRibbon, 5); stroke(topRibbon, C.Plum, 1, 0.25)
do local trTopLine = Instance.new("Frame", topRibbon); trTopLine.Size = UDim2.new(1, 0, 0, 2); trTopLine.BackgroundColor3 = C.Crimson; trTopLine.BorderSizePixel = 0 end
local tlWrap = Instance.new("Frame", topRibbon); tlWrap.Size = UDim2.new(0.43, 0, 1, 0); tlWrap.Position = UDim2.fromOffset(10, 0); tlWrap.BackgroundTransparency = 1; tlWrap.ClipsDescendants = true
do local tlL = Instance.new("UIListLayout", tlWrap); tlL.FillDirection = Enum.FillDirection.Horizontal; tlL.VerticalAlignment = Enum.VerticalAlignment.Center; tlL.Padding = UDim.new(0, 4); tlL.SortOrder = Enum.SortOrder.LayoutOrder end
local btnGear = edBtn("⚙", UDim2.fromOffset(28, 30), C.Surface, C.Silver, 4); btnGear.LayoutOrder = 1; btnGear.TextSize = 14; btnGear.Parent = tlWrap
local btnTopLB = edBtn("ТОП", UDim2.fromOffset(36, 30), C.Surface, C.Gold, 4, "BOTTOM"); btnTopLB.LayoutOrder = 2; btnTopLB.TextSize = 9; btnTopLB.TextColor3 = C.Gold; btnTopLB.Parent = tlWrap
local btnTopRew = edBtn("★", UDim2.fromOffset(28, 30), C.Surface, C.Gold, 4); btnTopRew.LayoutOrder = 3; btnTopRew.TextSize = 14; btnTopRew.TextColor3 = C.Gold; btnTopRew.Parent = tlWrap
local btnTopShop = edBtn("VIP", UDim2.fromOffset(34, 30), C.SurfaceHi, C.Gold, 4, "BOTTOM"); btnTopShop.LayoutOrder = 4; btnTopShop.TextSize = 9; btnTopShop.Parent = tlWrap
local btnLookbook = edBtn("ЛУК", UDim2.fromOffset(36, 30), C.SurfaceHi, C.Crimson, 4, "BOTTOM"); btnLookbook.LayoutOrder = 5; btnLookbook.TextSize = 9; btnLookbook.Parent = tlWrap
do local tlDiv = Instance.new("Frame", tlWrap); tlDiv.LayoutOrder = 6; tlDiv.Size = UDim2.fromOffset(1, 20); tlDiv.BackgroundColor3 = C.Plum; tlDiv.BorderSizePixel = 0 end
btnGear.Activated:Connect(function() btnSetMenu.Visible = true; setTitle.Text = T("SETTINGS"); openSet() end)
btnTopLB.Activated:Connect(function() openLB(); refreshLB() end)
btnTopRew.Activated:Connect(function() openRew(); refreshRewards() end)
btnTopShop.Activated:Connect(function() openShop(); refreshShop() end)
btnLookbook.Activated:Connect(function() openLook(); refreshLookbook() end)
hudWallet = Instance.new("TextLabel", tlWrap); hudWallet.LayoutOrder = 7; hudWallet.AutomaticSize = Enum.AutomaticSize.X; hudWallet.Size = UDim2.new(0, 0, 1, 0); hudWallet.BackgroundTransparency = 1; hudWallet.Font = Enum.Font.Montserrat; hudWallet.TextSize = 10; hudWallet.TextColor3 = C.Gold

local twistBadge = Instance.new("Frame", studioHud); twistBadge.Size = UDim2.fromOffset(240, 24); twistBadge.Position = UDim2.new(0.5, 0, 0, topInsetY + 62); twistBadge.AnchorPoint = Vector2.new(0.5, 0); twistBadge.BackgroundColor3 = C.Ink; twistBadge.BackgroundTransparency = 0.06; twistBadge.Visible = false; twistBadge.ZIndex = 12; corner(twistBadge, 4); local twBStk = stroke(twistBadge, C.Gold, 1.2, 0.1)
local twistLbl = Instance.new("TextLabel", twistBadge); twistLbl.Size = UDim2.fromScale(1, 1); twistLbl.BackgroundTransparency = 1; twistLbl.Font = Enum.Font.Montserrat; twistLbl.TextSize = 10; twistLbl.TextColor3 = C.Gold; twistLbl.Text = ""
local function updateTwistUI()
	local twObj = GameConfig.GetTwistById(activeTwistId)
	if twObj and twObj.Id ~= "NONE" then
		twistLbl.Text = "★ " .. (if lang == "RU" then twObj.RU else twObj.EN)
		twistLbl.TextColor3 = twObj.Color; twBStk.Color = twObj.Color
		twistBadge.Visible = true
	else
		twistBadge.Visible = false
	end
	applyActiveFilter()
end

local timerPill = Instance.new("Frame", topRibbon); timerPill.Size = UDim2.fromOffset(96, 36); timerPill.Position = UDim2.fromScale(0.5, 0.5); timerPill.AnchorPoint = Vector2.new(0.5, 0.5); timerPill.BackgroundColor3 = C.Surface; corner(timerPill, 5); stroke(timerPill, C.Crimson, 1.2)
local timerAcc = Instance.new("Frame", timerPill); timerAcc.Size = UDim2.new(1, -8, 0, 2); timerAcc.Position = UDim2.new(0, 4, 1, -2); timerAcc.BackgroundColor3 = C.Crimson; timerAcc.BorderSizePixel = 0
local timerLbl = Instance.new("TextLabel", timerPill); timerLbl.Size = UDim2.fromScale(1, 1); timerLbl.BackgroundTransparency = 1; timerLbl.Font = Enum.Font.Montserrat; timerLbl.TextSize = 16; timerLbl.TextColor3 = C.Ivory; timerLbl.Text = "02:30"

local themeBox = Instance.new("Frame", topRibbon); themeBox.Size = UDim2.new(0.41, 0, 1, 0); themeBox.Position = UDim2.new(1, -12, 0, 0); themeBox.AnchorPoint = Vector2.new(1, 0); themeBox.BackgroundTransparency = 1; themeBox.ClipsDescendants = true
local themeTitle = Instance.new("TextLabel", themeBox); themeTitle.Size = UDim2.new(1, 0, 0, 18); themeTitle.Position = UDim2.fromOffset(0, 3); themeTitle.BackgroundTransparency = 1; themeTitle.TextXAlignment = Enum.TextXAlignment.Right; themeTitle.Font = Enum.Font.Montserrat; themeTitle.TextSize = 13; themeTitle.TextColor3 = C.Rose; themeTitle.TextTruncate = Enum.TextTruncate.AtEnd
local themeHintLbl = Instance.new("TextLabel", themeBox); themeHintLbl.Size = UDim2.new(1, 0, 0, 18); themeHintLbl.Position = UDim2.fromOffset(0, 21); themeHintLbl.BackgroundTransparency = 1; themeHintLbl.TextXAlignment = Enum.TextXAlignment.Right; themeHintLbl.TextYAlignment = Enum.TextYAlignment.Center; themeHintLbl.Font = Enum.Font.Nunito; themeHintLbl.TextSize = 11; themeHintLbl.TextColor3 = C.Silver; themeHintLbl.TextTruncate = Enum.TextTruncate.AtEnd
local tagRow = Instance.new("Frame", themeBox); tagRow.Size = UDim2.new(1, 0, 0, 16); tagRow.Position = UDim2.fromOffset(0, 39); tagRow.BackgroundTransparency = 1
local tagL = Instance.new("UIListLayout", tagRow); tagL.FillDirection = Enum.FillDirection.Horizontal; tagL.HorizontalAlignment = Enum.HorizontalAlignment.Right; tagL.Padding = UDim.new(0, 8)

local drawerTop = topInsetY + 66; local drawerOpen = true
local drawer = Instance.new("Frame", studioHud); drawer.Size = UDim2.new(0.24, 0, 1, -(drawerTop + 14)); drawer.Position = UDim2.fromOffset(12, drawerTop); drawer.BackgroundColor3 = C.Ink; drawer.BackgroundTransparency = 0.06; corner(drawer, 6); stroke(drawer, C.Plum, 1, 0.25)
do
	local drTopLine = Instance.new("Frame", drawer); drTopLine.Size = UDim2.new(1, 0, 0, 2); drTopLine.BackgroundColor3 = C.Crimson; drTopLine.BorderSizePixel = 0
	local dLim = Instance.new("UISizeConstraint", drawer); dLim.MinSize = Vector2.new(244, 260); dLim.MaxSize = Vector2.new(296, 900)
end
local btnCollapse = edBtn("«", UDim2.fromOffset(22, 56), C.SurfaceHi, C.Crimson, 4); btnCollapse.Position = UDim2.new(1, 6, 0.5, 0); btnCollapse.AnchorPoint = Vector2.new(0, 0.5); btnCollapse.TextSize = 14; btnCollapse.Parent = drawer
btnCollapse.Activated:Connect(function() drawerOpen = not drawerOpen; btnCollapse.Text = if drawerOpen then "«" else "»"; TweenService:Create(drawer, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(if drawerOpen then 12 else -(drawer.AbsoluteSize.X + 4), drawerTop) }):Play() end)

local catStrip = Instance.new("ScrollingFrame", drawer); catStrip.Size = UDim2.new(1, -20, 0, 34); catStrip.Position = UDim2.fromOffset(10, 10); catStrip.BackgroundTransparency = 1; catStrip.ScrollBarThickness = 2; catStrip.ScrollBarImageColor3 = C.Crimson; catStrip.ScrollingDirection = Enum.ScrollingDirection.X; catStrip.CanvasSize = UDim2.fromOffset(0, 0); catStrip.AutomaticCanvasSize = Enum.AutomaticSize.X
do local csL = Instance.new("UIListLayout", catStrip); csL.FillDirection = Enum.FillDirection.Horizontal; csL.VerticalAlignment = Enum.VerticalAlignment.Center; csL.Padding = UDim.new(0, 5) end
local searchBox = Instance.new("TextBox", drawer); searchBox.Size = UDim2.new(1, -82, 0, 28); searchBox.Position = UDim2.fromOffset(10, 48); searchBox.BackgroundColor3 = C.Surface; searchBox.TextColor3 = C.Ivory; searchBox.PlaceholderColor3 = C.Silver; searchBox.Text = ""; searchBox.Font = Enum.Font.Montserrat; searchBox.TextSize = 10; searchBox.TextXAlignment = Enum.TextXAlignment.Left; searchBox.ClearTextOnFocus = false; corner(searchBox, 4); stroke(searchBox, C.Plum, 1); Instance.new("UIPadding", searchBox).PaddingLeft = UDim.new(0, 10)
local btnSearch = edBtn("", UDim2.fromOffset(58, 28), C.Crimson, C.Gold, 4); btnSearch.Position = UDim2.new(1, -10, 0, 48); btnSearch.AnchorPoint = Vector2.new(1, 0); btnSearch.TextSize = 10; btnSearch.Parent = drawer
local chipRow = Instance.new("Frame", drawer); chipRow.Size = UDim2.new(1, -20, 0, 22); chipRow.Position = UDim2.fromOffset(10, 82); chipRow.BackgroundTransparency = 1; do local chG = Instance.new("UIGridLayout", chipRow); chG.CellSize = UDim2.new(0.235, 0, 1, 0); chG.CellPadding = UDim2.fromOffset(4, 0) end

local bodyTools = Instance.new("Frame", drawer); bodyTools.Size = UDim2.new(1, -20, 0, 106); bodyTools.Position = UDim2.fromOffset(10, 108); bodyTools.BackgroundColor3 = C.Surface; bodyTools.Visible = false; corner(bodyTools, 8); stroke(bodyTools, C.Plum, 1, 0.3)
local skinLbl = Instance.new("TextLabel", bodyTools); skinLbl.Size = UDim2.new(1, -12, 0, 15); skinLbl.Position = UDim2.fromOffset(8, 4); skinLbl.BackgroundTransparency = 1; skinLbl.TextXAlignment = Enum.TextXAlignment.Left; skinLbl.Font = Enum.Font.Nunito; skinLbl.TextSize = 10; skinLbl.TextColor3 = C.Silver
local skinRow = Instance.new("Frame", bodyTools); skinRow.Size = UDim2.new(1, -16, 0, 20); skinRow.Position = UDim2.fromOffset(8, 21); skinRow.BackgroundTransparency = 1; do local skG = Instance.new("UIGridLayout", skinRow); skG.CellSize = UDim2.new(0.112, 0, 1, 0); skG.CellPadding = UDim2.fromOffset(3, 0) end
for _, hex in { "#EADBD7", "#DEC6BF", "#CCA89B", "#B88C78", "#966954", "#754C3B", "#523328", "#C8C1D1" } do
	local sb = Instance.new("TextButton", skinRow); sb.Text = ""; sb.BackgroundColor3 = Color3.fromHex(hex); corner(sb, 10); stroke(sb, C.Silver, 1, 0.3)
	sb.Activated:Connect(function() evCustomizeBody:FireServer({ SkinHex = hex }) end)
end
local scaleRow = Instance.new("Frame", bodyTools); scaleRow.Size = UDim2.new(1, -16, 0, 50); scaleRow.Position = UDim2.fromOffset(8, 48); scaleRow.BackgroundTransparency = 1; do local scG = Instance.new("UIGridLayout", scaleRow); scG.CellSize = UDim2.new(0.48, 0, 0, 22); scG.CellPadding = UDim2.fromOffset(6, 4) end
local curH, curW = 1.02, 0.78
local bTall = pillBtn("", UDim2.fromOffset(80, 22), C.Ink, C.Plum, 6); bTall.TextSize = 10; bTall.Parent = scaleRow
local bShort = pillBtn("", UDim2.fromOffset(80, 22), C.Ink, C.Plum, 6); bShort.TextSize = 10; bShort.Parent = scaleRow
local bWide = pillBtn("", UDim2.fromOffset(80, 22), C.Ink, C.Plum, 6); bWide.TextSize = 10; bWide.Parent = scaleRow
local bSlim = pillBtn("", UDim2.fromOffset(80, 22), C.Ink, C.Plum, 6); bSlim.TextSize = 10; bSlim.Parent = scaleRow
bTall.Activated:Connect(function() curH = math.clamp(curH + 0.05, 0.85, 1.18); evCustomizeBody:FireServer({ Height = curH }) end)
bShort.Activated:Connect(function() curH = math.clamp(curH - 0.05, 0.85, 1.18); evCustomizeBody:FireServer({ Height = curH }) end)
bWide.Activated:Connect(function() curW = math.clamp(curW + 0.05, 0.65, 1.08); evCustomizeBody:FireServer({ Width = curW }) end)
bSlim.Activated:Connect(function() curW = math.clamp(curW - 0.05, 0.65, 1.08); evCustomizeBody:FireServer({ Width = curW }) end)

local statusBar = Instance.new("Frame", drawer); statusBar.Size = UDim2.new(1, -20, 0, 22); statusBar.Position = UDim2.fromOffset(10, 108); statusBar.BackgroundTransparency = 1
local statusLbl = Instance.new("TextLabel", statusBar); statusLbl.Size = UDim2.new(0.42, 0, 1, 0); statusLbl.BackgroundTransparency = 1; statusLbl.TextXAlignment = Enum.TextXAlignment.Left; statusLbl.Font = Enum.Font.Nunito; statusLbl.TextSize = 10; statusLbl.TextColor3 = C.Silver
local btnHeadTog = edBtn("", UDim2.fromOffset(58, 20), C.CrimsonDark, C.Rose, 4); btnHeadTog.Position = UDim2.new(1, -128, 0, 1); btnHeadTog.AnchorPoint = Vector2.new(1, 0); btnHeadTog.TextSize = 9; btnHeadTog.Visible = false; btnHeadTog.Parent = statusBar
btnHeadTog.Activated:Connect(function() evEquipAsset:FireServer({ Id = 0, ToggleHeadless = true }) end)
local btnShuffleCat = edBtn("НОВЫЕ", UDim2.fromOffset(54, 20), C.CrimsonDark, C.Gold, 4); btnShuffleCat.Position = UDim2.new(1, -68, 0, 1); btnShuffleCat.AnchorPoint = Vector2.new(1, 0); btnShuffleCat.TextSize = 9; btnShuffleCat.Parent = statusBar
local btnClearCat = edBtn("", UDim2.fromOffset(62, 20), C.SurfaceHi, C.Silver, 4); btnClearCat.Position = UDim2.new(1, 0, 0, 1); btnClearCat.AnchorPoint = Vector2.new(1, 0); btnClearCat.TextSize = 9; btnClearCat.Parent = statusBar

local scroll = Instance.new("ScrollingFrame", drawer); scroll.Size = UDim2.new(1, -20, 1, -140); scroll.Position = UDim2.fromOffset(10, 134); scroll.BackgroundTransparency = 1; scroll.ScrollBarThickness = 3; scroll.ScrollBarImageColor3 = C.Crimson; scroll.CanvasSize = UDim2.fromOffset(0, 0); scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
local grid = Instance.new("UIGridLayout", scroll); grid.CellSize = UDim2.new(0.475, 0, 0, 112); grid.CellPadding = UDim2.fromOffset(6, 6)

local camDock = Instance.new("Frame", studioHud); camDock.Size = UDim2.fromOffset(68, 278); camDock.Position = UDim2.new(1, -14, 0.5, 10); camDock.AnchorPoint = Vector2.new(1, 0.5); camDock.BackgroundColor3 = C.Ink; camDock.BackgroundTransparency = 0.08; corner(camDock, 6); stroke(camDock, C.Plum, 1, 0.25)
do
	local cdTopLine = Instance.new("Frame", camDock); cdTopLine.Size = UDim2.new(1, 0, 0, 2); cdTopLine.BackgroundColor3 = C.Gold; cdTopLine.BorderSizePixel = 0
	local camL = Instance.new("UIListLayout", camDock); camL.Padding = UDim.new(0, 5); camL.HorizontalAlignment = Enum.HorizontalAlignment.Center; camL.VerticalAlignment = Enum.VerticalAlignment.Center; camL.SortOrder = Enum.SortOrder.LayoutOrder
end
local camHdr = Instance.new("TextLabel", camDock); camHdr.Size = UDim2.fromOffset(54, 14); camHdr.BackgroundTransparency = 1; camHdr.LayoutOrder = 0; camHdr.Font = Enum.Font.Montserrat; camHdr.TextSize = 8; camHdr.TextColor3 = C.Gold; camHdr.Text = "КАДР"
local camBtns: { [string]: TextButton } = {}
for idx, pId in { "FULL", "FACE", "UPPER", "LEGS" } do
	local b = edBtn("", UDim2.fromOffset(54, 26), if idx == 1 then C.Crimson else C.Surface, if idx == 1 then C.Gold else C.Plum, 4, "LEFT"); b.LayoutOrder = idx; b.TextSize = 9; b.Parent = camDock; camBtns[pId] = b
	b.Activated:Connect(function()
		for k, btn in camBtns do
			btn.BackgroundColor3 = if k == pId then C.Crimson else C.Surface
			local ab = btn:FindFirstChild("AccentBar"); if ab and ab:IsA("Frame") then ab.BackgroundColor3 = if k == pId then C.Gold else C.Plum end
		end
		sigCamPreset:Fire(pId)
	end)
end
do
	local zRow = Instance.new("Frame", camDock); zRow.Size = UDim2.fromOffset(54, 24); zRow.BackgroundTransparency = 1; zRow.LayoutOrder = 5
	local bZp = edBtn("+", UDim2.fromOffset(25, 24), C.Surface, C.Gold, 4); bZp.Parent = zRow; bZp.Activated:Connect(function() sigCamZoom:Fire(1) end)
	local bZm = edBtn("-", UDim2.fromOffset(25, 24), C.Surface, C.Gold, 4); bZm.Position = UDim2.fromOffset(29, 0); bZm.Parent = zRow; bZm.Activated:Connect(function() sigCamZoom:Fire(-1) end)
	local rRow = Instance.new("Frame", camDock); rRow.Size = UDim2.fromOffset(54, 24); rRow.BackgroundTransparency = 1; rRow.LayoutOrder = 6
	local bRl = edBtn("<", UDim2.fromOffset(25, 24), C.Surface, C.Silver, 4); bRl.Parent = rRow; bRl.Activated:Connect(function() evRotateModel:FireServer({ Delta = -45 }) end)
	local bRr = edBtn(">", UDim2.fromOffset(25, 24), C.Surface, C.Silver, 4); bRr.Position = UDim2.fromOffset(29, 0); bRr.Parent = rRow; bRr.Activated:Connect(function() evRotateModel:FireServer({ Delta = 45 }) end)
end
local bCamRst = edBtn("", UDim2.fromOffset(54, 24), C.Surface, C.Plum, 4); bCamRst.LayoutOrder = 7; bCamRst.TextSize = 8; bCamRst.Parent = camDock
bCamRst.Activated:Connect(function() sigCamPreset:Fire("FULL"); evRotateModel:FireServer({ Reset = true }) end)

-- Phase 3: Compact Live Stylist Radar in Dressing Room
local radarBox = Instance.new("Frame", studioHud)
radarBox.Size = UDim2.fromOffset(172, 66); radarBox.Position = UDim2.new(1, -14, 0, drawerTop)
radarBox.AnchorPoint = Vector2.new(1, 0); radarBox.BackgroundColor3 = C.Ink; radarBox.BackgroundTransparency = 0.08
corner(radarBox, 6); stroke(radarBox, C.Gold, 1, 0.3)
local radarHdr = Instance.new("TextLabel", radarBox); radarHdr.Size = UDim2.new(1, -14, 0, 14); radarHdr.Position = UDim2.fromOffset(8, 5); radarHdr.BackgroundTransparency = 1; radarHdr.TextXAlignment = Enum.TextXAlignment.Left; radarHdr.Font = Enum.Font.Montserrat; radarHdr.TextSize = 8; radarHdr.TextColor3 = C.Gold; radarHdr.Text = "01 // РАДАР СТИЛИСТА"
local radarPulse = Instance.new("TextLabel", radarBox); radarPulse.Size = UDim2.new(1, -14, 0, 18); radarPulse.Position = UDim2.fromOffset(8, 20); radarPulse.BackgroundTransparency = 1; radarPulse.TextXAlignment = Enum.TextXAlignment.Left; radarPulse.Font = Enum.Font.Montserrat; radarPulse.TextSize = 11; radarPulse.TextColor3 = C.Ivory; radarPulse.Text = "ИСКРА · 0%"
local radarBar = Instance.new("Frame", radarBox); radarBar.Size = UDim2.new(1, -16, 0, 6); radarBar.Position = UDim2.fromOffset(8, 40); radarBar.BackgroundColor3 = C.Surface; radarBar.BorderSizePixel = 0; corner(radarBar, 3)
local radarFill = Instance.new("Frame", radarBar); radarFill.Size = UDim2.fromScale(0.1, 1); radarFill.BackgroundColor3 = C.Crimson; radarFill.BorderSizePixel = 0; corner(radarFill, 3)
local radarSub = Instance.new("TextLabel", radarBox); radarSub.Size = UDim2.new(1, -14, 0, 14); radarSub.Position = UDim2.fromOffset(8, 49); radarSub.BackgroundTransparency = 1; radarSub.TextXAlignment = Enum.TextXAlignment.Left; radarSub.Font = Enum.Font.Nunito; radarSub.TextSize = 9; radarSub.TextColor3 = C.Silver; radarSub.Text = "Собери теги темы!"

local function updateStylistRadar()
end

local orbitHint = Instance.new("TextLabel", studioHud); orbitHint.Size = UDim2.fromOffset(420, 18); orbitHint.Position = UDim2.new(0.56, 0, 1, -70); orbitHint.AnchorPoint = Vector2.new(0.5, 1); orbitHint.BackgroundTransparency = 1; orbitHint.Font = Enum.Font.Nunito; orbitHint.TextSize = 10; orbitHint.TextColor3 = C.Silver; orbitHint.TextTransparency = 0.25
local actionDock = Instance.new("Frame", studioHud); actionDock.Size = UDim2.fromOffset(356, 50); actionDock.Position = UDim2.new(1, -14, 1, -14); actionDock.AnchorPoint = Vector2.new(1, 1); actionDock.BackgroundColor3 = C.Ink; actionDock.BackgroundTransparency = 0.08; corner(actionDock, 6); stroke(actionDock, C.Plum, 1, 0.25)
local btnReset = edBtn("", UDim2.fromOffset(80, 36), C.Surface, C.Rose, 4); btnReset.Position = UDim2.fromOffset(7, 7); btnReset.TextSize = 10; btnReset.Parent = actionDock
local btnRand = edBtn("", UDim2.fromOffset(108, 36), C.SurfaceHi, C.Silver, 4, "BOTTOM"); btnRand.Position = UDim2.fromOffset(92, 7); btnRand.TextSize = 10; btnRand.Parent = actionDock
local btnRunway = edBtn("", UDim2.fromOffset(144, 36), C.Ivory, C.Gold, 4, "LEFT"); btnRunway.TextColor3 = C.InkDark; btnRunway.Position = UDim2.fromOffset(205, 7); btnRunway.TextSize = 12; btnRunway.Parent = actionDock
btnReset.Activated:Connect(function() evResetModel:FireServer() end)
btnRand.Activated:Connect(function() evRandomize:FireServer() end)
btnRunway.Activated:Connect(function()
	if inOnlineMode and evStartOnline then
		if onlineReadySent then return end
		onlineReadySent = true
		btnRunway.Text = if lang == "RU" then "ГОТОВО!" else "READY!"
		btnRunway.BackgroundColor3 = C.Mint; btnRunway.TextColor3 = C.InkDark
		evStartOnline:FireServer("READY_EARLY")
	else
		evSubmitLook:FireServer()
	end
end)

-- 4. КАТАЛОГ И СИНХРОНИЗАЦИЯ
local CATS = { "Body", "Face", "Hair", "Tops", "Bottoms", "Dresses", "FaceAcc", "HeadNeck", "Extra" }
local catBtns: { [string]: TextButton } = {}; local activeCat = "Hair"; local itemsList: { any } = {}; local equippedMap: { [string]: boolean } = {}; local reqToken = 0
local function renderItems()
	for _, ch in scroll:GetChildren() do if not ch:IsA("UIGridLayout") then ch:Destroy() end end
	for _, it in itemsList do
		local key = string.format("%s_%d", tostring(it.ItemType), tonumber(it.Id) or 0); local isEq = equippedMap[key] == true
		local card = Instance.new("TextButton", scroll); card.BackgroundColor3 = if isEq then C.SurfaceHi else C.Surface; card.Text = ""; card.AutoButtonColor = false; corner(card, 9); stroke(card, if isEq then C.Crimson else C.Plum, if isEq then 1.6 else 1, if isEq then 0 else 0.35)
		local imgBg = Instance.new("Frame", card); imgBg.Size = UDim2.new(1, -10, 0, 72); imgBg.Position = UDim2.fromOffset(5, 5); imgBg.BackgroundColor3 = C.Ink; imgBg.BorderSizePixel = 0; corner(imgBg, 7)
		local img = Instance.new("ImageLabel", imgBg); img.Size = UDim2.new(1, -6, 1, -6); img.Position = UDim2.fromOffset(3, 3); img.BackgroundTransparency = 1; img.ScaleType = Enum.ScaleType.Fit; img.Image = tostring(it.Thumb or "")
		if isEq then local dot = Instance.new("TextLabel", card); dot.Size = UDim2.fromOffset(18, 18); dot.Position = UDim2.new(1, -5, 0, 5); dot.AnchorPoint = Vector2.new(1, 0); dot.BackgroundColor3 = C.Gold; dot.TextColor3 = C.Void; dot.Font = Enum.Font.Montserrat; dot.TextSize = 11; dot.Text = "★"; corner(dot, 9) end
		local nm = Instance.new("TextLabel", card); nm.Size = UDim2.new(1, -10, 0, 28); nm.Position = UDim2.new(0, 5, 1, -30); nm.BackgroundTransparency = 1; nm.Font = Enum.Font.Nunito; nm.TextSize = 10; nm.TextColor3 = if isEq then C.Ivory else C.Silver; nm.TextWrapped = true; nm.TextTruncate = Enum.TextTruncate.AtEnd; nm.Text = tostring(it.Name or "ITEM")
		card.Activated:Connect(function() evEquipAsset:FireServer(it) end)
	end
end
local function loadCat(cat: string, kw: string?, forceRefresh: boolean?)
	reqToken += 1; local myT = reqToken; statusLbl.Text = T("LOADING")
	task.spawn(function()
		local ok, res = pcall(function() return fnSearchCatalog:InvokeServer(cat, kw or "", forceRefresh == true) end)
		if myT ~= reqToken then return end
		itemsList = if ok and type(res) == "table" then res else {}; statusLbl.Text = T("FOUND") .. #itemsList; renderItems()
	end)
end
local function switchCat(cat: string)
	activeCat = cat
	for id, b in catBtns do
		b.BackgroundColor3 = if id == cat then C.Crimson else C.Surface
		local ab = b:FindFirstChild("AccentBar"); if ab and ab:IsA("Frame") then ab.BackgroundColor3 = if id == cat then C.Gold else C.Plum end
	end
	local isBody = (cat == "Body"); bodyTools.Visible = isBody; btnHeadTog.Visible = (cat == "Face")
	statusBar.Position = UDim2.fromOffset(10, if isBody then 220 else 108); scroll.Position = UDim2.fromOffset(10, if isBody then 246 else 134); scroll.Size = UDim2.new(1, -20, 1, if isBody then -252 else -140)
	searchBox.Text = ""; loadCat(cat, "", false)
end
for _, cId in CATS do local b = edBtn("", UDim2.fromOffset(68, 26), C.Surface, C.Plum, 4, "BOTTOM"); b.TextSize = 9; b.Parent = catStrip; catBtns[cId] = b; b.Activated:Connect(function() switchCat(cId) end) end
for _, ch in { { "ANIME", "anime" }, { "GOTH", "goth" }, { "Y2K", "y2k" }, { "CHROME", "chrome" } } do local b = edBtn(ch[1], UDim2.fromOffset(55, 22), C.Surface, C.Plum, 4); b.TextSize = 9; b.Parent = chipRow; b.Activated:Connect(function() searchBox.Text = ch[2]; loadCat(activeCat, ch[2], false) end) end
btnSearch.Activated:Connect(function() loadCat(activeCat, searchBox.Text, false) end)
searchBox.FocusLost:Connect(function(enter) if enter then loadCat(activeCat, searchBox.Text, false) end end)
btnClearCat.Activated:Connect(function() evEquipAsset:FireServer({ Id = 0, Category = activeCat, ClearCategory = true }) end)
btnShuffleCat.Activated:Connect(function() loadCat(activeCat, "", true) end)

rebuildTheme = function()
	if not currentThemeObj then return end
	local ov = VENUE_MODES[venueOverrideIdx] or "AUTO"
	local vn = if ov ~= "AUTO" and GameConfig.Venues[ov] then GameConfig.Venues[ov] else GameConfig.GetVenueForTheme(currentThemeObj.Id, activeTwistId)
	local cityTxt = if vn then (if lang == "RU" then vn.NameRU else vn.NameEN) else ""
	themeTitle.TextTruncate = Enum.TextTruncate.AtEnd
	themeTitle.Text = (if lang == "RU" then currentThemeObj.TitleRU else currentThemeObj.TitleEN) .. (if #cityTxt > 0 then ("  ·  " .. cityTxt) else "")
	local reqStr = if lang == "RU" then (currentThemeObj.ReqRU or "") else (currentThemeObj.ReqEN or "")
	themeHintLbl.Text = (if lang == "RU" then currentThemeObj.HintRU else currentThemeObj.HintEN) .. (if #reqStr > 0 then ("  ·  " .. reqStr) else "")
	for _, ch in tagRow:GetChildren() do if ch:IsA("TextLabel") then ch:Destroy() end end
	for _, tg in (currentThemeObj.RequiredTags or currentThemeObj.Tags or {}) do
		local done = currentChecklist and currentChecklist[tg] == true
		local l = Instance.new("TextLabel", tagRow); l.AutomaticSize = Enum.AutomaticSize.X; l.Size = UDim2.new(0, 0, 1, 0); l.BackgroundTransparency = 1; l.Font = Enum.Font.Nunito; l.TextSize = 10; l.TextColor3 = if done then C.Mint else C.Silver; l.Text = (if done then "● " else "○ ") .. string.upper(tg)
	end
	updateStylistRadar()
end
updateStylistRadar = function()
	local nItems = 0; for _ in equippedMap do nItems += 1 end
	local reqs = (currentThemeObj and (currentThemeObj.RequiredTags or currentThemeObj.Tags)) or {}
	local hit = 0
	for _, tg in reqs do if currentChecklist and currentChecklist[tg] then hit += 1 end end
	local pct = math.clamp(math.floor((hit / math.max(#reqs, 1)) * 65 + math.min(nItems, 5) * 7), 0, 100)
	local ru = (lang == "RU")
	local stage = if pct >= 85 then (if ru then "КУТЮР ★" else "COUTURE ★") elseif pct >= 60 then (if ru then "ПОПАДАНИЕ" else "ON THEME") elseif pct >= 30 then (if ru then "ВАЙБ" else "VIBE") else (if ru then "ИСКРА" else "SPARK")
	radarHdr.Text = if ru then "01 // РАДАР СТИЛИСТА" else "01 // STYLIST RADAR"
	radarPulse.Text = string.format("%s · %d%%", stage, pct)
	radarFill.Size = UDim2.fromScale(math.max(0.06, pct / 100), 1)
	radarFill.BackgroundColor3 = if pct >= 85 then C.Gold elseif pct >= 60 then C.Mint elseif pct >= 30 then C.Crimson else C.Silver
	radarSub.Text = string.format(if ru then "Теги: %d/%d  ·  Вещей: %d" else "Tags: %d/%d  ·  Items: %d", hit, #reqs, nItems)
end
local function applyLang()
	issuePill.Text = T("ISSUE"); tagline.Text = T("TAGLINE"); btnPlay.Text = T("M_PLAY"); updateOnlineBtnText(); btnMenuTop.Text = T("M_TOP"); btnMenuRew.Text = T("M_REW"); btnMenuShop.Text = T("M_SHOP"); btnMenuSet.Text = T("M_SET"); passHdr.Text = T("PASS_HDR"); updateShowcaseBtn(); updateVenueBtn()
	setTitle.Text = T("SETTINGS")
	SUI.secAud.Text = T("SET_SEC_AUD"); SUI.lblMusVol.Text = T("MUS_VOL"); SUI.lblSfxVol.Text = T("SFX_VOL"); SUI.lblSetTrk.Text = T("TRK_LBL")
	SUI.secGfx.Text = T("SET_SEC_GFX"); SUI.lblSetGfx.Text = T("GFX_LBL"); SUI.lblSetShd.Text = T("SHD_LBL"); SUI.lblSetPfx.Text = T("PFX_LBL"); SUI.lblSetPrt.Text = T("PRT_LBL"); SUI.lblSetCrd.Text = T("CRD_LBL"); SUI.lblSetRfl.Text = T("RFL_LBL")
	SUI.secSys.Text = T("SET_SEC_SYS"); SUI.lblSetGrain.Text = T("GRAIN_LBL"); SUI.lblSetLang.Text = T("LANG_LBL"); SUI.btnLang.Text = T("LANG_VAL"); btnSetMenu.Text = T("BACK_MENU")
	camHdr.Text = if lang == "RU" then "КАДР" else "FRAME"
	applyAllSettings()
	searchBox.PlaceholderText = T("SEARCH"); btnSearch.Text = T("GO"); btnClearCat.Text = T("CLEAR"); btnHeadTog.Text = T("HEAD_TOG"); btnShuffleCat.Text = T("NEW_SHUF")
	skinLbl.Text = T("SKIN"); bTall.Text = T("TALL_P"); bShort.Text = T("TALL_M"); bWide.Text = T("WIDE_P"); bSlim.Text = T("WIDE_M"); orbitHint.Text = T("HINT")
	btnReset.Text = T("RESET"); btnRand.Text = T("RANDOM"); btnRunway.Text = T("RUNWAY"); camBtns.FULL.Text = T("CAM_FULL"); camBtns.FACE.Text = T("CAM_FACE"); camBtns.UPPER.Text = T("CAM_UPPER"); camBtns.LEGS.Text = T("CAM_LEGS"); bCamRst.Text = T("CAM_RST")
	for _, cId in CATS do catBtns[cId].Text = T("CAT_" .. cId) end
	btnTopLB.Text = if lang == "RU" then "ТОП" else "TOP"
	btnLookbook.Text = if lang == "RU" then "ЛУК" else "LOOKS"
	statusLbl.Text = T("FOUND") .. #itemsList; updateWallet(); rebuildTheme(); updateTwistUI(); sigLangChanged:Fire(lang)
end
SUI.btnLang.Activated:Connect(function() lang = if lang == "RU" then "EN" else "RU"; applyLang() end)
btnPlay.Activated:Connect(function() inOnlineMode = false; onlineInterFrame.Visible = false; podiumBar.Visible = false; evStartSession:FireServer() end)
btnOnline.Activated:Connect(function()
	if evStartOnline then inOnlineMode = true; menuScreen.Visible = false; evStartOnline:FireServer("JOIN") end
end)
btnSetMenu.Activated:Connect(function()
	setModal.Visible = false
	if studioHud then studioHud.Visible = false end
	if onlineInterFrame then onlineInterFrame.Visible = false end
	if podiumBar then podiumBar.Visible = false end
	GameConfig.GetClientSignal("HideRunwayUI"):Fire()
	if inOnlineMode and evStartOnline then
		inOnlineMode = false
		evStartOnline:FireServer("LEAVE")
	else
		evReturnMenu:FireServer()
	end
end)

-- Локальный плавный тикер таймера (без ежесекундного спама StateSync с сервера!)
task.spawn(function()
	while true do
		task.wait(0.25)
		if phaseEndTime > 0 then
			local left = math.max(0, math.ceil(phaseEndTime - workspace:GetServerTimeNow()))
			if left ~= lastShownSec then
				lastShownSec = left
				local txt = string.format("%02d:%02d", math.floor(left / 60), left % 60)
				timerLbl.Text = txt
				timerPill.BackgroundColor3 = if left <= 20 then C.CrimsonDark else C.Surface
				if studioHud.Visible and left > 0 and (left <= 5 or (left <= 20 and left % 2 == 0)) then
					GameConfig.GetClientSignal("Audio_Tick"):Fire(left <= 5)
				end
				if onlineInterFrame.Visible then oiTimer.Text = txt end
			end
		end
	end
end)

local function hookOnlineUI(ch: Instance)
	if ch.Name == "OnlineShowSync" and ch:IsA("RemoteEvent") then
		ch.OnClientEvent:Connect(function(d: any)
			if type(d) ~= "table" then return end
			if type(d.PlayerCount) == "number" then onlinePlayerCount = d.PlayerCount; updateOnlineBtnText() end
			if d.LobbyOnly then return end
			if type(d.PhaseEndTime) == "number" then phaseEndTime = d.PhaseEndTime; lastShownSec = -1 end
			local st = tostring(d.State or "IDLE")
			if st == "INTERMISSION" then
				onlineReadySent = false
				if type(d.TwistId) == "string" then activeTwistId = d.TwistId; updateTwistUI() end
				menuScreen.Visible = false; studioHud.Visible = false; podiumBar.Visible = false
				oiHdr.Text = if lang == "RU" then ("ОНЛАЙН-ШОУ  •  ВЫБОР ТЕМЫ  (" .. tostring(d.PlayerCount or 1) .. "/12)") else ("ONLINE SHOW  •  THEME VOTE  (" .. tostring(d.PlayerCount or 1) .. "/12)")
				local twObj = GameConfig.GetTwistById(activeTwistId)
				if twObj and twObj.Id ~= "NONE" then
					oiSub.Text = "★ " .. (if lang == "RU" then (twObj.RU .. " · " .. twObj.DescRU) else (twObj.EN .. " · " .. twObj.DescEN))
					oiSub.TextColor3 = twObj.Color
				else
					oiSub.Text = if lang == "RU" then "Выбери тему показа на 6 минут" else "Vote for the 6-minute show theme"
					oiSub.TextColor3 = C.Silver
				end
				oiLeave.Text = if lang == "RU" then "ВЫЙТИ" else "LEAVE"
				oiSkip.Text = if lang == "RU" then "НАЧАТЬ СЕЙЧАС →" else "START NOW →"
				oiSkip.Visible = d.IsStudioFallback == true
				local opts = d.ThemeOptions or {}
				table.clear(oiThemeIds)
				for i = 1, 3 do
					local tid = opts[i]
					if tid then
						oiThemeIds[i] = tid
						local th = GameConfig.GetThemeById(tid)
						local vn = GameConfig.GetVenueForTheme(tid, activeTwistId)
						local vCnt = if type(d.ThemeVotes) == "table" then (d.ThemeVotes[tid] or 0) else 0
						oiThemeBtns[i].Text = string.format("%s  ·  %s  (%d)", if lang == "RU" then th.TitleRU else th.TitleEN, vn.Id, vCnt)
						oiThemeBtns[i].BackgroundColor3 = if myThemeVote == tid then C.Crimson else C.Surface
						oiThemeBtns[i].Visible = true
					else
						oiThemeBtns[i].Visible = false
					end
				end
				onlineInterFrame.Visible = true
			elseif st == "DRESSING" then
				onlineReadySent = false
				if type(d.TwistId) == "string" then activeTwistId = d.TwistId; updateTwistUI() end
				onlineInterFrame.Visible = false; podiumBar.Visible = false; myThemeVote = ""
				btnRunway.Text = T("RUNWAY"); btnRunway.BackgroundColor3 = C.Ivory; btnRunway.TextColor3 = C.InkDark
				if d.ThemeId then currentThemeObj = GameConfig.GetThemeById(d.ThemeId); rebuildTheme() end
			elseif st == "RUNWAY_WALK" then
				onlineInterFrame.Visible = false; podiumBar.Visible = false
			elseif st == "PODIUM" then
				onlineInterFrame.Visible = false
				local parts = {}
				if type(d.Podium) == "table" then
					for idx, entry in d.Podium do
						table.insert(parts, string.format("#%d %s (★ %.1f)", idx, tostring(entry.Name or "MODEL"), tonumber(entry.Stars) or 0))
					end
				end
				podiumLbl.Text = if #parts > 0 then table.concat(parts, "   ·   ") else (if lang == "RU" then "★ ФИНАЛЬНЫЙ ПОДИУМ ★" else "★ FINAL PODIUM ★")
				podiumBar.Visible = true
			else
				onlineInterFrame.Visible = false; podiumBar.Visible = false; studioHud.Visible = false; menuScreen.Visible = true
				activeTwistId = "NONE"; updateTwistUI()
				inOnlineMode = false; onlineReadySent = false
			end
		end)
	end
end
for _, ch in Remotes:GetChildren() do hookOnlineUI(ch) end
Remotes.ChildAdded:Connect(hookOnlineUI)

sigHideHud.Event:Connect(function(v: boolean) studioHud.Visible = v end)
sigShowMenu.Event:Connect(function(v: boolean) menuScreen.Visible = v; if v then inOnlineMode = false; onlineInterFrame.Visible = false; podiumBar.Visible = false end end)
evStateSync.OnClientEvent:Connect(function(state: any)
	if type(state.PhaseEndTime) == "number" then phaseEndTime = state.PhaseEndTime; lastShownSec = -1
	elseif state.TimeRemaining ~= nil then local t = math.max(0, math.floor(state.TimeRemaining)); timerLbl.Text = string.format("%02d:%02d", math.floor(t / 60), t % 60); timerPill.BackgroundColor3 = if t <= 20 then C.CrimsonDark else C.Surface end
	if state.IsOnline ~= nil then inOnlineMode = state.IsOnline == true end
	if type(state.MenuShowcaseMode) == "string" then menuShowcaseMode = state.MenuShowcaseMode; updateShowcaseBtn() end
	if state.Phase == "MENU" then activeTwistId = "NONE"; updateTwistUI()
	elseif type(state.TwistId) == "string" then activeTwistId = state.TwistId; updateTwistUI() end
	if state.Phase == "BACKSTAGE" then
		onlineReadySent = false
		btnRunway.Text = T("RUNWAY"); btnRunway.BackgroundColor3 = C.Ivory; btnRunway.TextColor3 = C.InkDark
	end
	if state.ThemeId then currentThemeObj = GameConfig.GetThemeById(state.ThemeId); currentChecklist = state.Checklist; rebuildTheme() end
	if state.Stitch ~= nil then curState.Stitch = state.Stitch end
	if state.Level ~= nil then curState.Level = state.Level end
	if state.RankRU then curState.RankRU = state.RankRU end
	if state.RankEN then curState.RankEN = state.RankEN end
	if state.RankMult then curState.RankMult = state.RankMult end
	if state.PrestigeStars ~= nil then curState.PrestigeStars = state.PrestigeStars end
	if state.IsVIP ~= nil then curState.IsVIP = state.IsVIP end
	updateWallet()
	if state.EquippedCosmetics then applyCosmeticsVisuals(state.EquippedCosmetics) end
	if state.Equipped then
		local changed = false
		for k, v in state.Equipped do if equippedMap[k] ~= v then changed = true; break end end
		if not changed then
			for k in equippedMap do if state.Equipped[k] == nil then changed = true; break end end
		end
		if changed then equippedMap = state.Equipped; renderItems() end
		updateStylistRadar()
	end
end)
task.spawn(function()
	local ok, data = pcall(function() return fnGetProg:InvokeServer() end)
	if ok and type(data) == "table" and type(data.Profile) == "table" then
		local p = data.Profile; curState.Stitch = p.Stitch or 200; curState.Level = p.Level or 1; curState.RankRU = p.RankRU or "СТАЖЁР"; curState.RankEN = p.RankEN or "INTERN"; curState.RankMult = p.RankMult or 1; curState.PrestigeStars = p.PrestigeStars or 0; curState.IsVIP = p.OwnedPasses and p.OwnedPasses.VIP == true
		updateWallet(); applyCosmeticsVisuals(p.EquippedCosmetics)
	end
end)
switchCat("Hair"); applyLang()

