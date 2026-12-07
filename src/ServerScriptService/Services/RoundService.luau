--!nonstrict
-- The round loop and everything a student can do in it: seating, the test, the phone, peeking, paper
-- balls, suspicion and grading. The server owns all of it; clients only ask.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local QuestionBank = require(ServerStorage.Modules.QuestionBank)
local Remotes = require(script.Parent.Remotes)
local DataService = require(script.Parent.DataService)
local TeacherService = require(script.Parent.TeacherService)
local PassService = require(script.Parent.PassService)

local RoundService = {}

local rng = Random.new()
local N = Constants.QUESTIONS_PER_TEST
local PAGES = math.ceil(N / Constants.QUESTIONS_PER_PAGE)
-- players fill a pod at a time (middle pods first) so friends end up at the same table
local SEAT_ORDER = { 5, 7, 6, 8, 17, 19, 18, 20, 1, 3, 2, 4, 9, 11, 10, 12, 13, 15, 14, 16, 21, 23, 22, 24 }
local POSES = { Idle = true, Write = true, PhoneAim = true, PhoneLap = true, LeanSide = true, LeanAcross = true }

local function now(): number
	return workspace:GetServerTimeNow()
end

-- Studio-only test switch: workspace attribute DgccNoCatch stops suspicion from rising
local IS_STUDIO = game:GetService("RunService"):IsStudio()
local function NO_CATCH(): boolean
	return IS_STUDIO and workspace:GetAttribute("DgccNoCatch") == true
end

-- ---------------------------------------------------------------- state
local desks: { any } = {}         -- [index] = { model, origin, beside, across, player, npc }
local pdata: { [Player]: any } = {}
local phase = Constants.Phase.Intermission
local phaseEnds = 0
local roundNo = 0
local subject = "Random"
local teacher = Constants.Teachers[1]
local keyA: { number } = {}       -- correct choice per question, form A order
local questionsA: { any } = {}
local lastResults: any = nil

local function formIndex(form: string, i: number): number
	-- form B is the same test with the two halves swapped
	if form == "A" then return i end
	return ((i - 1 + N // 2) % N) + 1
end

local function keyFor(form: string, i: number): number
	return keyA[formIndex(form, i)]
end

local function deskHead(d): Vector3
	return (d.origin * CFrame.new(Constants.HEAD_OFFSET)).Position
end

-- ---------------------------------------------------------------- NPC classmates
local SKINS = { "F0C39A", "E9B48A", "C68E63", "8D5B3F", "F6D3B3", "A9714B" }
local SHIRTS = { "3F7FD9", "D9483F", "3FA66B", "F2C230", "8A63D2", "2FB3A6", "F08A3C", "F28FB0", "F4F2EC", "55585F" }
local PANTS = { "39414A", "2B3A67", "6B5A45", "1E1F24", "4B5159" }
local HAIRS = { "Hair_Short", "Hair_Spiky", "Hair_Bob", "Hair_Pony", "Hair_Curly", "Hair_Short", "Hair_Bob" }
local HAIR_COLORS = { "5A3A22", "2A2118", "8A3B1E", "E0B040", "1E1F24", "6B4A2B" }
-- archetypes: how good they are, and how fast they work. Aces wear glasses: a tell worth learning.
local ARCHETYPES = {
	{ id = "Ace", accuracy = 0.9, pace = 0.55, weight = 2 },
	{ id = "Solid", accuracy = 0.6, pace = 0.75, weight = 6 },
	{ id = "Guesser", accuracy = 0.3, pace = 0.9, weight = 6 },
	{ id = "Sleeper", accuracy = 0.25, pace = 1.3, weight = 2 },
}

local NAMES = {
	"Olivia", "Noah", "Mia", "Leo", "Ava", "Ethan", "Zoe", "Lucas", "Ruby", "Mason", "Ivy", "Felix", "Nora", "Oscar", "Luna", "Hugo",
	"Maya", "Theo", "Elsie", "Jasper", "Priya", "Kenji", "Amara", "Diego", "Freya", "Omar", "Sofia", "Malik", "Hana", "Arlo", "Tessa", "Jonah",
	"Nina", "Caleb", "Wren", "Idris", "Greta", "Rafael", "Poppy", "Silas",
}
local usedNames: { [string]: boolean } = {}

local function freshName(): string
	for _ = 1, 30 do
		local n = NAMES[rng:NextInteger(1, #NAMES)]
		if not usedNames[n] then
			usedNames[n] = true
			return n
		end
	end
	return NAMES[rng:NextInteger(1, #NAMES)]
end

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

local function makeNpc(d)
	local total = 0
	for _, a in ARCHETYPES do total += a.weight end
	local roll, arch = rng:NextNumber(0, total), ARCHETYPES[1]
	for _, a in ARCHETYPES do
		roll -= a.weight
		if roll <= 0 then arch = a break end
	end
	local look = {
		Skin = pick(SKINS), Shirt = pick(SHIRTS), Pants = pick(PANTS), Shoes = pick({ "F4F2EC", "1E1F24", "D9483F", "3F7FD9" }),
		Hair = pick(HAIRS), HairColor = pick(HAIR_COLORS), Acc = {},
	}
	if arch.id == "Ace" or rng:NextNumber() < 0.08 then
		look.Acc = { "Glasses", "Lenses" }
	end
	if rng:NextNumber() < 0.12 then
		look.Hair = nil; look.Acc = { "Cap" }; look.CapColor = pick(SHIRTS)
	end
	-- the teacher's pet dresses the part: collar and tie
	local snitch = rng:NextNumber() < Constants.SNITCH_CHANCE
	if snitch then
		table.insert(look.Acc, "Collar"); table.insert(look.Acc, "Tie")
		look.Shirt = "F4F2EC"
	end
	d.npc = {
		snitch = snitch,
		name = freshName(), look = look, arch = arch, form = if rng:NextNumber() < 0.5 then "A" else "B",
		answers = table.create(N, 0), filled = 0, nextFill = math.huge, coverUntil = 0, plan = {},
	}
	d.model:SetAttribute("Npc", HttpService:JSONEncode({ look = look, arch = arch.id, name = d.npc.name, snitch = snitch }))
	d.model:SetAttribute("Form", d.npc.form)
	d.model:SetAttribute("Filled", 0)
	d.model:SetAttribute("Cover", false)
end

local function clearNpc(d)
	if d.npc then usedNames[d.npc.name] = nil end
	d.npc = nil
	d.model:SetAttribute("Npc", nil)
	d.model:SetAttribute("Cover", false)
end

local function startNpcTest(d)
	local npc = d.npc
	if not npc then return end
	npc.answers = table.create(N, 0)
	npc.filled = 0
	npc.plan = {}
	for i = 1, N do
		local right = keyFor(npc.form, i)
		local a = right
		if rng:NextNumber() > npc.arch.accuracy then
			repeat a = rng:NextInteger(1, 4) until a ~= right
		end
		npc.plan[i] = a
	end
	local per = Constants.EXAM_TIME * npc.arch.pace / N
	npc.per = per
	npc.nextFill = now() + rng:NextNumber(3, 6 + per)
	d.model:SetAttribute("Filled", 0)
	d.model:SetAttribute("Form", npc.form)
	d.model:SetAttribute("Cover", false)
end

local function npcStep(t: number)
	for _, d in desks do
		local npc = d.npc
		if npc then
			if npc.filled < N and t >= npc.nextFill then
				npc.filled += 1
				npc.answers[npc.filled] = npc.plan[npc.filled]
				npc.nextFill = t + npc.per * rng:NextNumber(0.6, 1.4)
				d.model:SetAttribute("Filled", npc.filled)
			end
			if npc.coverUntil > 0 and t >= npc.coverUntil then
				npc.coverUntil = 0
				d.model:SetAttribute("Cover", false)
			end
		end
	end
end

-- ---------------------------------------------------------------- seating
local function seatCharacter(player: Player)
	local pd = pdata[player]
	local char = player.Character
	if not (pd and pd.desk and char) then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp) then return end
	local seat: Seat = desks[pd.desk].model.Seat
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false
	if seat.Occupant ~= hum then
		char:PivotTo(seat.CFrame * CFrame.new(0, 2.5, 0))
		seat:Sit(hum)
	end
end

local function assignDesk(player: Player)
	local pd = pdata[player]
	if pd.desk then return end
	for _, idx in SEAT_ORDER do
		local d = desks[idx]
		if d and not d.player then
			d.player = player
			pd.desk = idx
			clearNpc(d)
			d.model:SetAttribute("Occupant", player.UserId)
			d.model:SetAttribute("Filled", 0)
			d.model:SetAttribute("Stamp", nil)
			player:SetAttribute("Desk", idx)
			return
		end
	end
end

local function freeDesk(player: Player)
	local pd = pdata[player]
	if pd and pd.desk then
		local d = desks[pd.desk]
		d.player = nil
		d.model:SetAttribute("Occupant", nil)
		d.model:SetAttribute("Stamp", nil)
		d.model:SetAttribute("Filled", 0)
		pd.desk = nil
		makeNpc(d)
		if phase == Constants.Phase.Exam then startNpcTest(d) end
	end
end

-- ---------------------------------------------------------------- per-player state
local function resetForRound(player: Player, active: boolean)
	local pd = pdata[player]
	pd.active = active
	pd.round = roundNo
	pd.form = if rng:NextNumber() < 0.5 then "A" else "B"
	pd.answers = table.create(N, 0)
	pd.pose = "Idle"
	pd.poseSince = now()
	pd.suspicion = 0
	pd.peak = 0
	pd.photos = Constants.PHONE_PHOTOS + (if DataService.hasUpgrade(player, "BigBattery") then 2 else 0)
	pd.balls = Constants.PAPER_BALLS + (if DataService.hasUpgrade(player, "ExtraBall") then 1 else 0)
	pd.pending = nil
	pd.known = {}
	pd.cheated = false
	pd.caught = false
	pd.handedIn = false
	pd.closeCalls = 0
	pd.lastSnap = 0
	pd.lean = nil
	pd.peekSent = nil
	pd.throwUntil = 0
	pd.warned = false
	pd.lastRisk = 0
	player:SetAttribute("Suspicion", 0)
	player:SetAttribute("Watched", false)
	player:SetAttribute("Pose", "Idle")
	player:SetAttribute("Photos", pd.photos)
	player:SetAttribute("Balls", pd.balls)
	player:SetAttribute("PhoneReadyAt", 0)
	player:SetAttribute("Caught", false)
	if pd.desk then
		desks[pd.desk].model:SetAttribute("Filled", 0)
		desks[pd.desk].model:SetAttribute("Stamp", nil)
		desks[pd.desk].model:SetAttribute("Form", pd.form)
	end
end

local function publicQuestions(form: string)
	local out = {}
	for i = 1, N do
		local q = questionsA[formIndex(form, i)]
		out[i] = { text = q.text, choices = q.choices }
	end
	return out
end

local function sendState(player: Player)
	local pd = pdata[player]
	if not pd then return end
	local payload = {
		phase = phase, endsAt = phaseEnds, round = roundNo, subject = subject,
		teacher = { id = teacher.id, name = teacher.name, title = teacher.title },
		desk = pd.desk, active = pd.active, form = pd.form, pages = PAGES,
	}
	if phase == Constants.Phase.Exam and pd.active then
		payload.questions = publicQuestions(pd.form)
		payload.answers = pd.answers
		payload.known = pd.known
	end
	if phase == Constants.Phase.Results then
		payload.results = lastResults
		if pd.myResult then payload.mine = pd.myResult end
	end
	Remotes.fire("RoundState", player, payload)
end

local function sendProfile(player: Player)
	local d = DataService.get(player)
	if d then
		Remotes.fire("Profile", player, { coins = d.coins, upgrades = d.upgrades, stats = d.stats, passes = PassService.list(player) })
		local ls = player:FindFirstChild("leaderstats")
		if ls then
			ls.Coins.Value = d.coins
			ls["A Grades"].Value = d.stats.aGrades
			ls.Streak.Value = d.stats.streak
		end
	end
end

-- ---------------------------------------------------------------- getting caught
local function catch(player: Player)
	local pd = pdata[player]
	if not pd or pd.caught or not pd.active then return end
	pd.caught = true
	pd.active = false
	pd.pose = "Out"
	pd.pending = nil
	player:SetAttribute("Caught", true)
	player:SetAttribute("Pose", "Out")
	player:SetAttribute("Suspicion", 100)
	local d = desks[pd.desk]
	d.model:SetAttribute("Stamp", "F")
	TeacherService.bust((d.origin * CFrame.new(0, 0, 2.4)).Position)
	Remotes.fireAll("GameEvent", "Caught", { userId = player.UserId, name = player.DisplayName, desk = pd.desk, teacher = teacher.name })
end

-- ---------------------------------------------------------------- client requests
local function onPose(player: Player, pose: any)
	local pd = pdata[player]
	if not pd or type(pose) ~= "string" or not POSES[pose] then return end
	if phase ~= Constants.Phase.Exam or not pd.active then
		pose = "Idle"
	end
	if pose == "LeanSide" or pose == "LeanAcross" then
		local d = desks[pd.desk]
		local target = if pose == "LeanSide" then d.beside else d.across
		if not target or not desks[target] then return end
		if pd.pose ~= pose then
			pd.lean = { target = target, since = now(), limit = rng:NextNumber(Constants.NEIGHBOR_NOTICE_MIN, Constants.NEIGHBOR_NOTICE_MAX) }
			pd.peekSent = nil
		end
		pd.cheated = true
	else
		pd.lean = nil
	end
	if pd.pose ~= pose then
		pd.pose = pose
		pd.poseSince = now()
		player:SetAttribute("Pose", pose)
	end
end

local function onAnswer(player: Player, q: any, choice: any)
	local pd = pdata[player]
	if not pd or not pd.active or phase ~= Constants.Phase.Exam or pd.handedIn then return end
	if type(q) ~= "number" or type(choice) ~= "number" then return end
	if q ~= math.floor(q) or choice ~= math.floor(choice) then return end
	if q < 1 or q > N or choice < 0 or choice > 4 then return end
	pd.answers[q] = choice
	local filled = 0
	for i = 1, N do
		if pd.answers[i] ~= 0 then filled += 1 end
	end
	desks[pd.desk].model:SetAttribute("Filled", filled)
end

local function onSnap(player: Player, page: any)
	local pd = pdata[player]
	if not pd or not pd.active or phase ~= Constants.Phase.Exam then return end
	if type(page) ~= "number" or page ~= math.floor(page) or page < 1 or page > PAGES then return end
	local t = now()
	if pd.pose ~= "PhoneAim" or t - pd.poseSince < 0.2 then return end
	if pd.photos <= 0 or pd.pending or t - pd.lastSnap < Constants.PHONE_SNAP_COOLDOWN then return end
	pd.photos -= 1
	pd.lastSnap = t
	pd.cheated = true
	local process = Constants.PHONE_PROCESS_TIME
	if DataService.hasUpgrade(player, "FastData") then process *= Constants.PHONE_FASTDATA_MUL end
	if PassService.owns(player, "FastPhone") then process *= Constants.PHONE_PASS_MUL end
	pd.pending = { page = page, readyAt = t + process }
	player:SetAttribute("PhoneTotal", process)
	player:SetAttribute("Photos", pd.photos)
	player:SetAttribute("PhoneReadyAt", pd.pending.readyAt)
	local d = desks[pd.desk]
	local quiet = DataService.hasUpgrade(player, "QuietCam")
	Remotes.fireAll("GameEvent", "Shutter", { desk = pd.desk, quiet = quiet })
	if not quiet then
		TeacherService.noise(deskHead(d), Constants.SHUTTER_HEARING)
	end
end

local function onThrow(player: Player, target: any)
	local pd = pdata[player]
	if not pd or not pd.active or phase ~= Constants.Phase.Exam then return end
	if typeof(target) ~= "Vector3" or target ~= target then return end
	if pd.balls <= 0 or now() < pd.throwUntil then return end
	local d = desks[pd.desk]
	local from = deskHead(d)
	local flat = Vector3.new(math.clamp(target.X, -29, 29), 0.3, math.clamp(target.Z, -29, 29))
	if (flat - Vector3.new(from.X, 0.3, from.Z)).Magnitude < 8 then return end   -- must land away from yourself
	pd.balls -= 1
	pd.cheated = true
	pd.throwUntil = now() + 0.7
	player:SetAttribute("Balls", pd.balls)
	Remotes.fireAll("GameEvent", "Ball", { from = from, to = flat, t0 = now(), dur = Constants.BALL_FLIGHT_TIME, desk = pd.desk })
	task.delay(Constants.BALL_FLIGHT_TIME, function()
		if phase == Constants.Phase.Exam then
			TeacherService.distract(flat)
		end
	end)
end

local function onHandIn(player: Player)
	local pd = pdata[player]
	if not pd or not pd.active or phase ~= Constants.Phase.Exam or pd.handedIn then return end
	pd.handedIn = true
	pd.pose = "Idle"
	pd.lean = nil
	player:SetAttribute("Pose", "Idle")
	player:SetAttribute("HandedIn", true)
end

local function onBuy(player: Player, id: any)
	if type(id) ~= "string" or #id > 32 then return end
	local ok, reason = DataService.buyUpgrade(player, id)
	Remotes.fire("GameEvent", player, "Purchase", { id = id, ok = ok, reason = reason })
	sendProfile(player)
end

-- ---------------------------------------------------------------- the watch loop (10 Hz)
local function neighbourSheet(pd)
	local lean = pd.lean
	local d = desks[lean.target]
	if not d then return nil end
	local form, answers, covered, name = "A", nil, false, "?"
	if d.player and pdata[d.player] then
		local other = pdata[d.player]
		form, answers, name = other.form, other.answers, d.player.DisplayName
	elseif d.npc then
		form, answers, name = d.npc.form, d.npc.answers, d.npc.name
		covered = d.npc.coverUntil > 0
	else
		return nil
	end
	local s = table.create(N)
	for i = 1, N do
		local a = answers[i] or 0
		s[i] = if covered or a == 0 then "." else Constants.CHOICES[a]
	end
	return { desk = lean.target, form = form, answers = table.concat(s), covered = covered, name = name }
end

local function watch(dt: number)
	local t = now()
	local range = TeacherService.range()
	for player, pd in pdata do
		if not (pd.active and pd.desk) then continue end
		local d = desks[pd.desk]
		local head = deskHead(d)
		local pose = pd.pose
		if t < pd.throwUntil then pose = "Throw" end
		if pd.handedIn then pose = "Idle" end
		local def = Constants.Pose[pose]
		local watched = TeacherService.sees(head, 1)
		local seen, dist = false, 0
		if def.exposure > 0 then
			seen, dist = TeacherService.sees(head, def.range)
		end
		local s = pd.suspicion
		if seen and NO_CATCH() then
			seen = false
		end
		if seen then
			local falloff = 1 - 0.55 * math.clamp(dist / math.max(1, range * def.range), 0, 1)
			s += def.exposure * falloff * dt
			pd.lastRisk = t
		elseif def.exposure > 0 then
			s -= Constants.SUSPICION_DECAY_RISKY * dt
			pd.lastRisk = t
		elseif t - pd.lastRisk > 1 then
			s -= Constants.SUSPICION_DECAY_SAFE * (if DataService.hasUpgrade(player, "PokerFace") then 2 else 1) * dt
		end
		s = math.clamp(s, 0, Constants.SUSPICION_MAX)
		pd.suspicion = s
		pd.peak = math.max(pd.peak, s)
		if s >= Constants.SUSPICION_WARN and not pd.warned then
			pd.warned = true
			Remotes.fireAll("GameEvent", "Bark", { line = "EyesOnPaper", desk = pd.desk })
		end
		if pd.peak >= 70 and s < 15 then
			pd.peak = 0
			pd.warned = false
			pd.closeCalls += 1
			Remotes.fire("GameEvent", player, "CloseCall", { bonus = Constants.CLOSE_CALL_BONUS })
		end
		local si = math.floor(s + 0.5)
		if player:GetAttribute("Suspicion") ~= si then player:SetAttribute("Suspicion", si) end
		if player:GetAttribute("Watched") ~= watched then player:SetAttribute("Watched", watched) end
		if s >= Constants.SUSPICION_MAX then
			catch(player)
			continue
		end

		-- phone result is only delivered while you are actually looking at the phone
		if pd.pending and t >= pd.pending.readyAt and pd.pose == "PhoneLap" then
			local page = pd.pending.page
			pd.pending = nil
			local answers = {}
			for i = (page - 1) * Constants.QUESTIONS_PER_PAGE + 1, math.min(N, page * Constants.QUESTIONS_PER_PAGE) do
				local a = keyFor(pd.form, i)
				answers[tostring(i)] = a
				pd.known[tostring(i)] = a
			end
			player:SetAttribute("PhoneReadyAt", 0)
			Remotes.fire("PhoneResult", player, { page = page, answers = answers })
		end

		-- peeking: stream the neighbour's sheet while leaning, and let NPC neighbours notice
		local lean = pd.lean
		if lean and (pd.pose == "LeanSide" or pd.pose == "LeanAcross") then
			local sheet = neighbourSheet(pd)
			if sheet then
				local sig = sheet.form .. sheet.answers .. tostring(sheet.covered)
				if pd.peekSent ~= sig then
					pd.peekSent = sig
					Remotes.fire("PeekData", player, sheet)
				end
			end
			local nd = desks[lean.target]
			local snitch = nd and nd.npc and nd.npc.snitch
			local limit = lean.limit * (if snitch then Constants.SNITCH_NOTICE_MUL else 1)
			if nd and nd.npc and nd.npc.coverUntil == 0 and t - lean.since > limit then
				nd.npc.coverUntil = t + Constants.NEIGHBOR_COVER_TIME
				nd.model:SetAttribute("Cover", true)
				if snitch then
					-- the teacher's pet puts a hand up: she comes over and watches your table
					pd.suspicion = math.min(Constants.SUSPICION_MAX - 1, pd.suspicion + Constants.SNITCH_SUSPICION)
					Remotes.fireAll("GameEvent", "Snitch", { desk = lean.target, by = player.UserId, name = nd.npc.name })
					TeacherService.investigate(deskHead(d), Constants.SNITCH_STARE)
				else
					pd.suspicion = math.min(Constants.SUSPICION_MAX - 1, pd.suspicion + 12)
					Remotes.fireAll("GameEvent", "NeighbourNoticed", { desk = lean.target, by = player.UserId })
					TeacherService.noise(deskHead(nd), 1.2)
				end
			end
		end
	end
end

-- ---------------------------------------------------------------- phases
local function broadcast()
	for player in pdata do
		sendState(player)
	end
end

local function hotspot(): Vector3?
	local best, bs = nil, 18
	for _, pd in pdata do
		if pd.active and pd.desk and pd.suspicion > bs then
			best, bs = desks[pd.desk].origin.Position, pd.suspicion
		end
	end
	return best
end

local function startExam()
	roundNo += 1
	local cycle = (roundNo - 1) // #Constants.Teachers
	teacher = Constants.Teachers[((roundNo - 1) % #Constants.Teachers) + 1]
	local difficulty = 1 + math.min(cycle, 4) * 0.12
	subject = Constants.Subjects[rng:NextInteger(1, #Constants.Subjects)]
	questionsA = QuestionBank.draw(subject, N, rng)
	keyA = {}
	for i, q in questionsA do keyA[i] = q.answer end

	for _, d in desks do
		if not d.player then
			-- classmates stay the same people all session (so you can learn who is worth copying),
			-- but everybody gets a fresh form each test
			if not d.npc then makeNpc(d) end
			d.npc.form = if rng:NextNumber() < 0.5 then "A" else "B"
			startNpcTest(d)
		end
	end
	for player, pd in pdata do
		resetForRound(player, pd.desk ~= nil and player.Character ~= nil)
		player:SetAttribute("HandedIn", false)
	end
	phase = Constants.Phase.Exam
	phaseEnds = now() + Constants.EXAM_TIME
	TeacherService.setTeacher(teacher, difficulty)
	TeacherService.startPatrol()
	broadcast()
	Remotes.fireAll("GameEvent", "Bark", { line = "Begin" })
end

local function endExam()
	phase = Constants.Phase.Results
	phaseEnds = now() + Constants.RESULTS_TIME
	TeacherService.stopPatrol()
	local rows = {}
	local sumPct, count = 0, 0
	for _, d in desks do
		if d.npc then
			local c = 0
			for i = 1, N do
				if d.npc.plan[i] == keyFor(d.npc.form, i) then c += 1 end
			end
			sumPct += c / N; count += 1
			d.model:SetAttribute("Cover", false)
			table.insert(rows, { name = d.npc.name, npc = true, correct = c, total = N, grade = Constants.grade(c, N), caught = false, honest = false })
		end
	end
	for player, pd in pdata do
		if pd.desk and (pd.active or pd.caught) then
			local correct = 0
			local marks = {}
			for i = 1, N do
				local k = keyFor(pd.form, i)
				marks[i] = k
				if not pd.caught and pd.answers[i] == k then correct += 1 end
			end
			local grade = if pd.caught then "F" else Constants.grade(correct, N)
			local coins = 0
			local honest = not pd.cheated and not pd.caught
			if not pd.caught then
				coins = correct * Constants.COINS_PER_CORRECT + Constants.GRADE_BONUS[grade] + pd.closeCalls * Constants.CLOSE_CALL_BONUS
				if honest and correct / N >= 0.55 then coins *= Constants.HONEST_MULTIPLIER end
			end
			local data = DataService.get(player)
			if data then
				local st = data.stats
				st.tests += 1
				if pd.caught then
					st.caught += 1; st.streak = 0
				elseif grade == "F" then
					st.streak = 0
				else
					st.streak += 1
					st.bestStreak = math.max(st.bestStreak, st.streak)
				end
				if grade == "A" or grade == "A+" then st.aGrades += 1 end
				if honest then st.honest += 1 end
				st.bestScore = math.max(st.bestScore, correct)
				DataService.addCoins(player, coins)
			end
			pd.myResult = { correct = correct, total = N, grade = grade, coins = coins, caught = pd.caught, honest = honest, key = marks, answers = pd.answers, closeCalls = pd.closeCalls }
			table.insert(rows, { name = player.DisplayName, userId = player.UserId, correct = correct, total = N, grade = grade, caught = pd.caught, honest = honest })
			sumPct += correct / N; count += 1
			desks[pd.desk].model:SetAttribute("Stamp", grade)
		else
			pd.myResult = nil
		end
		pd.active = false
		pd.pose = "Idle"
		pd.lean = nil
		player:SetAttribute("Pose", "Idle")
		player:SetAttribute("Watched", false)
	end
	table.sort(rows, function(a, b)
		if a.correct ~= b.correct then return a.correct > b.correct end
		return a.name < b.name
	end)
	lastResults = { rows = rows, classAverage = if count > 0 then math.floor(sumPct / count * 100 + 0.5) else 0, teacher = teacher.name, subject = subject }
	broadcast()
	for player in pdata do sendProfile(player) end
	Remotes.fireAll("GameEvent", "Bark", { line = "PencilsDown" })
end

local function startIntermission()
	phase = Constants.Phase.Intermission
	phaseEnds = now() + Constants.INTERMISSION_TIME
	for _, d in desks do
		d.model:SetAttribute("Stamp", nil)
		d.model:SetAttribute("Cover", false)
	end
	for player in pdata do
		player:SetAttribute("Caught", false)
		player:SetAttribute("Suspicion", 0)
	end
	-- preview who is coming next
	local nextTeacher = Constants.Teachers[(roundNo % #Constants.Teachers) + 1]
	teacher = nextTeacher
	TeacherService.setTeacher(nextTeacher, 1)
	broadcast()
end

local function everyoneDone(): boolean
	local any = false
	for _, pd in pdata do
		if pd.desk then
			any = true
			if pd.active and not pd.handedIn then return false end
		end
	end
	return any
end

local function loop()
	while true do
		startIntermission()
		while now() < phaseEnds or next(pdata) == nil do
			task.wait(0.25)
		end
		startExam()
		local doneAt = nil
		local last = os.clock()
		while now() < phaseEnds do
			task.wait(0.1)
			local c = os.clock()
			local dt = math.min(0.3, c - last)
			last = c
			npcStep(now())
			watch(dt)
			if everyoneDone() then
				doneAt = doneAt or (now() + 5.5)
				if now() >= doneAt then break end
			else
				doneAt = nil
			end
		end
		endExam()
		while now() < phaseEnds do
			task.wait(0.25)
		end
	end
end

-- ---------------------------------------------------------------- players
local function onPlayerAdded(player: Player)
	pdata[player] = { active = false, answers = {}, known = {}, pose = "Idle", suspicion = 0 }
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in { "Coins", "A Grades", "Streak" } do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	task.spawn(function()
		DataService.load(player)
		sendProfile(player)
	end)
	assignDesk(player)
	local function onChar(char: Model)
		local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
		char:WaitForChild("HumanoidRootPart", 10)
		if not hum then return end
		task.wait(0.2)
		seatCharacter(player)
		hum.Seated:Connect(function(active)
			if not active then
				task.wait(0.15)
				if hum.Parent and hum.Health > 0 then seatCharacter(player) end
			end
		end)
	end
	player.CharacterAdded:Connect(onChar)
	if player.Character then task.spawn(onChar, player.Character) end
end

function RoundService.init()
	local deskFolder = workspace:WaitForChild("Classroom"):WaitForChild("Desks")
	for _, m in deskFolder:GetChildren() do
		local idx = m:GetAttribute("Index")
		desks[idx] = { model = m, origin = m:GetPivot(), beside = m:GetAttribute("Beside"), across = m:GetAttribute("Across"), player = nil, npc = nil }
	end
	for _, d in desks do makeNpc(d) end

	Remotes.on("Ready", 2, function(player)
		local pd = pdata[player]
		-- joined while a test is running: sit it straight away if there is enough of it left
		if pd and pd.desk and phase == Constants.Phase.Exam and pd.round ~= roundNo
			and phaseEnds - now() >= Constants.LATE_JOIN_MIN_TIME then
			resetForRound(player, true)
			player:SetAttribute("HandedIn", false)
		end
		sendState(player)
		sendProfile(player)
	end)
	Remotes.on("SetPose", 12, onPose)
	Remotes.on("SetAnswer", 12, onAnswer)
	Remotes.on("SnapPhoto", 2, onSnap)
	Remotes.on("ThrowBall", 2, onThrow)
	Remotes.on("HandIn", 1, onHandIn)
	Remotes.on("BuyUpgrade", 2, onBuy)
	PassService.init(sendProfile)
	TeacherService.onBark = function(line: string)
		Remotes.fireAll("GameEvent", "Bark", { line = line })
	end
	if IS_STUDIO then
		-- Studio only: lets a test script act as any player (used by the multiplayer tests in tools/)
		local hook = Instance.new("BindableEvent")
		hook.Name = "DgccServerDebug"
		local acts = { Pose = onPose, Answer = onAnswer, Snap = onSnap, Throw = onThrow, HandIn = onHandIn }
		acts.StepOut = function() TeacherService.stepOutNow() end
		acts.Snitch = function(player)   -- turn the classmate beside this player into a teacher's pet
			local nd = desks[desks[pdata[player].desk].beside]
			if nd and nd.npc then nd.npc.snitch = true end
		end
		hook.Event:Connect(function(name, player, ...)
			if acts[name] and pdata[player] then acts[name](player, ...) end
		end)
		hook.Parent = ServerStorage
	end
	DataService.Changed:Connect(function(player)
		sendProfile(player)
	end)
	TeacherService.setHotspot(hotspot)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, p in Players:GetPlayers() do task.spawn(onPlayerAdded, p) end
	Players.PlayerRemoving:Connect(function(player)
		freeDesk(player)
		pdata[player] = nil
	end)
	task.spawn(loop)
end

return RoundService
