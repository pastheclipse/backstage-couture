--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = {}

GameConfig.ThemeDurationSeconds = 240

GameConfig.Pacing = {
	SoloDressing = 240,
	OnlineDressing = 360,
	BlitzSolo = 120,
	BlitzOnline = 150,
	Intermission = 18,
	SoloIntermission = 10,
	WalkSec = 18,
	PodiumSec = 18,
}

GameConfig.Palette = {
	Ink = Color3.fromHex("#0E0E12"),
	Charcoal = Color3.fromHex("#14141A"),
	Panel = Color3.fromHex("#1C1C24"),
	DustyPlum = Color3.fromHex("#323240"),
	DarkBerry = Color3.fromHex("#2B1822"),
	HotBerry = Color3.fromHex("#FF2E5B"),
	LavenderGrey = Color3.fromHex("#A6A6B4"),
	OffWhite = Color3.fromHex("#F7F6F3"),
	Gold = Color3.fromHex("#E8C987"),
}

GameConfig.Assets = {
	DitherGrainTexture = "",
	CatwalkAnimationId = "rbxassetid://507777826",
	MusicStudio = "rbxassetid://137371629954964",
	MusicRunway = "rbxassetid://86891717418609",
	SfxCameraShutter = "rbxassetid://17208312548",
	SfxApplause = "rbxassetid://9112766176",
	SfxSting = "rbxassetid://1844294132",
	SfxHeelStep = "",
}

GameConfig.AudioDefaults = {
	MusicVol = 0.35,
	SfxVol = 0.50,
	TrackMode = "AUTO",
	TrackIndex = 0,
	CrossfadeSec = 1.2,
	LoadTimeoutSec = 1.5,
	MaxBGM = { MENU = 0.16, STUDIO = 0.18, RUNWAY = 0.24 },
	MaxSFX = { Shutter = 0.28, Applause = 0.26, Sting = 0.22, Tick = 0.12 },
}

GameConfig.Soundtracks = {
	MENU = {
		{ Id = "MENU_VELVET", NameRU = "ВЕЛЬВЕТОВЫЙ ЛАУНЖ", NameEN = "VELVET EDITORIAL", SoundId = "rbxassetid://9043996460", BPM = 68, Gain = 1.05 },
		{ Id = "MENU_ELEGANCE", NameRU = "ТИХАЯ РОСКОШЬ", NameEN = "HIGH ELEGANCE", SoundId = "rbxassetid://9043998687", BPM = 90, Gain = 1.02 },
		{ Id = "MENU_FOYER", NameRU = "НОЧНОЕ ФОЙЕ", NameEN = "MIDNIGHT FOYER", SoundId = "rbxassetid://1842189158", BPM = 96, Gain = 1.00 },
		{ Id = "MENU_MILAN", NameRU = "МИЛАН ЛАУНЖ", NameEN = "MILAN LOUNGE", SoundId = "rbxassetid://104812126942523", BPM = 92, Gain = 0.96 },
	},
	STUDIO = {
		{ Id = "STU_VOGUE", NameRU = "АТЕЛЬЕ ВОГ", NameEN = "ATELIER VOGUE", SoundId = "rbxassetid://9043999068", BPM = 119, Gain = 1.00 },
		{ Id = "STU_CHIC", NameRU = "ПАРИЖСКИЙ ШИК", NameEN = "PARISIAN CHIC", SoundId = "rbxassetid://9044001841", BPM = 115, Gain = 1.02 },
		{ Id = "STU_TRES", NameRU = "ТРЭ ШИК АТЕЛЬЕ", NameEN = "TRES CHIC ATELIER", SoundId = "rbxassetid://9043997302", BPM = 100, Gain = 1.00 },
		{ Id = "STU_LOFI", NameRU = "НЕОНОВЫЙ ЛОУ-ФАЙ", NameEN = "NEON SIDEWALKS LO-FI", SoundId = "rbxassetid://119721983234750", BPM = 94, Gain = 0.95 },
	},
	RUNWAY = {
		{ Id = "ALK", NameRU = "АЛКИТРАН 132 BPM", NameEN = "ALKITRAN 132 BPM", SoundId = "rbxassetid://86891717418609", BPM = 132, Gain = 0.92, Venues = { "CATHEDRAL", "TOKYO" }, Flagship = true },
		{ Id = "SNOB", NameRU = "КУТЮР БАСС-ХАУС", NameEN = "HAUTE BASS HOUSE", SoundId = "rbxassetid://9043996823", BPM = 125, Gain = 1.00, Venues = { "PARIS", "MILAN" } },
		{ Id = "HIGH", NameRU = "МИЛАН ПУЛЬС", NameEN = "MILAN PULSE", SoundId = "rbxassetid://9043997901", BPM = 121, Gain = 1.00, Venues = { "MILAN", "TOKYO" } },
		{ Id = "RDY", NameRU = "ПОДИУМ ЭЛИТ", NameEN = "CATWALK ELITE", SoundId = "rbxassetid://9044000402", BPM = 124, Gain = 1.02, Venues = { "PARIS", "TOKYO" } },
		{ Id = "BLK", NameRU = "БЛЭКАУТ ТЕХНО", NameEN = "BLACKOUT TECHNO", SoundId = "rbxassetid://120323130978542", BPM = 134, Gain = 0.94, Venues = { "CATHEDRAL", "MILAN" } },
		{ Id = "IND", NameRU = "ИНДАСТРИАЛ ТЕХНО", NameEN = "INDUSTRIAL TECHNO", SoundId = "rbxassetid://140420168611046", BPM = 128, Gain = 0.95, Venues = { "MILAN", "CATHEDRAL" } },
	},
}

GameConfig.RunwayTracks = GameConfig.Soundtracks.RUNWAY

GameConfig.ThemeVisuals = {
	GOTH = { Neon = Color3.fromHex("#FF2E5B"), Accent = Color3.fromHex("#8B1A3B"), Rim = Color3.fromHex("#FF2E5B"), FX = "Fog" },
	ANIME = { Neon = Color3.fromHex("#FF7EB6"), Accent = Color3.fromHex("#FFB3D6"), Rim = Color3.fromHex("#FF9EC7"), FX = "Sparkles" },
	Y2K = { Neon = Color3.fromHex("#64D2FF"), Accent = Color3.fromHex("#FF4DC4"), Rim = Color3.fromHex("#64D2FF"), FX = "Sparkles" },
	ANGEL_DEMON = { Neon = Color3.fromHex("#F5F2EC"), Accent = Color3.fromHex("#FF2E5B"), Rim = Color3.fromHex("#F7F6F3"), FX = "Fog" },
	ACADEMIA = { Neon = Color3.fromHex("#E8C987"), Accent = Color3.fromHex("#6E4A35"), Rim = Color3.fromHex("#E8C987"), FX = "Fog" },
	GRUNGE = { Neon = Color3.fromHex("#B088F9"), Accent = Color3.fromHex("#FF2E5B"), Rim = Color3.fromHex("#B088F9"), FX = "Fog" },
	COQUETTE = { Neon = Color3.fromHex("#FF8CB8"), Accent = Color3.fromHex("#E8C987"), Rim = Color3.fromHex("#FFB3D1"), FX = "Sparkles" },
	VAMPIRE = { Neon = Color3.fromHex("#D91644"), Accent = Color3.fromHex("#6B0F26"), Rim = Color3.fromHex("#FF2E5B"), FX = "Fog" },
	CASUAL = { Neon = Color3.fromHex("#C4C8D4"), Accent = Color3.fromHex("#64D2FF"), Rim = Color3.fromHex("#C4C8D4"), FX = "None" },
	FROST = { Neon = Color3.fromHex("#B8E6FF"), Accent = Color3.fromHex("#E6F4FF"), Rim = Color3.fromHex("#A0D8FF"), FX = "Snow" },
	TECHWEAR = { Neon = Color3.fromHex("#00E5B0"), Accent = Color3.fromHex("#1F3A3D"), Rim = Color3.fromHex("#00E5B0"), FX = "Fog" },
	VISUAL_KEI = { Neon = Color3.fromHex("#FF2E5B"), Accent = Color3.fromHex("#6F42C1"), Rim = Color3.fromHex("#FF2E5B"), FX = "Fog" },
	FAIRY_GRUNGE = { Neon = Color3.fromHex("#8CE99A"), Accent = Color3.fromHex("#A6A6B4"), Rim = Color3.fromHex("#8CE99A"), FX = "Sparkles" },
	OLD_MONEY = { Neon = Color3.fromHex("#E8C987"), Accent = Color3.fromHex("#F5F2EC"), Rim = Color3.fromHex("#E8C987"), FX = "Sparkles" },
	MET_GALA = { Neon = Color3.fromHex("#F5D78E"), Accent = Color3.fromHex("#FF2E5B"), Rim = Color3.fromHex("#F5D78E"), FX = "Sparkles" },
	CYBER_IDOL = { Neon = Color3.fromHex("#FF5AE0"), Accent = Color3.fromHex("#64D2FF"), Rim = Color3.fromHex("#64D2FF"), FX = "Sparkles" },
	GYARU = { Neon = Color3.fromHex("#FF9AD5"), Accent = Color3.fromHex("#E8C987"), Rim = Color3.fromHex("#FF9AD5"), FX = "Sparkles" },
	ROYAL_NOIR = { Neon = Color3.fromHex("#E8C987"), Accent = Color3.fromHex("#2B1822"), Rim = Color3.fromHex("#F7F6F3"), FX = "Fog" },
}

function GameConfig.GetThemeVisual(themeId: string?)
	if type(themeId) == "string" and GameConfig.ThemeVisuals[themeId] then
		return GameConfig.ThemeVisuals[themeId]
	end
	return GameConfig.ThemeVisuals.GOTH
end

GameConfig.Venues = {
	TOKYO = {
		Id = "TOKYO", NameRU = "ТОКИО · ARASAKA", NameEN = "TOKYO · ARASAKA",
		SideMain = "TOKYO GALLERY", SideSub = "SHIBUYA  ·  AOYAMA  ·  GINZA",
		CatwalkColor = Color3.fromRGB(148, 144, 156), CatwalkMat = Enum.Material.SmoothPlastic, CatwalkRef = 0.26,
		FloorColor = Color3.fromRGB(28, 30, 38), CeilingColor = Color3.fromRGB(36, 34, 46), PortalColor = Color3.fromRGB(48, 46, 54),
		ClockTime = 20.40, Brightness = 0.92, EnvDiffuse = 0.52, EnvSpecular = 0.92, Exposure = -0.18,
		Ambient = Color3.fromRGB(38, 30, 54), OutdoorAmbient = Color3.fromRGB(28, 22, 46),
		ShiftTop = Color3.fromRGB(255, 198, 214), ShiftBot = Color3.fromRGB(58, 26, 82),
		AtmoDensity = 0.28, AtmoOffset = 0.22, AtmoColor = Color3.fromRGB(58, 24, 56), AtmoDecay = Color3.fromRGB(20, 10, 32), AtmoGlare = 0.38, AtmoHaze = 3.20,
		BloomInt = 0.26, BloomSize = 22, BloomThr = 2.45,
		CCBri = -0.02, CCCon = 0.14, CCSat = 0.10, CCTint = Color3.fromRGB(246, 238, 252),
		SunRays = false, SunRaysInt = 0.0, SunRaysSpread = 0.10,
		BeamColor = Color3.fromRGB(255, 214, 224), NeonDefault = Color3.fromHex("#FF2A3C"),
	},
	PARIS = {
		Id = "PARIS", NameRU = "ПАРИЖ · ATELIER", NameEN = "PARIS · ATELIER",
		SideMain = "GRAND ATELIER", SideSub = "PARIS  ·  PLACE VENDOME",
		CatwalkColor = Color3.fromRGB(238, 232, 224), CatwalkMat = Enum.Material.Marble, CatwalkRef = 0.16,
		FloorColor = Color3.fromRGB(214, 204, 190), CeilingColor = Color3.fromRGB(242, 236, 228), PortalColor = Color3.fromRGB(236, 228, 216),
		ClockTime = 16.85, Brightness = 1.48, EnvDiffuse = 0.78, EnvSpecular = 0.68, Exposure = -0.22,
		Ambient = Color3.fromRGB(122, 110, 98), OutdoorAmbient = Color3.fromRGB(116, 98, 82),
		ShiftTop = Color3.fromRGB(255, 228, 186), ShiftBot = Color3.fromRGB(162, 138, 114),
		AtmoDensity = 0.14, AtmoOffset = 0.18, AtmoColor = Color3.fromRGB(238, 212, 178), AtmoDecay = Color3.fromRGB(186, 152, 118), AtmoGlare = 0.32, AtmoHaze = 1.65,
		BloomInt = 0.14, BloomSize = 18, BloomThr = 3.10,
		CCBri = -0.01, CCCon = 0.09, CCSat = 0.06, CCTint = Color3.fromRGB(255, 247, 236),
		SunRays = true, SunRaysInt = 0.11, SunRaysSpread = 0.62,
		BeamColor = Color3.fromRGB(255, 238, 198), NeonDefault = Color3.fromHex("#E6C882"),
	},
	MILAN = {
		Id = "MILAN", NameRU = "МИЛАН · BRUTAL", NameEN = "MILAN · BRUTAL",
		SideMain = "MILANO MONOLITH", SideSub = "PORTA NUOVA  ·  CHROME",
		CatwalkColor = Color3.fromRGB(132, 144, 160), CatwalkMat = Enum.Material.Metal, CatwalkRef = 0.42,
		FloorColor = Color3.fromRGB(26, 30, 38), CeilingColor = Color3.fromRGB(24, 28, 36), PortalColor = Color3.fromRGB(52, 58, 70),
		ClockTime = 22.20, Brightness = 1.05, EnvDiffuse = 0.44, EnvSpecular = 1.00, Exposure = -0.14,
		Ambient = Color3.fromRGB(36, 46, 62), OutdoorAmbient = Color3.fromRGB(24, 34, 52),
		ShiftTop = Color3.fromRGB(182, 228, 255), ShiftBot = Color3.fromRGB(28, 52, 78),
		AtmoDensity = 0.24, AtmoOffset = 0.15, AtmoColor = Color3.fromRGB(26, 52, 78), AtmoDecay = Color3.fromRGB(12, 20, 34), AtmoGlare = 0.42, AtmoHaze = 2.40,
		BloomInt = 0.28, BloomSize = 20, BloomThr = 2.35,
		CCBri = -0.03, CCCon = 0.22, CCSat = -0.22, CCTint = Color3.fromRGB(228, 242, 255),
		SunRays = false, SunRaysInt = 0.0, SunRaysSpread = 0.10,
		BeamColor = Color3.fromHex("#3CE8FF"), NeonDefault = Color3.fromHex("#3CE8FF"),
	},
	CATHEDRAL = {
		Id = "CATHEDRAL", NameRU = "СОБОР · NOIR", NameEN = "CATHEDRAL · NOIR",
		SideMain = "VELVET CATHEDRAL", SideSub = "NOIR COUTURE  ·  SANCTUM",
		CatwalkColor = Color3.fromRGB(72, 26, 36), CatwalkMat = Enum.Material.Fabric, CatwalkRef = 0.04,
		FloorColor = Color3.fromRGB(22, 16, 24), CeilingColor = Color3.fromRGB(24, 18, 26), PortalColor = Color3.fromRGB(40, 30, 42),
		ClockTime = 0.25, Brightness = 0.78, EnvDiffuse = 0.38, EnvSpecular = 0.74, Exposure = -0.10,
		Ambient = Color3.fromRGB(48, 22, 30), OutdoorAmbient = Color3.fromRGB(28, 12, 20),
		ShiftTop = Color3.fromRGB(255, 192, 134), ShiftBot = Color3.fromRGB(84, 18, 34),
		AtmoDensity = 0.30, AtmoOffset = 0.16, AtmoColor = Color3.fromRGB(92, 20, 38), AtmoDecay = Color3.fromRGB(30, 8, 16), AtmoGlare = 0.34, AtmoHaze = 3.60,
		BloomInt = 0.30, BloomSize = 28, BloomThr = 2.15,
		CCBri = -0.02, CCCon = 0.19, CCSat = 0.08, CCTint = Color3.fromRGB(255, 232, 222),
		SunRays = false, SunRaysInt = 0.0, SunRaysSpread = 0.10,
		BeamColor = Color3.fromHex("#FF2A4F"), NeonDefault = Color3.fromHex("#FF2A4F"),
	},
}

GameConfig.StudioLighting = {
	TOKYO = {
		ClockTime = 17.8, Brightness = 1.14, EnvDiffuse = 0.65, EnvSpecular = 0.65, Exposure = -0.08,
		Ambient = Color3.fromRGB(104, 96, 112), OutdoorAmbient = Color3.fromRGB(92, 82, 104),
		ShiftTop = Color3.fromRGB(255, 236, 244), ShiftBot = Color3.fromRGB(120, 104, 132),
		AtmoDensity = 0.08, AtmoOffset = 0.20, AtmoColor = Color3.fromRGB(198, 184, 206), AtmoDecay = Color3.fromRGB(112, 96, 124), AtmoGlare = 0.15, AtmoHaze = 0.80,
		BloomInt = 0.12, BloomSize = 16, BloomThr = 2.85,
		CCBri = 0.0, CCCon = 0.07, CCSat = 0.04, CCTint = Color3.fromRGB(252, 247, 252),
		SunRays = false, SunRaysInt = 0.0, SunRaysSpread = 0.10,
	},
	PARIS = {
		ClockTime = 16.4, Brightness = 1.22, EnvDiffuse = 0.65, EnvSpecular = 0.65, Exposure = -0.08,
		Ambient = Color3.fromRGB(118, 108, 98), OutdoorAmbient = Color3.fromRGB(108, 96, 86),
		ShiftTop = Color3.fromRGB(255, 242, 222), ShiftBot = Color3.fromRGB(142, 128, 112),
		AtmoDensity = 0.08, AtmoOffset = 0.20, AtmoColor = Color3.fromRGB(228, 214, 196), AtmoDecay = Color3.fromRGB(156, 138, 118), AtmoGlare = 0.15, AtmoHaze = 0.80,
		BloomInt = 0.12, BloomSize = 16, BloomThr = 2.85,
		CCBri = 0.0, CCCon = 0.06, CCSat = 0.04, CCTint = Color3.fromRGB(255, 250, 242),
		SunRays = false, SunRaysInt = 0.0, SunRaysSpread = 0.10,
	},
	MILAN = {
		ClockTime = 14.5, Brightness = 1.16, EnvDiffuse = 0.65, EnvSpecular = 0.65, Exposure = -0.08,
		Ambient = Color3.fromRGB(96, 104, 114), OutdoorAmbient = Color3.fromRGB(84, 94, 106),
		ShiftTop = Color3.fromRGB(236, 246, 255), ShiftBot = Color3.fromRGB(104, 118, 136),
		AtmoDensity = 0.08, AtmoOffset = 0.20, AtmoColor = Color3.fromRGB(194, 208, 224), AtmoDecay = Color3.fromRGB(102, 118, 138), AtmoGlare = 0.15, AtmoHaze = 0.80,
		BloomInt = 0.12, BloomSize = 16, BloomThr = 2.85,
		CCBri = 0.0, CCCon = 0.09, CCSat = -0.04, CCTint = Color3.fromRGB(244, 249, 255),
		SunRays = false, SunRaysInt = 0.0, SunRaysSpread = 0.10,
	},
	CATHEDRAL = {
		ClockTime = 18.2, Brightness = 1.08, EnvDiffuse = 0.65, EnvSpecular = 0.65, Exposure = -0.08,
		Ambient = Color3.fromRGB(108, 90, 94), OutdoorAmbient = Color3.fromRGB(92, 74, 80),
		ShiftTop = Color3.fromRGB(255, 232, 214), ShiftBot = Color3.fromRGB(124, 88, 96),
		AtmoDensity = 0.08, AtmoOffset = 0.20, AtmoColor = Color3.fromRGB(214, 186, 184), AtmoDecay = Color3.fromRGB(118, 86, 92), AtmoGlare = 0.15, AtmoHaze = 0.80,
		BloomInt = 0.12, BloomSize = 16, BloomThr = 2.85,
		CCBri = -0.01, CCCon = 0.09, CCSat = 0.05, CCTint = Color3.fromRGB(255, 244, 238),
		SunRays = false, SunRaysInt = 0.0, SunRaysSpread = 0.10,
	},
}

GameConfig.VenueStudioPalettes = {
	TOKYO = { Wall = Color3.fromRGB(68, 60, 88), Accent = Color3.fromRGB(92, 78, 120), Trim = Color3.fromRGB(224, 198, 148), Floor = Color3.fromRGB(54, 50, 66), WinSky = Color3.fromRGB(78, 36, 92), Key = Color3.fromRGB(246, 238, 255), Rim = Color3.fromRGB(255, 92, 142), Fill = Color3.fromRGB(178, 152, 224) },
	PARIS = { Wall = Color3.fromRGB(192, 178, 162), Accent = Color3.fromRGB(168, 152, 134), Trim = Color3.fromRGB(224, 192, 126), Floor = Color3.fromRGB(162, 148, 134), WinSky = Color3.fromRGB(228, 198, 164), Key = Color3.fromRGB(255, 244, 226), Rim = Color3.fromRGB(255, 218, 164), Fill = Color3.fromRGB(244, 226, 206) },
	MILAN = { Wall = Color3.fromRGB(74, 82, 98), Accent = Color3.fromRGB(96, 108, 128), Trim = Color3.fromRGB(196, 210, 228), Floor = Color3.fromRGB(56, 62, 74), WinSky = Color3.fromRGB(36, 66, 102), Key = Color3.fromRGB(226, 244, 255), Rim = Color3.fromRGB(68, 224, 255), Fill = Color3.fromRGB(132, 174, 216) },
	CATHEDRAL = { Wall = Color3.fromRGB(82, 44, 56), Accent = Color3.fromRGB(114, 52, 70), Trim = Color3.fromRGB(218, 178, 104), Floor = Color3.fromRGB(48, 30, 40), WinSky = Color3.fromRGB(108, 26, 48), Key = Color3.fromRGB(255, 228, 226), Rim = Color3.fromRGB(255, 72, 102), Fill = Color3.fromRGB(182, 98, 122) },
}

GameConfig.ThemeToVenue = {
	Y2K = "TOKYO", TECHWEAR = "TOKYO", CYBER_IDOL = "TOKYO", GYARU = "TOKYO",
	ANIME = "TOKYO", CASUAL = "TOKYO", VISUAL_KEI = "TOKYO",
	OLD_MONEY = "PARIS", COQUETTE = "PARIS", MET_GALA = "PARIS", ACADEMIA = "PARIS", FROST = "PARIS",
	GRUNGE = "MILAN", FAIRY_GRUNGE = "MILAN",
	GOTH = "CATHEDRAL", VAMPIRE = "CATHEDRAL", ANGEL_DEMON = "CATHEDRAL", ROYAL_NOIR = "CATHEDRAL",
}

function GameConfig.GetVenueForTheme(themeId: string?, twistId: string?)
	if twistId == "MONOCHROME" then return GameConfig.Venues.MILAN end
	local vId = if type(themeId) == "string" then (GameConfig.ThemeToVenue[themeId] or "TOKYO") else "TOKYO"
	return GameConfig.Venues[vId] or GameConfig.Venues.TOKYO
end

local DEF_LINES = {
	S = "PURE EDITORIAL PERFECTION. THE FRONT ROW FORGOT TO BREATHE.",
	A = "SHARP SILHOUETTE AND RUNWAY PRECISION. COVER READY!",
	B = "SOLID MOOD — ADD ONE MORE STATEMENT DETAIL FOR TOP GRADE.",
	C = "OFF-THEME OR INCOMPLETE — CHECK THE THEME HINT AT THE TOP.",
}
local DEF_LINES_RU = {
	S = "ЧИСТЫЙ EDITORIAL-ШЕДЕВР! ЗАЛ ЗАМЕР ПОД ВСПЫШКАМИ КАМЕР.",
	A = "СИЛЬНЫЙ СИЛУЭТ И ТОЧНОЕ ПОПАДАНИЕ В ТЕМУ. НА ОБЛОЖКУ!",
	B = "ХОРОШАЯ БАЗА — ДОБАВЬ ЕЩЁ АКСЕССУАР ИЛИ ДЕТАЛЬ ПО ТЕМЕ.",
	C = "ОБРАЗ НЕ ЗАВЕРШЁН ИЛИ НЕ ПО ТЕМЕ — СМОТРИ ПОДСКАЗКУ ТЕМЫ.",
}

local function mkTheme(id, ru, en, hintRU, hintEN, tags, kws, reqType, reqRU, reqEN)
	return {
		Id = id, Title = en, TitleEN = en, TitleRU = ru, Subtitle = hintEN,
		HintRU = hintRU, HintEN = hintEN, DurationSeconds = 240,
		Tags = tags, RequiredTags = tags, Keywords = kws,
		ReqType = reqType or "ACCS_2",
		ReqRU = reqRU or "ТРЕБОВАНИЕ: 2+ аксессуара",
		ReqEN = reqEN or "REQ: 2+ accessories",
		CuratorLines = DEF_LINES, CuratorLinesRU = DEF_LINES_RU,
	}
end

GameConfig.Themes = {
	mkTheme("GOTH", "ГОТИКА", "DARK GOTH", "Чёрное, корсеты, кружево, чокеры, тёмные волосы", "Black outfits, corsets, lace, chokers, dark hair", { "Dark", "Goth", "Accessories" }, { "goth", "dark", "black", "corset", "lace", "choker", "vamp", "skull", "гот", "черн", "чёрн", "корсет", "кружев", "чокер", "мрачн" }, "ACCS_2", "БОНУС: 2+ аксессуара", "BONUS: 2+ accessories"),
	mkTheme("ANIME", "АНИМЕ-КУКЛА", "ANIME DOLL", "Милое аниме-лицо, бантики, юбки, пастель или чёлка", "Cute anime face, bows, skirts, bangs, kawaii vibe", { "Anime", "Cute", "Outfit" }, { "anime", "kawaii", "cute", "doll", "bow", "blush", "ribbon", "skirt", "аниме", "мил", "кукл", "бант", "румян", "юбк", "каваи" }, "HAIR_AND_FACE", "БОНУС: волосы + лицо", "BONUS: hair + face"),
	mkTheme("Y2K", "КИБЕР Y2K", "CYBER Y2K", "Серебро, цепи, очки-визоры, стиль 2000-х", "Silver chrome, chains, visors, baggy 2000s cyber", { "Y2K", "Chrome", "Edge" }, { "y2k", "cyber", "chrome", "silver", "visor", "chain", "baggy", "neon", "кибер", "хром", "серебр", "цеп", "очки", "визор", "неон" }, "HEAD_ACC", "БОНУС: очки или акс. головы", "BONUS: glasses or head acc"),
	mkTheme("ANGEL_DEMON", "АНГЕЛ / ДЕМОН", "ANGEL OR DEMON", "Крылья, рожки или нимб, контраст белого и чёрного", "Wings, horns or halo, light vs dark contrast", { "Wings", "Fantasy", "Contrast" }, { "angel", "demon", "wing", "halo", "horn", "devil", "feather", "ангел", "демон", "крыл", "нимб", "рог", "рожки", "дьявол" }, "FULL_LAYERS", "БОНУС: 5+ элементов образа", "BONUS: 5+ outfit items"),
	mkTheme("ACADEMIA", "ТЁМНАЯ АКАДЕМИЯ", "DARK ACADEMIA", "Пиджаки, клетчатые юбки, очки, галстуки, береты", "Blazers, plaid skirts, glasses, ties, berets", { "Classic", "Smart", "Preppy" }, { "plaid", "school", "blazer", "suit", "tie", "glasses", "beret", "preppy", "клетк", "школ", "пиджак", "галстук", "берет", "очки", "классик" }, "HEAD_ACC", "БОНУС: берет / очки / акс.", "BONUS: beret / glasses / acc"),
	mkTheme("GRUNGE", "УЛИЧНЫЙ ГРАНЖ", "STREET GRUNGE", "Худи, карго, рваный деним, пирсинг, наушники", "Hoodies, cargos, ripped denim, piercings, headphones", { "Grunge", "Street", "Edge" }, { "grunge", "street", "hoodie", "cargo", "jean", "pierc", "headphone", "punk", "гранж", "улиц", "худи", "джинс", "пирсинг", "наушник", "панк" }, "FULL_LAYERS", "БОНУС: 5+ слоёв стиля", "BONUS: 5+ layered items"),
	mkTheme("COQUETTE", "КОКЕТ-ГЛАМУР", "COQUETTE GLAM", "Розовый, бантики, жемчуг, корсеты, воздушные платья", "Pink, bows, pearls, ribbons, glamorous dresses", { "Pink", "Coquette", "Glam" }, { "pink", "coquette", "pearl", "bow", "ribbon", "lace", "glam", "heart", "розов", "кокет", "жемчуг", "бант", "гламур", "сердц" }, "ACCS_2", "БОНУС: 2+ аксессуара", "BONUS: 2+ accessories"),
	mkTheme("VAMPIRE", "БАЛ ВАМПИРОВ", "VAMPIRE BALL", "Длинные платья, алый/бордовый, короны, аристократия", "Long gowns, crimson/burgundy, crowns, royal night", { "Vampire", "Dress", "Royal" }, { "vamp", "gown", "dress", "crimson", "red", "crown", "royal", "cape", "вампир", "плать", "алый", "красн", "бордов", "корон", "плащ" }, "DRESS", "БОНУС: вечернее платье", "BONUS: wear a dress"),
	mkTheme("CASUAL", "ТОКИО СТРИТ", "TOKYO STREET", "Многослойный кэжуал, сумки, кепки, стильная база", "Layered streetwear, bags, caps, cool everyday", { "Casual", "Street", "Cool" }, { "street", "casual", "bag", "cap", "jacket", "sweater", "tokyo", "harajuku", "сумк", "кепк", "куртк", "свитер", "токио", "кэжуал" }, "FULL_LAYERS", "БОНУС: 5+ элементов образа", "BONUS: 5+ outfit items"),
	mkTheme("FROST", "СНЕЖНАЯ КОРОЛЕВА", "FROST QUEEN", "Белый, серебро, мех, светлые волосы, холодный образ", "White, silver, fur trims, pale hair, icy royal look", { "Frost", "White", "Winter" }, { "white", "frost", "ice", "snow", "winter", "fur", "silver", "pale", "бел", "снег", "лед", "лёд", "зим", "мех", "серебр" }, "HEAD_ACC", "БОНУС: корона или головной акс.", "BONUS: crown or head acc"),
	mkTheme("TECHWEAR", "ТЕХВЭР", "TECHWEAR", "Чёрные куртки, маски, ремни, функциональный неон", "Tactical black, masks, straps, neon-trimmed cyber", { "Tech", "Dark", "Edge" }, { "tech", "mask", "ninja", "tactical", "black", "cyber", "strap", "visor", "техвэр", "маск", "тактик", "ремн", "черн", "кибер" }, "HEAD_ACC", "БОНУС: маска / визор / акс.", "BONUS: mask / visor / acc"),
	mkTheme("VISUAL_KEI", "ВИЖУАЛ КЕЙ", "VISUAL KEI", "Экстремальные волосы, цепи, кожа, готик-рок драма", "Dramatic hair, chains, leather, goth-rock stage", { "Goth", "Rock", "Edge" }, { "vkei", "emo", "punk", "rock", "chain", "spike", "leather", "dark", "рок", "панк", "цеп", "кож", "эмо", "гот" }, "ACCS_2", "БОНУС: 2+ аксессуара", "BONUS: 2+ accessories"),
	mkTheme("FAIRY_GRUNGE", "ФЕЙРИ-ГРАНЖ", "FAIRY GRUNGE", "Кружево, рваные вещи, крылышки, зелёные/болотные тона", "Lace, distressed layers, fairy wings, earthy sage", { "Fantasy", "Grunge", "Cute" }, { "fairy", "grunge", "lace", "wing", "moss", "sage", "forest", "leaf", "фейр", "фея", "гранж", "крыл", "кружев", "лес" }, "FULL_LAYERS", "БОНУС: 5+ элементов образа", "BONUS: 5+ outfit items"),
	mkTheme("OLD_MONEY", "ТИХАЯ РОСКОШЬ", "OLD MONEY", "Кремовый, золото, пиджаки, жемчуг, минимализм", "Cream, gold, tailored blazers, pearls, clean chic", { "Classic", "Luxury", "Clean" }, { "beige", "cream", "pearl", "gold", "blazer", "luxury", "old money", "suit", "крем", "беж", "жемчуг", "золот", "пиджак", "люкс" }, "HAIR_AND_FACE", "БОНУС: волосы + лицо", "BONUS: hair + face"),
	mkTheme("MET_GALA", "МЕТ-ГАЛА", "MET GALA", "Короны, золото, драматические платья, шлейфы и авангард", "Sculptural gowns, gold crowns, dramatic avant-garde", { "Royal", "Glam", "Gold" }, { "gala", "gold", "crown", "gown", "dress", "cape", "royal", "angel", "гала", "золот", "корон", "плать", "плащ", "люкс" }, "DRESS", "БОНУС: кутюрное платье", "BONUS: wear a dress"),
	mkTheme("CYBER_IDOL", "КИБЕР-АЙДОЛ", "CYBER IDOL", "Неоновый розовый/циан, наушники, хвостики, сценический вайб", "Neon pink & cyan, headphones, twintails, idol stage", { "Anime", "Cyber", "Neon" }, { "idol", "neon", "pink", "cyan", "headphone", "star", "anime", "y2k", "айдол", "неон", "розов", "наушник", "звезд", "аниме" }, "ACCS_2", "БОНУС: 2+ аксессуара", "BONUS: 2+ accessories"),
	mkTheme("GYARU", "ГЯРУ ХАРАДЗЮКУ", "GYARU HARAJUKU", "Яркие акценты, высокие сапоги, бантики, дерзкий поп", "Bold bows, leopard/pink accents, playful Harajuku", { "Cute", "Pink", "Street" }, { "gyaru", "harajuku", "pink", "bow", "cute", "leopard", "star", "y2k", "гяру", "харадзюк", "розов", "бант", "мил", "леопард" }, "HEAD_ACC", "БОНУС: бант / очки / акс.", "BONUS: bow / glasses / acc"),
	mkTheme("ROYAL_NOIR", "ЧЁРНАЯ КОРОЛЕВА", "ROYAL NOIR", "Обсидиан и золото, корона, плащ, властный силуэт", "Obsidian black & gold, crown, cape, sovereign look", { "Dark", "Royal", "Gold" }, { "black", "gold", "crown", "queen", "royal", "cape", "dress", "dark", "черн", "чёрн", "золот", "корон", "королев", "плащ" }, "ACCS_2", "БОНУС: 2+ аксессуара", "BONUS: 2+ accessories"),
}

GameConfig.DailyRewards = { 100, 150, 220, 300, 420, 600, 1000 }

GameConfig.Quests = {
	{ Id = "q_first_show", TitleRU = "Провести первый показ", TitleEN = "Complete 1 runway show", StatKey = "ShowsCompleted", Target = 1, RewardStitch = 150, RewardXP = 90 },
	{ Id = "q_five_shows", TitleRU = "Провести 5 показов", TitleEN = "Complete 5 runway shows", StatKey = "ShowsCompleted", Target = 5, RewardStitch = 450, RewardXP = 240 },
	{ Id = "q_grade_a", TitleRU = "Получить оценку A (80%+)", TitleEN = "Score 80%+ on a runway", StatKey = "BestOverall", Target = 80, RewardStitch = 300, RewardXP = 180 },
	{ Id = "q_grade_s", TitleRU = "Получить оценку S (90%+)", TitleEN = "Score 90%+ on a runway", StatKey = "BestOverall", Target = 90, RewardStitch = 650, RewardXP = 350 },
	{ Id = "q_level_5", TitleRU = "Достичь 5 уровня стилиста", TitleEN = "Reach Stylist Level 5", StatKey = "Level", Target = 5, RewardStitch = 500, RewardXP = 200 },
}

GameConfig.StoreProducts = {
	{ Id = "vip_pass", Kind = "GamePass", PassKey = "VIP", RobloxId = 0, PriceRobux = 299, StitchGrant = 0, RewardStitch = 0, TitleRU = "VIP ПРОПУСК АТЕЛЬЕ", TitleEN = "VIP ATELIER PASS", DescRU = "x2 Stitch за все показы + золотой бейдж [VIP] + VIP-фон/аура", DescEN = "2x Stitch on all shows + gold [VIP] badge + VIP studio flair" },
	{ Id = "double_xp", Kind = "GamePass", PassKey = "DoubleXP", RobloxId = 0, PriceRobux = 149, StitchGrant = 0, RewardStitch = 0, TitleRU = "x2 ОПЫТ СТИЛИСТА", TitleEN = "2X STYLIST XP", DescRU = "В 2 раза быстрее ранги и бесплатные награды за уровни", DescEN = "Level up and unlock rank rewards twice as fast" },
	{ Id = "theme_director", Kind = "GamePass", PassKey = "ThemeDirector", RobloxId = 0, PriceRobux = 199, StitchGrant = 0, RewardStitch = 0, TitleRU = "РЕЖИССЁР ТЕМЫ", TitleEN = "THEME DIRECTOR", DescRU = "Выбор темы показа 1 раз за сессию / приоритет голоса в онлайне", DescEN = "Pick show theme once per session / priority vote in Online Show" },
	{ Id = "lookbook_pro", Kind = "GamePass", PassKey = "LookbookPro", RobloxId = 0, PriceRobux = 179, StitchGrant = 0, RewardStitch = 0, TitleRU = "ЛУКБУК PRO (+6 СЛОТОВ)", TitleEN = "LOOKBOOK PRO (+6 SLOTS)", DescRU = "+6 слотов сохранения образов и быстрый доступ к избранному", DescEN = "+6 outfit save slots & instant access to favorite looks" },
	{ Id = "photo_studio", Kind = "GamePass", PassKey = "PhotoStudio", RobloxId = 0, PriceRobux = 159, StitchGrant = 0, RewardStitch = 0, TitleRU = "ФОТОСТУДИЯ PRO", TitleEN = "PHOTO STUDIO PRO", DescRU = "Свободная портрет-камера, обложки журнала на подиуме и фильтры", DescEN = "Free portrait camera, magazine cover frames & exclusive filters" },
	{ Id = "extra_layers", Kind = "GamePass", PassKey = "ExtraLayers", RobloxId = 0, PriceRobux = 229, StitchGrant = 0, RewardStitch = 0, TitleRU = "СТИЛИСТ-СЛОИ PRO", TitleEN = "EXTRA ACCESSORY LAYERS", DescRU = "+доп. слоты аксессуаров для сложных авангардных образов", DescEN = "+extra accessory slots for avant-garde layered silhouettes" },
	{ Id = "stitch_500", Kind = "DevProduct", PassKey = nil, RobloxId = 0, PriceRobux = 49, StitchGrant = 500, RewardStitch = 500, TitleRU = "ПАКЕТ 500 STITCH", TitleEN = "500 STITCH PACK", DescRU = "Мгновенное пополнение баланса на 500 Stitch", DescEN = "Instant 500 Stitch balance top-up" },
	{ Id = "stitch_1500", Kind = "DevProduct", PassKey = nil, RobloxId = 0, PriceRobux = 129, StitchGrant = 1500, RewardStitch = 1500, TitleRU = "ПАКЕТ 1500 STITCH", TitleEN = "1500 STITCH PACK", DescRU = "Выгодный запас для поз, фонов и аур", DescEN = "Great value pack for poses, backdrops & auras" },
	{ Id = "stitch_4500", Kind = "DevProduct", PassKey = nil, RobloxId = 0, PriceRobux = 349, StitchGrant = 4500, RewardStitch = 4500, TitleRU = "4500 STITCH «КУТЮР-БОКС»", TitleEN = "4500 STITCH COUTURE BOX", DescRU = "Максимальный запас Stitch для полной коллекции Ателье", DescEN = "Ultimate Stitch reserve for the full Atelier collection" },
	{ Id = "runway_hype", Kind = "DevProduct", PassKey = nil, RobloxId = 0, PriceRobux = 79, StitchGrant = 150, RewardStitch = 150, ServerHype = true, TitleRU = "«ХАЙП ЗАЛА» (+25% ВСЕМ)", TitleEN = "RUNWAY HYPE (+25% ALL)", DescRU = "Дождь из лепестков + вспышки + +25% Stitch ВСЕМ на 10 мин!", DescEN = "Server-wide petals + flashes + 25% Stitch for EVERYONE (10m)!" },
	{ Id = "tip_jar", Kind = "DevProduct", PassKey = nil, RobloxId = 0, PriceRobux = 25, StitchGrant = 200, RewardStitch = 200, TitleRU = "ПОДДЕРЖАТЬ АВТОРА", TitleEN = "CREATOR TIP JAR", DescRU = "Спасибо за поддержку игры! Бонус +200 Stitch", DescEN = "Support the creator! Bonus +200 Stitch" },
}

GameConfig.Progression = {
	Ranks = {
		{ Id = 1, MinLevel = 1, RU = "СТАЖЁР", EN = "INTERN", Mult = 1.00, Color = Color3.fromHex("#C8BBD1"), Free = nil },
		{ Id = 2, MinLevel = 3, RU = "АССИСТЕНТ", EN = "BACKSTAGE HAND", Mult = 1.08, Color = Color3.fromHex("#C4C8D4"), Free = { Cat = "Poses", Id = "confident_strut" } },
		{ Id = 3, MinLevel = 6, RU = "СТИЛИСТ", EN = "EDITORIAL STYLIST", Mult = 1.16, Color = Color3.fromHex("#F07EA6"), Free = { Cat = "Filters", Id = "cold_lavender" } },
		{ Id = 4, MinLevel = 10, RU = "АРТ-ДИРЕКТОР", EN = "ART DIRECTOR", Mult = 1.25, Color = Color3.fromHex("#B088F9"), Free = { Cat = "Backdrops", Id = "midnight_velvet" } },
		{ Id = 5, MinLevel = 15, RU = "КУТЮРЬЕ", EN = "COUTURIER", Mult = 1.35, Color = Color3.fromHex("#E03E52"), Free = { Cat = "Auras", Id = "camera_flash_halo" } },
		{ Id = 6, MinLevel = 20, RU = "МУЗА ПОДИУМА", EN = "RUNWAY MUSE", Mult = 1.45, Color = Color3.fromHex("#F0CE7D"), Free = { Cat = "Poses", Id = "dramatic_hair_flip" } },
		{ Id = 7, MinLevel = 25, RU = "ИКОНА АТЕЛЬЕ", EN = "ATELIER ICON", Mult = 1.55, Color = Color3.fromHex("#FF4D8D"), Free = { Cat = "Filters", Id = "crimson_editorial" } },
		{ Id = 8, MinLevel = 30, RU = "ФАНТОМ МОДЫ", EN = "HAUTE PHANTOM", Mult = 1.65, Color = Color3.fromHex("#F4F0FF"), Free = { Cat = "Backdrops", Id = "gilded_cathedral" } },
	},
	Shop = {
		Poses = {
			{ Id = "default_stride", Cost = 0, MinRank = 1, RU = "ШАГ АТЕЛЬЕ", EN = "ATELIER STRIDE", DescRU = "Базовая уверенная походка", DescEN = "Clean editorial runway walk" },
			{ Id = "confident_strut", Cost = 250, MinRank = 1, RU = "УВЕРЕННЫЙ ШАГ", EN = "CONFIDENT STRUT", DescRU = "Чёткий ритм и рука на бедре", DescEN = "Sharp hip sway & hand-on-hip" },
			{ Id = "cold_editorial_spin", Cost = 450, MinRank = 1, RU = "ХОЛОДНЫЙ РАЗВОРОТ", EN = "EDITORIAL 360° SPIN", DescRU = "Эффектный разворот 360° в финале", DescEN = "Icy 360° pivot at runway apex" },
			{ Id = "doll_wave", Cost = 600, MinRank = 2, RU = "ФАРФОРОВЫЙ ПРИВЕТ", EN = "DOLL WAVE", DescRU = "Наклон головы и милый жест", DescEN = "Head tilt & poised doll wave" },
			{ Id = "dramatic_hair_flip", Cost = 850, MinRank = 3, RU = "ДРАМАТИЧНЫЙ ВЗМАХ", EN = "DRAMATIC TURN", DescRU = "Взгляд через плечо + разворот", DescEN = "Over-the-shoulder glance + spin" },
			{ Id = "double_turn_finale", Cost = 1400, MinRank = 4, RU = "ДВОЙНОЙ ПИРУЭТ", EN = "DOUBLE PIROUETTE", DescRU = "Двойной разворот + журнальная поза", DescEN = "Rapid double spin into freeze" },
		},
		Backdrops = {
			{ Id = "backstage_noir", Cost = 0, MinRank = 1, RU = "АВТО · ПО ТЕМЕ", EN = "AUTO · BY THEME", DescRU = "Меняет стиль гримёрки под город показа", DescEN = "Auto-syncs atelier to the round's runway city", Wall = Color3.fromRGB(182, 168, 152), Accent = Color3.fromRGB(160, 146, 130), Key = Color3.fromRGB(255, 240, 224), Rim = Color3.fromRGB(255, 222, 186) },
			{ Id = "midnight_velvet", Cost = 300, MinRank = 1, RU = "ПОЛУНОЧНЫЙ БАРХАТ", EN = "MIDNIGHT VELVET", DescRU = "Индиго и синий контур", DescEN = "Deep indigo & silver-blue rim", Wall = Color3.fromRGB(66, 62, 108), Accent = Color3.fromRGB(92, 84, 146), Key = Color3.fromRGB(225, 232, 255), Rim = Color3.fromRGB(145, 178, 255) },
			{ Id = "porcelain_daylight", Cost = 400, MinRank = 1, RU = "ФАРФОРОВЫЙ СВЕТ", EN = "PORCELAIN STUDIO", DescRU = "Светлая глянцевая студия", DescEN = "Clean bright cyclorama", Wall = Color3.fromRGB(242, 238, 244), Accent = Color3.fromRGB(208, 202, 216), Key = Color3.fromRGB(255, 255, 255), Rim = Color3.fromRGB(232, 236, 250) },
			{ Id = "blood_moon_red", Cost = 650, MinRank = 2, RU = "КРОВАВАЯ ЛУНА", EN = "BLOOD MOON", DescRU = "Бордо и алые прожекторы", DescEN = "Velvet burgundy & crimson", Wall = Color3.fromRGB(96, 42, 56), Accent = Color3.fromRGB(134, 52, 70), Key = Color3.fromRGB(255, 224, 230), Rim = Color3.fromRGB(255, 68, 98) },
			{ Id = "cold_cyber_neon", Cost = 900, MinRank = 3, RU = "КИБЕР-НЕОН ТОКИО", EN = "CYBER NEON", DescRU = "Неоновый циан и маджента", DescEN = "Split cyan & magenta", Wall = Color3.fromRGB(54, 70, 98), Accent = Color3.fromRGB(74, 102, 138), Key = Color3.fromRGB(190, 250, 255), Rim = Color3.fromRGB(255, 92, 204) },
			{ Id = "gilded_cathedral", Cost = 1800, MinRank = 5, RU = "ПОЗОЛОЧЕННЫЙ ЗАЛ", EN = "GILDED HALL", DescRU = "Тёплый бронзовый бархат", DescEN = "Warm bronze & gold", Wall = Color3.fromRGB(96, 80, 62), Accent = Color3.fromRGB(150, 122, 82), Key = Color3.fromRGB(255, 238, 198), Rim = Color3.fromRGB(242, 196, 102) },
		},
		Auras = {
			{ Id = "none", Cost = 0, MinRank = 1, RU = "БЕЗ ЭФФЕКТА", EN = "NO AURA", DescRU = "Чистый силуэт", DescEN = "No trail", C0 = Color3.new(1,1,1), C1 = Color3.new(1,1,1), Rate = 0, Size = 0 },
			{ Id = "silver_sparkles", Cost = 350, MinRank = 1, RU = "СЕРЕБРЯНАЯ ПЫЛЬ", EN = "SILVER SPARKLES", DescRU = "Мерцающие серебряные искры", DescEN = "Metallic glints", C0 = Color3.fromRGB(248, 250, 255), C1 = Color3.fromRGB(170, 180, 220), Rate = 16, Size = 0.28 },
			{ Id = "camera_flash_halo", Cost = 550, MinRank = 2, RU = "ОРЕОЛ ВСПЫШЕК", EN = "FLASH HALO", DescRU = "Яркие блики папарацци", DescEN = "Strobe glints", C0 = Color3.fromRGB(255, 255, 255), C1 = Color3.fromRGB(235, 210, 255), Rate = 12, Size = 0.45 },
			{ Id = "rose_petals", Cost = 800, MinRank = 2, RU = "ЛЕПЕСТКИ РОЗ", EN = "ROSE PETALS", DescRU = "Алые бархатные лепестки", DescEN = "Crimson petals", C0 = Color3.fromRGB(230, 38, 84), C1 = Color3.fromRGB(115, 16, 42), Rate = 14, Size = 0.36 },
			{ Id = "dark_smoke_trail", Cost = 1200, MinRank = 3, RU = "ЧЁРНЫЙ ШЛЕЙФ", EN = "INK SMOKE", DescRU = "Мистическая тёмная дымка", DescEN = "Editorial ink mist", C0 = Color3.fromRGB(58, 36, 72), C1 = Color3.fromRGB(16, 10, 22), Rate = 18, Size = 0.85 },
		},
		Filters = {
			{ Id = "raw_studio", Cost = 0, MinRank = 1, RU = "ЧИСТЫЙ КАДР", EN = "RAW STUDIO", DescRU = "Стандартный цветокор", DescEN = "Natural grade", Sat = -0.04, Con = 0.13, Bri = 0.01, Tint = Color3.fromRGB(252, 246, 255) },
			{ Id = "vintage_warm", Cost = 300, MinRank = 1, RU = "ТЁПЛЫЙ 35ММ", EN = "VINTAGE 35MM", DescRU = "Аналоговая плёнка", DescEN = "Warm backstage film", Sat = -0.14, Con = 0.16, Bri = 0.02, Tint = Color3.fromRGB(255, 236, 212) },
			{ Id = "cold_lavender", Cost = 450, MinRank = 1, RU = "ХОЛОДНАЯ ЛАВАНДА", EN = "COLD LAVENDER", DescRU = "Аниме-сиреневый тон", DescEN = "Pale violet grade", Sat = -0.18, Con = 0.14, Bri = 0.03, Tint = Color3.fromRGB(230, 218, 255) },
			{ Id = "film_noir_bw", Cost = 750, MinRank = 2, RU = "Ч/Б КИНОНУАР", EN = "FILM NOIR B&W", DescRU = "Журнальный монохром", DescEN = "High-contrast B&W", Sat = -0.95, Con = 0.32, Bri = -0.02, Tint = Color3.fromRGB(245, 245, 252) },
			{ Id = "crimson_editorial", Cost = 1400, MinRank = 3, RU = "АЛЫЙ ГЛЯНЕЦ", EN = "CRIMSON GLOSS", DescRU = "Глубокие тени и алый тон", DescEN = "Rose editorial grade", Sat = -0.38, Con = 0.26, Bri = -0.02, Tint = Color3.fromRGB(255, 214, 226) },
		},
	},
	Boosts = {
		{ Id = "extra_time_30s", Cost = 120, RU = "+30 СЕКУНД К ТАЙМЕРУ", EN = "+30s EXTRA TIME", DescRU = "Добавляет +30с к таймеру", DescEN = "Adds +30s to timer" },
		{ Id = "theme_reroll", Cost = 180, RU = "СМЕНА ТЕМЫ ПОКАЗА", EN = "REROLL THEME", DescRU = "Меняет тему текущего раунда", DescEN = "Rerolls round theme" },
	},
}

GameConfig.Twists = {
	{ Id = "NONE", RU = "", EN = "", DescRU = "", DescEN = "", StitchMult = 1.0, XpMult = 1.0, Color = Color3.fromHex("#C2B4C9") },
	{ Id = "BLITZ_90", RU = "ТВИСТ: БЛИЦ-ПОКАЗ", EN = "TWIST: SPEED BLITZ", DescRU = "Ускоренный раунд · +35% STITCH и +25% XP!", DescEN = "Speed round · +35% STITCH & +25% XP!", Color = Color3.fromHex("#FF2E5B"), DurationOverride = 120, OnlineDurationOverride = 150, StitchMult = 1.35, XpMult = 1.25 },
	{ Id = "DOUBLE_STITCH", RU = "ТВИСТ: x2 STITCH", EN = "TWIST: 2X STITCH", DescRU = "Золотой выпуск! Двойные Stitch за этот показ!", DescEN = "Golden Issue! Double Stitch for this show!", Color = Color3.fromHex("#F0CE7D"), StitchMult = 2.0, XpMult = 1.15 },
	{ Id = "MONOCHROME", RU = "ТВИСТ: МОНОХРОМ", EN = "TWIST: MONOCHROME", DescRU = "Ч/Б показ! +10 к гармонии и +30% STITCH!", DescEN = "B&W Editorial! +10 Harmony & +30% STITCH!", Color = Color3.fromHex("#E6E0EE"), ForceMono = true, StitchMult = 1.30, XpMult = 1.15 },
}

function GameConfig.GetTwistById(id: string?)
	if type(id) == "string" then
		for _, tw in GameConfig.Twists do
			if tw.Id == id then return tw end
		end
	end
	return GameConfig.Twists[1]
end

function GameConfig.RollTwist(lastId: string?, forceTwist: boolean?): string
	if not forceTwist and math.random() >= 0.65 then return "NONE" end
	local pool = {}
	for i = 2, #GameConfig.Twists do
		local id = GameConfig.Twists[i].Id
		if id ~= lastId then table.insert(pool, id) end
	end
	if #pool == 0 then return GameConfig.Twists[2].Id end
	return pool[math.random(1, #pool)]
end

GameConfig.MagazineCovers = {
	{ Id = "NONE", RU = "ЧИСТО", EN = "CLEAN", MinLevel = 1, PassKey = nil, Accent = Color3.fromHex("#C8BBD1") },
	{ Id = "VOGUE_DARK", RU = "NOIR", EN = "NOIR", MinLevel = 1, PassKey = nil, Accent = Color3.fromHex("#D13469") },
	{ Id = "ANIME_ZINE", RU = "ZINE", EN = "ZINE", MinLevel = 1, PassKey = nil, Accent = Color3.fromHex("#F07EA6") },
	{ Id = "GOLD_GALA", RU = "GOLD", EN = "GOLD", MinLevel = 5, PassKey = "PhotoStudio", Accent = Color3.fromHex("#F0CE7D") },
	{ Id = "CYBER_Y2K", RU = "CHROME", EN = "CHROME", MinLevel = 8, PassKey = "PhotoStudio", Accent = Color3.fromHex("#6ECBF5") },
}

function GameConfig.GetThemeById(themeId: string)
	for _, t in GameConfig.Themes do if t.Id == themeId then return t end end
	return GameConfig.Themes[1]
end
function GameConfig.GetXPForLevel(level: number): number
	if level >= 30 then return 12000 end
	return math.floor(120 * (level ^ 1.38) + 60 * level)
end
function GameConfig.GetRankInfo(level: number)
	local chosen = GameConfig.Progression.Ranks[1]
	for _, r in GameConfig.Progression.Ranks do if level >= r.MinLevel then chosen = r end end
	return chosen, if level > 30 then math.floor((level - 30) / 5) else 0
end
function GameConfig.GetRankForLevel(level: number): (string, string)
	local r = GameConfig.GetRankInfo(level)
	return r.RU, r.EN
end
GameConfig.GetRank = GameConfig.GetRankForLevel

function GameConfig.GetClientSignal(name: string): BindableEvent
	local folder = ReplicatedStorage:FindFirstChild("_ClientSignals")
	if not folder then folder = Instance.new("Folder"); folder.Name = "_ClientSignals"; folder.Parent = ReplicatedStorage end
	local ev = folder:FindFirstChild(name)
	if not ev then ev = Instance.new("BindableEvent"); ev.Name = name; ev.Parent = folder end
	return ev :: BindableEvent
end

return GameConfig

