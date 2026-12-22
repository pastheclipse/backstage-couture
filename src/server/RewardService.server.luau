--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local evStateSync = Remotes:WaitForChild("StateSync") :: RemoteEvent
local fnGetProg = Remotes:WaitForChild("GetProgression") :: RemoteFunction
local fnClaimDaily = Remotes:WaitForChild("ClaimDaily") :: RemoteFunction
local fnClaimQuest = Remotes:WaitForChild("ClaimQuest") :: RemoteFunction
local fnBuyStore = Remotes:WaitForChild("BuyStoreItem") :: RemoteFunction
local fnBuyStitch = Remotes:WaitForChild("BuyStitchItem") :: RemoteFunction
local fnEquipStitch = Remotes:WaitForChild("EquipStitchItem") :: RemoteFunction
local fnUseBoost = Remotes:WaitForChild("UseRoundBoost") :: RemoteFunction

local bus = ServerStorage:WaitForChild("_ServiceBus")
local fnData = bus:WaitForChild("DataService") :: BindableFunction

local function triggerRunwayHype(player: Player)
	local ts = os.time() + 600
	workspace:SetAttribute("RunwayHypeUntil", ts)
	workspace:SetAttribute("RunwayHypeHost", player.DisplayName)
	for _, o in Players:GetPlayers() do
		if o ~= player then pcall(function() fnData:Invoke("AddStitch", o, 50, false) end) end
	end
	local rz = workspace:FindFirstChild("RunwayZone")
	local fp = rz and rz:FindFirstChild("FinalePetals")
	local pe = fp and fp:FindFirstChild("PetalBurst")
	if pe and pe:IsA("ParticleEmitter") then pe:Emit(50) end
	local evShow = Remotes:FindFirstChild("RunwayShowEvent")
	if evShow and evShow:IsA("RemoteEvent") then
		evShow:FireAllClients("HYPE_BURST", { host = player.DisplayName, bonusPct = 25, untilTs = ts })
	end
end

local function pushWalletSync(player: Player)
	local roundBus = bus:FindFirstChild("RoundManager")
	if roundBus and roundBus:IsA("BindableFunction") then
		local ok, synced = pcall(function() return roundBus:Invoke("SyncPlayerState", player) end)
		if ok and synced then return end
	end
	local prof = fnData:Invoke("GetProfile", player)
	if prof then
		evStateSync:FireClient(player, {
			Stitch = prof.Stitch,
			XP = prof.XP,
			Level = prof.Level,
			RankId = prof.RankId,
			RankRU = prof.RankRU,
			RankEN = prof.RankEN,
			RankMult = prof.RankMult,
			RankColorHex = prof.RankColorHex,
			PrestigeStars = prof.PrestigeStars,
			IsVIP = prof.OwnedPasses and prof.OwnedPasses.VIP == true,
			EquippedCosmetics = prof.EquippedCosmetics,
		})
	end
end

local function computeDaily(prof: any): (boolean, number)
	local now = os.time()
	local last = tonumber(prof.LastDailyClaim) or 0
	local streak = tonumber(prof.DailyStreak) or 0
	local diff = now - last
	local canClaim = (last == 0) or (diff >= 20 * 3600)
	local nextDay = if last == 0 or diff >= 48 * 3600 then 1 else ((streak % 7) + 1)
	if not canClaim then
		nextDay = math.clamp(streak, 1, 7)
	end
	return canClaim, nextDay
end

fnGetProg.OnServerInvoke = function(player: Player)
	local prof = fnData:Invoke("GetProfile", player)
	if not prof then return nil end
	local canClaim, nextDay = computeDaily(prof)
	return {
		Profile = prof,
		CanClaimDaily = canClaim,
		NextDailyDay = nextDay,
	}
end

fnClaimDaily.OnServerInvoke = function(player: Player)
	local prof = fnData:Invoke("GetProfile", player)
	if not prof then return false, "ОШИБКА ПРОФИЛЯ" end
	local canClaim, nextDay = computeDaily(prof)
	if not canClaim then return false, "УЖЕ ПОЛУЧЕНО СЕГОДНЯ" end

	local reward = GameConfig.DailyRewards[nextDay] or 100
	fnData:Invoke("SetDaily", player, nextDay, os.time())
	fnData:Invoke("AddStitch", player, reward, false)
	fnData:Invoke("AddXP", player, 40)
	pushWalletSync(player)
	return true, string.format("+%d STITCH (ДЕНЬ %d)", reward, nextDay)
end

fnClaimQuest.OnServerInvoke = function(player: Player, questId: any)
	if type(questId) ~= "string" then return false, "INVALID" end
	local prof = fnData:Invoke("GetProfile", player)
	if not prof then return false, "ОШИБКА ПРОФИЛЯ" end
	if prof.ClaimedQuests[questId] then return false, "УЖЕ ПОЛУЧЕНО" end

	local qDef = nil
	for _, q in GameConfig.Quests do
		if q.Id == questId then qDef = q; break end
	end
	if not qDef then return false, "ЗАДАНИЕ НЕ НАЙДЕНО" end

	local cur = tonumber(prof[qDef.StatKey]) or 0
	if cur < qDef.Target then return false, "ЕЩЁ НЕ ВЫПОЛНЕНО" end

	fnData:Invoke("MarkQuestClaimed", player, questId)
	fnData:Invoke("AddStitch", player, qDef.RewardStitch, false)
	fnData:Invoke("AddXP", player, qDef.RewardXP)
	pushWalletSync(player)
	return true, string.format("+%d STITCH  +%d XP", qDef.RewardStitch, qDef.RewardXP)
end

local function findShopItem(cat: string, id: string)
	local list = GameConfig.Progression.Shop[cat]
	if not list then return nil end
	for _, it in list do
		if it.Id == id then return it end
	end
	return nil
end

fnBuyStitch.OnServerInvoke = function(player: Player, cat: any, id: any)
	if type(cat) ~= "string" or type(id) ~= "string" then return false, "INVALID" end
	local item = findShopItem(cat, id)
	if not item then return false, "НЕ НАЙДЕНО" end
	local prof = fnData:Invoke("GetProfile", player)
	if not prof then return false, "ОШИБКА ПРОФИЛЯ" end
	if (prof.RankId or 1) < item.MinRank then
		return false, string.format("НУЖЕН РАНГ %d+", item.MinRank)
	end
	local ok, msg = fnData:Invoke("BuyCosmetic", player, cat, id, item.Cost)
	if ok then pushWalletSync(player) end
	return ok, msg
end

fnEquipStitch.OnServerInvoke = function(player: Player, cat: any, id: any)
	if type(cat) ~= "string" or type(id) ~= "string" then return false, "INVALID" end
	local ok, msg = fnData:Invoke("EquipCosmetic", player, cat, id)
	if ok then pushWalletSync(player) end
	return ok, msg
end

fnUseBoost.OnServerInvoke = function(player: Player, boostId: any)
	if type(boostId) ~= "string" then return false, "INVALID" end
	local boostDef = nil
	for _, b in GameConfig.Progression.Boosts do
		if b.Id == boostId then boostDef = b; break end
	end
	if not boostDef then return false, "НЕ НАЙДЕНО" end
	local roundBus = bus:FindFirstChild("RoundManager")
	if not roundBus or not roundBus:IsA("BindableFunction") then return false, "НЕТ АКТИВНОГО РАУНДА" end

	local okSpend = fnData:Invoke("SpendStitch", player, boostDef.Cost)
	if not okSpend then return false, "НЕ ХВАТАЕТ STITCH" end

	local okApply, applied = pcall(function() return roundBus:Invoke("ApplyBoost", player, boostId) end)
	if not okApply or not applied then
		fnData:Invoke("AddStitch", player, boostDef.Cost, false)
		return false, "РАБОТАЕТ ТОЛЬКО В СТУДИИ"
	end
	pushWalletSync(player)
	return true, boostDef.RU
end

fnBuyStore.OnServerInvoke = function(player: Player, prodId: any)
	if type(prodId) ~= "string" then return false, "INVALID" end
	local prod = nil
	for _, p in GameConfig.StoreProducts do
		if p.Id == prodId then prod = p; break end
	end
	if not prod then return false, "НЕ НАЙДЕНО" end

	if prod.RobloxId and prod.RobloxId > 0 then
		if prod.Kind == "GamePass" then
			pcall(function() MarketplaceService:PromptGamePassPurchase(player, prod.RobloxId) end)
		else
			pcall(function() MarketplaceService:PromptProductPurchase(player, prod.RobloxId) end)
		end
		return true, "ОТКРЫТО ОКНО ROBLOX"
	elseif RunService:IsStudio() then
		-- Тестовый режим в Studio (пока не вставлены реальные RobloxId)
		if prod.PassKey then
			fnData:Invoke("GrantPass", player, prod.PassKey)
		end
		if prod.StitchGrant and prod.StitchGrant > 0 then
			fnData:Invoke("AddStitch", player, prod.StitchGrant, false)
		end
		fnData:Invoke("AddDonated", player, prod.PriceRobux)
		if prod.Id == "runway_hype" then triggerRunwayHype(player) end
		pushWalletSync(player)
		return true, "АКТИВИРОВАНО (STUDIO ТЕСТ)"
	end
	return false, "СКОРО В ПРОДАЖЕ"
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
	if not purchased then return end
	for _, prod in GameConfig.StoreProducts do
		if prod.Kind == "GamePass" and prod.RobloxId == passId and prod.PassKey then
			fnData:Invoke("GrantPass", player, prod.PassKey)
			pushWalletSync(player)
		end
	end
end)

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local plr = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not plr then return Enum.ProductPurchaseDecision.NotProcessedYet end
	if fnData:Invoke("HasProcessedReceipt", plr, receiptInfo.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	for _, prod in GameConfig.StoreProducts do
		if prod.Kind == "DevProduct" and prod.RobloxId == receiptInfo.ProductId then
			if prod.StitchGrant and prod.StitchGrant > 0 then
				fnData:Invoke("AddStitch", plr, prod.StitchGrant, false)
			end
			fnData:Invoke("AddDonated", plr, prod.PriceRobux)
			if prod.Id == "runway_hype" then triggerRunwayHype(plr) end
			fnData:Invoke("MarkReceiptProcessed", plr, receiptInfo.PurchaseId)
			local saved = fnData:Invoke("SaveNow", plr)
			pushWalletSync(plr)
			if saved == false then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function checkOwnedPasses(player: Player)
	for _, prod in GameConfig.StoreProducts do
		if prod.Kind == "GamePass" and prod.RobloxId and prod.RobloxId > 0 and prod.PassKey then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, prod.RobloxId)
			if ok and owns then
				fnData:Invoke("GrantPass", player, prod.PassKey)
			end
		end
	end
end

Players.PlayerAdded:Connect(function(player: Player)
	task.delay(0.8, function()
		if player.Parent then
			checkOwnedPasses(player)
			pushWalletSync(player)
		end
	end)
end)



