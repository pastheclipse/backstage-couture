--!strict
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

export type EquippedAssetMeta = {
	AssetId: string,
	Name: string,
	Category: string,
	Tags: { string },
	EdgeBonus: number,
}

export type ScoreResult = {
	ThemeMatch: number,
	Completeness: number,
	StyleEdge: number,
	Overall: number,
	Grade: "S+" | "S" | "A" | "B" | "C",
	Critique: string,
	CritiqueRU: string,
	RewardStitch: number,
	RewardXP: number,
	ItemCount: number,
}

local ScoringRules = {}

local function lowU(s: string): string
	local t = {}
	for _, c in utf8.codes(string.lower(s)) do
		if c >= 0x0410 and c <= 0x042F then c += 0x20 elseif c == 0x0401 then c = 0x0451 end
		table.insert(t, utf8.char(c))
	end
	return table.concat(t)
end

local function matchesThemeKeyword(name: string, theme: GameConfig.ShowTheme): boolean
	local low = lowU(name)
	for _, kw in theme.Keywords do
		if string.find(low, lowU(kw), 1, true) then return true end
	end
	return false
end

local function hasTag(tags: { string }, target: string): boolean
	local tgt = lowU(target)
	for _, t in tags do
		if lowU(t) == tgt then return true end
	end
	return false
end

function ScoringRules.ComputeChecklist(theme: GameConfig.ShowTheme, equippedMeta: { EquippedAssetMeta }): { [string]: boolean }
	local checklist: { [string]: boolean } = {}
	local kwHits = 0
	for _, item in equippedMeta do
		if matchesThemeKeyword(item.Name or "", theme) then
			kwHits += 1
		end
	end
	for idx, reqTag in theme.RequiredTags do
		local ok = false
		local reqLow = lowU(reqTag)
		for _, item in equippedMeta do
			if hasTag(item.Tags or {}, reqTag) or string.find(lowU(item.Name or ""), reqLow, 1, true) then
				ok = true
				break
			end
		end
		if not ok and kwHits >= idx then
			ok = true
		end
		checklist[reqTag] = ok
	end
	return checklist
end

-- [SCORING_V2_START]
do
	local EDGE = {"corset","lace","choker","chrome","chain","cyber","goth","vamp","wing","halo","horn","pearl","ribbon","bow","plaid","blazer","punk","pierc","crown","cape","fur","anime","neon","visor","beret","skull","корсет","кружев","чокер","цеп","крыл","нимб","рог","жемчуг","бант","корон"}
	local CLUST = {
		D = {"goth","black","dark","vamp","crimson","skull","corset","lace","emo","vkei","demon","гот","черн","чёрн","вампир"},
		K = {"anime","cute","kawaii","pink","coquette","bow","ribbon","pearl","doll","heart","аниме","мил","кукл","розов","бант"},
		C = {"y2k","cyber","chrome","silver","neon","visor","chain","grunge","street","punk","hoodie","cargo","tokyo","кибер","хром","гранж"},
		R = {"academia","plaid","blazer","beret","tie","frost","ice","snow","white","fur","angel","wing","halo","crown","gown","клетк","пиджак","снег","ангел"},
	}
	local LRU = {
		["S+"]="АБСОЛЮТНЫЙ КУТЮР! ОБЛОЖКА ВЫПУСКА И ОВАЦИИ ПЕРВОГО РЯДА.",
		S="ЧИСТЫЙ EDITORIAL-ШЕДЕВР! СИЛУЭТ, ДЕТАЛИ И ТЕМА В БАЛАНСЕ.",
		A="СИЛЬНЫЙ ПОДИУМНЫЙ ОБРАЗ! ЕЩЁ ОДИН ШТРИХ — И ЭТО S+.",
		B="ХОРОШАЯ БАЗА — ДОБАВЬ АКЦЕНТ ИЛИ БОЛЬШЕ ПОПАДАНИЙ В ТЕМУ.",
		C="ОБРАЗ НЕ ЗАВЕРШЁН ИЛИ ВНЕ ТЕМЫ — СМОТРИ ПОДСКАЗКУ СВЕРХУ.",
	}
	local LEN = {
		["S+"]="ABSOLUTE HAUTE COUTURE! COVER ISSUE & STANDING OVATION.",
		S="PURE EDITORIAL PERFECTION. SILHOUETTE, DETAILS & THEME IN SYNC.",
		A="SHARP RUNWAY PRESENCE! ONE MORE STATEMENT DETAIL FOR S+.",
		B="SOLID FOUNDATION — ADD AN ACCENT OR TIGHTER THEME SYNERGY.",
		C="INCOMPLETE OR OFF-THEME — CHECK THE THEME BRIEF AT THE TOP.",
	}
	local SB, XB = {["S+"]=85,S=55,A=30,B=10,C=0}, {["S+"]=50,S=32,A=16,B=6,C=0}
	local sf, cl, fl = string.find, math.clamp, math.floor

	ScoringRules.Evaluate = function(theme: any, equippedMeta: any, opts: any)
		local th, meta, opt = theme or {}, if type(equippedMeta)=="table" then equippedMeta else {}, if type(opts)=="table" then opts else {}
		local kws: {string} = {}
		for _, k in (th.Keywords or {}) do if type(k)=="string" and #k>0 then table.insert(kws, lowU(k)) end end
		for _, k in (th.Tags or th.RequiredTags or {}) do if type(k)=="string" and #k>0 then table.insert(kws, lowU(k)) end end

		local flat: {{s: string, v: any}} = {}
		for sk, v in pairs(meta) do
			if (type(sk)=="string" and string.sub(sk,1,1)=="_") or type(v)~="table" then continue end
			if type(v[1])=="table" then for _, sub in v do table.insert(flat, {s=tostring(sk), v=sub}) end
			else table.insert(flat, {s=tostring(sk), v=v}) end
		end

		local nI, nA, tH, eH, cH = 0, 0, 0, 0, {D=0, K=0, C=0, R=0}
		local hH, hT, hB, hD, hF, hHd = false, false, false, false, false, false
		for _, e in flat do
			local v = e.v
			local aid, nm = tonumber(v.AssetId or v.Id) or 0, tostring(v.Name or v.Title or "")
			if aid==0 and #nm==0 then continue end
			nI += 1
			local cat = lowU(tostring(v.Category or v.Slot or e.s or ""))
			if sf(cat,"hair",1,true) then hH=true
			elseif sf(cat,"dress",1,true) or sf(cat,"gown",1,true) then hD=true
			elseif sf(cat,"top",1,true) or sf(cat,"shirt",1,true) then hT=true
			elseif sf(cat,"bottom",1,true) or sf(cat,"pant",1,true) or sf(cat,"skirt",1,true) then hB=true
			elseif cat=="face" or cat=="makeup" then hF=true
			elseif sf(cat,"acc",1,true) or sf(cat,"head",1,true) or sf(cat,"neck",1,true) or sf(cat,"extra",1,true) or sf(cat,"back",1,true) or sf(cat,"waist",1,true) then
				nA+=1
				if sf(cat,"head",1,true) or sf(cat,"faceacc",1,true) then hHd=true end
			end

			local blob = lowU(nm.." "..cat)
			if type(v.Tags)=="table" then for _, tg in v.Tags do blob ..= " "..lowU(tostring(tg)) end end
			for _, kw in kws do if sf(blob,kw,1,true) then tH+=1; break end end
			for _, ek in EDGE do if sf(blob,ek,1,true) then eH+=1; break end end
			for cn, ws in pairs(CLUST) do for _, cw in ws do if sf(blob,cw,1,true) then cH[cn]+=1; break end end end
		end

		local tM = if nI==0 then 10 elseif tH==0 then cl(28+nI*5,28,56) elseif tH==1 then 70 elseif tH==2 then 84 elseif tH==3 then 93 else cl(95+(tH-3)*2,95,100)
		local cp = (if hH then 22 else 0)+(if hD or (hT and hB) then 34 elseif hT or hB then 18 else 0)+(if hF then 14 else 0)+(if nA>=3 then 30 elseif nA==2 then 24 elseif nA==1 then 16 else 0)
		if cp<20 and nI>0 then cp = math.min(100, nI*16) end
		local comp = cl(cp, 10, 100)
		local edge = cl(22+math.min(nI,7)*7+math.min(nA,3)*8+math.min(eH,4)*6, 15, 100)

		local maxC, actC = 0, 0
		for _, c in pairs(cH) do if c>0 then actC+=1 end; if c>maxC then maxC=c end end
		local harm = cl(42+math.min(maxC,4)*12+(if nI>=3 and nI<=8 then 10 elseif nI>9 and tH==0 then -14 else 0)-(if actC>=3 and tH==0 then 12 else 0)+(if tH>=2 then 8 else 0), 18, 100)
		local twist = GameConfig.GetTwistById(opt.TwistId)
		if twist.Id == "MONOCHROME" then harm = cl(harm + 10, 18, 100) end

		local isOn, cos, cTier = type(opt.OnlineAvgStars)=="number", opt.Cosmetics or meta._Cosmetics, 0
		local stage = if isOn then cl(fl(opt.OnlineAvgStars*20+0.5),15,100) else 0
		if not isOn then
			local sp = 48+fl(comp*0.32)
			if type(cos)=="table" then
				if cos.Poses and cos.Poses~="default_stride" then sp+=7; cTier+=1 end
				if cos.Auras and cos.Auras~="none" then sp+=6; cTier+=1 end
				if cos.Backdrops and cos.Backdrops~="backstage_noir" then sp+=4; cTier+=1 end
				if cos.Filters and cos.Filters~="raw_studio" then sp+=3; cTier+=1 end
				sp += math.min(math.max((tonumber(opt.RankId) or 1)-1,0)*2, 8)
			else
				if tH>=2 then sp+=10 end; if nA>=2 then sp+=8 end; if eH>=2 then sp+=4 end
			end
			stage = cl(sp, 25, 100)
		end

		local reqT = tostring(th.ReqType or "")
		local reqMet = if reqT == "ACCS_2" then nA >= 2
			elseif reqT == "HEAD_ACC" then hHd
			elseif reqT == "DRESS" then hD
			elseif reqT == "HAIR_AND_FACE" then (hH and hF)
			elseif reqT == "FULL_LAYERS" then nI >= 5
			else false
		local ov = cl(fl((if isOn then tM*0.2+comp*0.14+edge*0.12+harm*0.12+stage*0.42 else tM*0.3+comp*0.22+edge*0.18+harm*0.16+stage*0.14)+0.5) + (if reqMet then 6 else 0), 5, 100)
		local gr = if ov>=95 then "S+" elseif ov>=88 then "S" elseif ov>=78 then "A" elseif ov>=64 then "B" else "C"
		local j1, j2, j3 = cl(fl((tM*0.55+stage*0.45)/10+0.5),4,10), cl(fl((harm*0.5+comp*0.5)/10+0.35),4,10), cl(fl((edge*0.55+tM*0.45)/10+0.5),4,10)
		if gr=="S+" then j1,j2,j3 = 10,10,10 end

		local tags: {string}, seen: {[string]: boolean} = {}, {}
		local function addT(t: string)
			if #tags>=4 then return end
			local u = "#"..string.upper(string.gsub(t,"%s+",""))
			if not seen[u] then seen[u]=true; table.insert(tags, u) end
		end
		if tH>=1 and th.Id then addT(tostring(th.Id)) end
		if tH>=1 and th.Tags and th.Tags[1] then addT(tostring(th.Tags[1])) end
		if comp>=80 then addT("SILHOUETTE") end; if edge>=80 then addT("AVANTGARDE") end; if harm>=80 then addT("COHESION") end
		if isOn then addT("AUDIENCE") elseif stage>=84 then addT("SPOTLIGHT") end
		if reqMet then addT("BRIEF_MET") end
		if twist.Id ~= "NONE" then addT(twist.Id) end
		if #tags==0 then addT("BACKSTAGE") end

		local hypeOn = (tonumber(workspace:GetAttribute("RunwayHypeUntil")) or 0) > os.time()
		local hypeM, vB = if hypeOn then 1.25 else 1.0, tonumber(opt.VoterBonus) or 0
		local twSM, twXM = tonumber(twist.StitchMult) or 1.0, tonumber(twist.XpMult) or 1.0
		local rSt, rXP = fl((55+ov*1.45+(SB[gr] or 0))*hypeM*twSM+0.5)+vB, fl((35+ov*0.95+(XB[gr] or 0))*twXM+0.5)
		local cRU, cEN = LRU[gr] or LRU.B, LEN[gr] or LEN.B
		if (gr=="B" or gr=="C") and tM<60 then cRU, cEN = "ДОБАВЬ 1–2 ВЕЩИ ПО ТЕМЕ ДЛЯ A/S.", "ADD 1–2 THEME ITEMS FOR A/S GRADE."
		elseif (gr=="B" or gr=="C") and comp<65 then cRU, cEN = "ДОРАБОТАЙ СИЛУЭТ: ПРИЧЁСКА, ОБРАЗ, АКСЕССУАРЫ.", "COMPLETE SILHOUETTE: HAIR, OUTFIT & ACCS." end

		return {
			ThemeMatch=tM, Completeness=comp, StyleEdge=edge, Harmony=harm, StagePresence=stage, Overall=ov, Grade=gr,
			RewardStitch=rSt, StitchReward=rSt, RewardXP=rXP, XPReward=rXP, CritiqueRU=cRU, CritiqueEN=cEN, CuratorLineRU=cRU, CuratorLine=cEN,
			MatchedTags=tags, JudgeScores={j1,j2,j3}, IsOnline=isOn, OnlineAvgStars=opt.OnlineAvgStars, OnlineVoteCount=opt.OnlineVoteCount, OnlinePlace=opt.OnlinePlace, OnlineTotal=opt.OnlineTotal,
			TwistId=twist.Id, ReqMet=reqMet,
			BonusBreakdown={HypeMult=hypeM, TwistMult=twSM, HypeHost=if hypeOn then tostring(workspace:GetAttribute("RunwayHypeHost") or "") else nil, VoterBonus=vB, CosmeticTier=cTier, RankMult=tonumber(opt.RankMult) or 1, VIP=opt.IsVIP==true},
		}
	end
end
-- [SCORING_V2_END]

return ScoringRules

