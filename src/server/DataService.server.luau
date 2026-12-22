--!strict
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

-- Используем v1, чтобы сохранился твой набранный уровень и Stitch!
local DATASTORE_NAME = "BackstageCouture_v2"
local store: DataStore? = nil
local lbWinsStore: OrderedDataStore? = nil
local lbLevelStore: OrderedDataStore? = nil
do
	local ok, ds = pcall(function() return DataStoreService:GetDataStore(DATASTORE_NAME) end)
	if ok then store = ds end
	local okW, ws = pcall(function() return DataStoreService:GetOrderedDataStore("BackstageCouture_LB_Wins_v1") end)
	if okW then lbWinsStore = ws end
	local okL, ls = pcall(function() return DataStoreService:GetOrderedDataStore("BackstageCouture_LB_Level_v1") end)
	if okL then lbLevelStore = ls end
end

local function defaultProfile()
	return {
		Stitch = 200,
		XP = 0,
		Level = 1,
		ShowsCompleted = 0,
		OnlineWins = 0,
		BestOverall = 0,
		DailyStreak = 0,
		LastDailyClaim = 0,
		ClaimedQuests = {},
		OwnedPasses = {},
		ProcessedReceipts = {},
		Lookbook = {},
		LastOutfit = nil,
		MenuShowcaseMode = "RANDOM",
		TotalDonated = 0,
		OwnedCosmetics = {
			Poses = { default_stride = true },
			Backdrops = { backstage_noir = true },
			Auras = { none = true },
			Filters = { raw_studio = true },
		},
		EquippedCosmetics = {
			Poses = "default_stride",
			Backdrops = "backstage_noir",
			Auras = "none",
			Filters = "raw_studio",
		},
		_Meta = { LockJobId = game.JobId, LockTime = os.time() },
	}
end

local profiles: { [Player]: any } = {}
local profileLoadedOk: { [Player]: boolean } = {}
local loadingPlayers: { [Player]: boolean } = {}
local userNameCache: { [number]: string } = {}
local lbCache: { [string]: { t: number, list: { any } } } = {}

local function reconcile(p: any)
	local def = defaultProfile()
	for k, v in def do
		if p[k] == nil then p[k] = v end
	end
	if type(p.ClaimedQuests) ~= "table" then p.ClaimedQuests = {} end
	if type(p.OwnedPasses) ~= "table" then p.OwnedPasses = {} end
	if type(p.ProcessedReceipts) ~= "table" then p.ProcessedReceipts = {} end
	if type(p.Lookbook) ~= "table" then p.Lookbook = {} end
	if p.OnlineWins == nil then p.OnlineWins = 0 end
	if p.MenuShowcaseMode ~= "LAST" then p.MenuShowcaseMode = "RANDOM" end
	if type(p.OwnedCosmetics) ~= "table" then p.OwnedCosmetics = {} end
	if type(p.EquippedCosmetics) ~= "table" then p.EquippedCosmetics = {} end

	for cat, tbl in def.OwnedCosmetics do
		if type(p.OwnedCosmetics[cat]) ~= "table" then
			p.OwnedCosmetics[cat] = table.clone(tbl)
		else
			for defId in tbl do p.OwnedCosmetics[cat][defId] = true end
		end
	end
	for cat, val in def.EquippedCosmetics do
		if type(p.EquippedCosmetics[cat]) ~= "string" then
			p.EquippedCosmetics[cat] = val
		end
	end
	for _, r in GameConfig.Progression.Ranks do
		if (tonumber(p.Level) or 1) >= r.MinLevel and r.Free then
			p.OwnedCosmetics[r.Free.Cat][r.Free.Id] = true
		end
	end
	return p
end

local function retryUpdate(key: string, fn: (any) -> any): (boolean, any)
	if not store then return false, "NoStore" end
	local lastErr: any = nil
	for attempt = 1, 3 do
		local ok, res = pcall(function() return (store :: DataStore):UpdateAsync(key, fn) end)
		if ok then return true, res end
		lastErr = res
		if string.find(tostring(res), "403") or string.find(tostring(res), "StudioAccessToApisNotAllowed") then
			store = nil; return false, res
		end
		task.wait(0.4 * attempt)
	end
	return false, lastErr
end

local function loadProfile(player: Player)
	loadingPlayers[player] = true
	if not store then
		profiles[player] = reconcile(defaultProfile())
		profileLoadedOk[player] = false
		loadingPlayers[player] = nil
		return
	end
	local ok, data = retryUpdate("P_" .. tostring(player.UserId), function(old: any)
		local p = reconcile(if type(old) == "table" then old else defaultProfile())
		p._Meta = { LockJobId = game.JobId, LockTime = os.time() }
		return p, { player.UserId }
	end)
	local loaded = (ok and type(data) == "table")
	profileLoadedOk[player] = loaded
	profiles[player] = reconcile(if loaded then data else defaultProfile())
	loadingPlayers[player] = nil
end

local function saveProfile(player: Player, release: boolean): boolean
	local p = profiles[player]
	if not p then return true end
	local okSave = true
	if store then
		if profileLoadedOk[player] == true then
			local snap = table.clone(p)
			snap._Meta = { LockJobId = if release then nil else game.JobId, LockTime = os.time() }
			local ok = retryUpdate("P_" .. tostring(player.UserId), function()
				return snap, { player.UserId }
			end)
			okSave = ok
		else
			okSave = false
		end
	end
	if release then
		profiles[player] = nil
		profileLoadedOk[player] = nil
		loadingPlayers[player] = nil
	end
	return okSave
end

Players.PlayerAdded:Connect(loadProfile)
for _, plr in Players:GetPlayers() do task.spawn(loadProfile, plr) end
Players.PlayerRemoving:Connect(function(p) saveProfile(p, true) end)
game:BindToClose(function()
	local rem = 0
	for plr in profiles do rem += 1; task.spawn(function() saveProfile(plr, true); rem -= 1 end) end
	local deadline = os.clock() + (if RunService:IsStudio() then 2 else 20)
	while rem > 0 and os.clock() < deadline do task.wait(0.1) end
end)

local bus = ServerStorage:FindFirstChild("_ServiceBus") or Instance.new("Folder", ServerStorage)
bus.Name = "_ServiceBus"
local fnData = bus:FindFirstChild("DataService") or Instance.new("BindableFunction", bus)
fnData.Name = "DataService"

(fnData :: BindableFunction).OnInvoke = function(action: string, player: Player, a1: any, a2: any, a3: any): any
	local deadline = os.clock() + 6
	while (loadingPlayers[player] or not profiles[player]) and os.clock() < deadline do task.wait(0.05) end
	if not profiles[player] then
		profiles[player] = reconcile(defaultProfile())
		profileLoadedOk[player] = false
	end
	local p = profiles[player]

	if action == "GetProfile" then
		local rank, stars = GameConfig.GetRankInfo(p.Level)
		return {
			Stitch = p.Stitch, XP = p.XP, Level = p.Level, NextLevelXP = GameConfig.GetXPForLevel(p.Level),
			ShowsCompleted = p.ShowsCompleted, OnlineWins = p.OnlineWins or 0, BestOverall = p.BestOverall,
			MenuShowcaseMode = p.MenuShowcaseMode or "RANDOM",
			DailyStreak = p.DailyStreak, LastDailyClaim = p.LastDailyClaim,
			ClaimedQuests = table.clone(p.ClaimedQuests), OwnedPasses = table.clone(p.OwnedPasses),
			OwnedCosmetics = p.OwnedCosmetics, EquippedCosmetics = table.clone(p.EquippedCosmetics),
			RankId = rank.Id, RankRU = rank.RU, RankEN = rank.EN, RankMult = rank.Mult,
			RankColorHex = rank.Color:ToHex(), PrestigeStars = stars,
		}
	elseif action == "AddStitch" then
		local amt = math.max(0, math.floor(tonumber(a1) or 0))
		if a2 == true then
			local rank = GameConfig.GetRankInfo(p.Level)
			amt = math.floor(amt * rank.Mult + 0.5)
			if p.OwnedPasses.VIP then amt *= 2 end
		end
		p.Stitch += amt
		return p.Stitch, amt
	elseif action == "SpendStitch" then
		local cost = math.max(0, math.floor(tonumber(a1) or 0))
		if p.Stitch < cost then return false, p.Stitch end
		p.Stitch -= cost
		return true, p.Stitch
	elseif action == "BuyCosmetic" then
		local cat, id, cost = tostring(a1), tostring(a2), math.max(0, math.floor(tonumber(a3) or 0))
		p.OwnedCosmetics[cat] = p.OwnedCosmetics[cat] or {}
		if p.OwnedCosmetics[cat][id] then return true, "УЖЕ ОТКРЫТО", p.Stitch end
		if p.Stitch < cost then return false, "НЕ ХВАТАЕТ STITCH", p.Stitch end
		p.Stitch -= cost
		p.OwnedCosmetics[cat][id] = true
		p.EquippedCosmetics[cat] = id
		return true, "КУПЛЕНО И НАДЕТО!", p.Stitch
	elseif action == "EquipCosmetic" then
		local cat, id = tostring(a1), tostring(a2)
		if p.OwnedCosmetics[cat] and p.OwnedCosmetics[cat][id] then
			p.EquippedCosmetics[cat] = id
			return true, "АКТИВИРОВАНО!"
		end
		return false, "НЕ КУПЛЕНО"
	elseif action == "AddXP" then
		local amt = math.max(0, math.floor(tonumber(a1) or 0))
		if p.OwnedPasses.DoubleXP then amt *= 2 end
		p.XP += amt
		local leveledUp = false
		while p.XP >= GameConfig.GetXPForLevel(p.Level) do
			p.XP -= GameConfig.GetXPForLevel(p.Level)
			p.Level += 1
			leveledUp = true
			if p.Level > 30 then p.Stitch += 400 end
			for _, r in GameConfig.Progression.Ranks do
				if p.Level == r.MinLevel and r.Free then
					p.OwnedCosmetics[r.Free.Cat][r.Free.Id] = true
				end
			end
		end
		return p.Level, p.XP, GameConfig.GetXPForLevel(p.Level), leveledUp, amt
	elseif action == "RecordShow" then
		p.ShowsCompleted += 1
		local ov = tonumber(a1) or 0
		if ov > p.BestOverall then p.BestOverall = ov end
		lbCache.Level = nil; lbCache.Wins = nil
		if lbLevelStore then pcall(function() lbLevelStore:SetAsync(tostring(player.UserId), p.Level) end) end
		return true
	elseif action == "RecordWin" then
		p.OnlineWins = (p.OnlineWins or 0) + 1
		lbCache.Wins = nil; lbCache.Level = nil
		if lbWinsStore then pcall(function() lbWinsStore:SetAsync(tostring(player.UserId), p.OnlineWins) end) end
		return p.OnlineWins
	elseif action == "SaveLastOutfit" then
		if type(a1) == "table" then p.LastOutfit = a1 end
		return true
	elseif action == "GetLastOutfit" then
		return p.LastOutfit
	elseif action == "SetMenuMode" then
		p.MenuShowcaseMode = if tostring(a1) == "LAST" then "LAST" else "RANDOM"
		return p.MenuShowcaseMode
	elseif action == "GetLeaderboard" then
		local sortBy = if tostring(a1) == "Level" then "Level" else "Wins"
		local cached = lbCache[sortBy]
		if cached and os.clock() - cached.t < 15 then
			return cached.list
		end
		local byUid: { [number]: any } = {}
		for plr, pr in profiles do
			if plr.Parent and type(pr) == "table" then
				userNameCache[plr.UserId] = plr.DisplayName
				local rRU, rEN = GameConfig.GetRankForLevel(pr.Level or 1)
				byUid[plr.UserId] = {
					UserId = plr.UserId, Name = plr.DisplayName,
					Level = pr.Level or 1, Wins = pr.OnlineWins or 0,
					BestOverall = pr.BestOverall or 0,
					RankRU = rRU, RankEN = rEN,
				}
			end
		end
		local ord = if sortBy == "Level" then lbLevelStore else lbWinsStore
		if ord then
			local okL, pages = pcall(function() return ord:GetSortedAsync(false, 12) end)
			if okL and pages then
				local okP, page = pcall(function() return pages:GetCurrentPage() end)
				if okP and type(page) == "table" then
					for _, row in page do
						local uid = tonumber(row.key)
						if uid and not byUid[uid] then
							local nm = userNameCache[uid]
							if not nm then
								local okN, fetched = pcall(function() return Players:GetNameFromUserIdAsync(uid) end)
								if okN and fetched then nm = fetched; userNameCache[uid] = fetched end
							end
							local val = tonumber(row.value) or 0
							local lvl = if sortBy == "Level" then val else 1
							local rRU, rEN = GameConfig.GetRankForLevel(lvl)
							byUid[uid] = {
								UserId = uid, Name = nm or ("STYLIST #" .. uid),
								Level = lvl, Wins = if sortBy == "Wins" then val else 0,
								BestOverall = 0, RankRU = rRU, RankEN = rEN,
							}
						end
					end
				end
			end
		end
		local list = {}
		for _, entry in byUid do table.insert(list, entry) end
		table.sort(list, function(a, b)
			if sortBy == "Level" then
				if a.Level ~= b.Level then return a.Level > b.Level end
				return a.Wins > b.Wins
			else
				if a.Wins ~= b.Wins then return a.Wins > b.Wins end
				return a.Level > b.Level
			end
		end)
		while #list > 15 do table.remove(list) end
		lbCache[sortBy] = { t = os.clock(), list = list }
		return list
	elseif action == "HasProcessedReceipt" then
		p.ProcessedReceipts = if type(p.ProcessedReceipts) == "table" then p.ProcessedReceipts else {}
		return p.ProcessedReceipts[tostring(a1)] ~= nil
	elseif action == "MarkReceiptProcessed" then
		p.ProcessedReceipts = if type(p.ProcessedReceipts) == "table" then p.ProcessedReceipts else {}
		p.ProcessedReceipts[tostring(a1)] = os.time()
		local keys = {}
		for k, ts in p.ProcessedReceipts do table.insert(keys, { k = k, ts = tonumber(ts) or 0 }) end
		if #keys > 50 then
			table.sort(keys, function(a, b) return a.ts < b.ts end)
			for i = 1, #keys - 50 do p.ProcessedReceipts[keys[i].k] = nil end
		end
		return true
	elseif action == "SaveNow" then
		return saveProfile(player, false)
	elseif action == "GrantPass" then p.OwnedPasses[tostring(a1)] = true; return true
	elseif action == "SetDaily" then p.DailyStreak = tonumber(a1) or 1; p.LastDailyClaim = tonumber(a2) or os.time(); return true
	elseif action == "MarkQuestClaimed" then p.ClaimedQuests[tostring(a1)] = true; return true
	elseif action == "AddDonated" then p.TotalDonated += math.max(0, tonumber(a1) or 0); return p.TotalDonated
	elseif action == "GetLookbook" then
		local hasPro = p.OwnedPasses.LookbookPro == true
		return { Slots = p.Lookbook, MaxSlots = if hasPro then 8 else 2, HasPro = hasPro }
	elseif action == "SaveLookbookSlot" then
		local hasPro = p.OwnedPasses.LookbookPro == true
		local maxSlots = if hasPro then 8 else 2
		local idx = math.floor(tonumber(a1) or 0)
		if idx < 1 or idx > 8 then return false, "НЕВЕРНЫЙ СЛОТ" end
		if idx > maxSlots then return false, "НУЖЕН LOOKBOOK PRO (+6 СЛОТОВ)" end
		if type(a2) ~= "table" then return false, "ОШИБКА ОБРАЗА" end
		p.Lookbook[tostring(idx)] = a2
		return true, "СОХРАНЕНО В СЛОТ #" .. idx
	elseif action == "DeleteLookbookSlot" then
		local idx = math.floor(tonumber(a1) or 0)
		if idx < 1 or idx > 8 then return false, "НЕВЕРНЫЙ СЛОТ" end
		p.Lookbook[tostring(idx)] = nil
		return true, "СЛОТ #" .. idx .. " ОЧИЩЕН"
	end
	return nil
end

