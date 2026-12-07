--!nonstrict
-- The paper on the desks: your question booklet and answer sheet (clickable), the neighbour's sheet while
-- you peek at it, and the grade stamped on every desk at the end.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local State = require(script.Parent.ClientState)
local Actions = require(script.Parent.Actions)
local Audio = require(script.Parent.Audio)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local DeskView = {}

local PPS = 300
local N = Constants.QUESTIONS_PER_TEST
local PER_PAGE = Constants.QUESTIONS_PER_PAGE
local LETTERS = Constants.CHOICES

local holder: Folder
local booklet: any = nil      -- { gui, blocks, pageLabel, prev, next, cover }
local sheet: any = nil        -- { gui, rows, hand, form }
local peekGui: SurfaceGui? = nil
local stamps: { [Instance]: SurfaceGui } = {}
local builtFor: Instance? = nil
local handArmed = 0

local function bubble(parent, size: number, letter: string)
	local b = Ui.button({
		Size = UDim2.fromOffset(size, size), BackgroundColor3 = Ui.Paper, Text = letter, Font = Ui.Bold,
		TextSize = math.floor(size * 0.5), TextColor3 = Ui.Grey, AutoButtonColor = false, Parent = parent,
	}, { Ui.corner(0.5, true), Ui.stroke(2.5, Ui.Grey) })
	return b
end

local function paintBubble(b, filled: boolean, mark: string?)
	local stroke = b:FindFirstChildOfClass("UIStroke")
	if mark == "right" then
		b.BackgroundColor3 = if filled then Ui.Green else Ui.Paper
		b.TextColor3 = if filled then Ui.Paper else Ui.Green
		stroke.Color = Ui.Green
		stroke.Thickness = 4
	elseif mark == "wrong" then
		b.BackgroundColor3 = Ui.Red
		b.TextColor3 = Ui.Paper
		stroke.Color = Ui.Red
		stroke.Thickness = 2.5
	else
		b.BackgroundColor3 = if filled then Ui.Graphite else Ui.Paper
		b.TextColor3 = if filled then Ui.Paper else Ui.Grey
		stroke.Color = if filled then Ui.Graphite else Ui.Grey
		stroke.Thickness = 2.5
	end
end

-- ---------------------------------------------------------------- booklet
local function buildBooklet(part: BasePart)
	local gui = Ui.surface(part, "Booklet", PPS, holder)
	part.CanQuery = true     -- taps and clicks reach a SurfaceGui only through a part that ray casts can hit
	local h = part.Size.X * PPS     -- the paper parts are turned a quarter: X runs down the page
	local root = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.Paper, Parent = gui })
	Ui.frame({ Size = UDim2.new(1, -40, 0, 3), Position = UDim2.fromOffset(20, 58), BackgroundColor3 = Ui.Ink, Parent = root })
	local title = Ui.label({ Size = UDim2.new(1, -150, 0, 46), Position = UDim2.fromOffset(20, 10), Font = Ui.Title, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	local pageLabel = Ui.label({ Size = UDim2.fromOffset(130, 46), Position = UDim2.new(1, -150, 0, 10), Font = Ui.Bold, TextSize = 20, TextColor3 = Ui.Grey, TextXAlignment = Enum.TextXAlignment.Right, Parent = root })

	local blocks = {}
	local blockH = (h - 70 - 64) / PER_PAGE
	for slot = 1, PER_PAGE do
		local f = Ui.frame({ Size = UDim2.new(1, -40, 0, blockH - 8), Position = UDim2.fromOffset(20, 70 + (slot - 1) * blockH), BackgroundTransparency = 1, Parent = root })
		local text = Ui.label({ Size = UDim2.new(1, 0, 0, 84), Font = Ui.Bold, TextSize = 23, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = f })
		local rows = {}
		for c = 1, 4 do
			local row = Ui.button({
				Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 88 + (c - 1) * 39), BackgroundColor3 = Ui.Paper,
				Text = "", AutoButtonColor = false, Parent = f,
			}, { Ui.corner(8) })
			local badge = Ui.label({ Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(4, 3), Text = LETTERS[c], TextSize = 18, BackgroundTransparency = 0, BackgroundColor3 = Ui.Paper, Parent = row }, { Ui.corner(0.5, true), Ui.stroke(2.5, Ui.Grey) })
			local label = Ui.label({ Size = UDim2.new(1, -48, 1, 0), Position = UDim2.fromOffset(44, 0), Font = Ui.Body, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			rows[c] = { row = row, badge = badge, label = label }
			row.Activated:Connect(function()
				local qi = (State.page - 1) * PER_PAGE + slot
				if State.questions and State.questions[qi] then
					Actions.answer(qi, c)
					Audio.play("Pencil")
				end
			end)
		end
		blocks[slot] = { frame = f, text = text, rows = rows }
	end

	local prev = Ui.button({ Size = UDim2.fromOffset(130, 44), Position = UDim2.new(0, 20, 1, -54), Text = "< Back", BackgroundColor3 = Ui.PaperDark, Parent = root }, { Ui.corner(10) })
	local nextB = Ui.button({ Size = UDim2.fromOffset(130, 44), Position = UDim2.new(1, -150, 1, -54), Text = "Next >", BackgroundColor3 = Ui.PaperDark, Parent = root }, { Ui.corner(10) })
	prev.Activated:Connect(function() Actions.turnPage(-1) end)
	nextB.Activated:Connect(function() Actions.turnPage(1) end)

	-- cover page shown whenever there is no test running
	local cover = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("CFE3F7"), ZIndex = 5, Parent = root })
	Ui.label({ Size = UDim2.new(1, -40, 0, 120), Position = UDim2.fromOffset(20, 110), Text = "TEST\nBOOKLET", Font = Ui.Title, TextSize = 58, ZIndex = 6, Parent = cover })
	Ui.label({ Size = UDim2.new(1, -60, 0, 90), Position = UDim2.fromOffset(30, 300), Text = "Do not open until\nyou are told to.", Font = Ui.Bold, TextSize = 28, TextColor3 = Ui.Red, ZIndex = 6, Parent = cover })
	Ui.frame({ Size = UDim2.new(1, -80, 0, 4), Position = UDim2.fromOffset(40, 260), BackgroundColor3 = Ui.Ink, ZIndex = 6, Parent = cover })
	booklet = { gui = gui, blocks = blocks, pageLabel = pageLabel, prev = prev, next = nextB, cover = cover, title = title }
end

local function renderBooklet()
	if not booklet then return end
	local live = State.questions ~= nil and (State.phase == Constants.Phase.Exam or State.phase == Constants.Phase.Results)
	booklet.cover.Visible = not live
	if not live then return end
	booklet.title.Text = if State.subject == "Random" then "POP QUIZ" else string.upper(State.subject or "") .. " TEST"
	booklet.pageLabel.Text = `Page {State.page} of {State.pages}`
	booklet.prev.Visible = State.page > 1
	booklet.next.Visible = State.page < State.pages
	local key = State.mine and State.mine.key
	for slot, block in booklet.blocks do
		local qi = (State.page - 1) * PER_PAGE + slot
		local q = State.questions[qi]
		block.frame.Visible = q ~= nil
		if q then
			block.text.Text = `{qi}.  {q.text}`
			for c, r in block.rows do
				r.label.Text = q.choices[c]
				local picked = State.answers[qi] == c
				local stroke = r.badge:FindFirstChildOfClass("UIStroke")
				local col = Ui.Grey
				if key and State.phase == Constants.Phase.Results then
					if key[qi] == c then col = Ui.Green elseif picked then col = Ui.Red end
				elseif picked then
					col = Ui.Graphite
				end
				local on = picked or col == Ui.Green
				r.badge.BackgroundColor3 = if on then col else Ui.Paper
				r.badge.TextColor3 = if on then Ui.Paper else Ui.Grey
				stroke.Color = col
				r.row.BackgroundColor3 = if picked then Ui.PaperDark else Ui.Paper
				r.label.Font = if picked then Ui.Bold else Ui.Body
			end
		end
	end
end

-- ---------------------------------------------------------------- answer sheet
local function sheetLayout(part: BasePart, name: string, interactive: boolean)
	local gui = Ui.surface(part, name, PPS, holder)
	if interactive then part.CanQuery = true end
	local h = part.Size.X * PPS
	local root = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.Paper, Parent = gui })
	Ui.label({ Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 8), Text = "ANSWER SHEET", Font = Ui.Title, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	local form = Ui.label({ Size = UDim2.fromOffset(120, 34), Position = UDim2.new(1, -132, 0, 8), Text = "FORM A", TextSize = 20, TextColor3 = Ui.Red, TextXAlignment = Enum.TextXAlignment.Right, Parent = root })
	local name2 = Ui.label({ Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 42), Text = "", Font = Ui.Hand, TextSize = 26, TextColor3 = Ui.Blue, TextXAlignment = Enum.TextXAlignment.Left, Parent = root })
	Ui.frame({ Size = UDim2.new(1, -24, 0, 3), Position = UDim2.fromOffset(12, 76), BackgroundColor3 = Ui.Ink, Parent = root })
	local rowH = math.min(56, (h - 90 - 62) / N)
	local rows = {}
	for i = 1, N do
		local y = 86 + (i - 1) * rowH
		Ui.label({ Size = UDim2.fromOffset(44, rowH), Position = UDim2.fromOffset(10, y), Text = tostring(i), TextSize = 26, Parent = root })
		local bubbles = {}
		for c = 1, 4 do
			local b = bubble(root, rowH - 10, LETTERS[c])
			b.Position = UDim2.fromOffset(66 + (c - 1) * (rowH + 22), y + 5)
			b.Active = interactive
			if interactive then
				b.Activated:Connect(function()
					Actions.answer(i, c)
					Audio.play("Pencil")
				end)
			end
			bubbles[c] = b
		end
		rows[i] = bubbles
	end
	return { gui = gui, root = root, rows = rows, form = form, name = name2 }
end

local function buildSheet(part: BasePart)
	sheet = sheetLayout(part, "Sheet", true)
	sheet.name.Text = "Name: " .. player.DisplayName
	local hand = Ui.button({
		Size = UDim2.new(1, -40, 0, 46), Position = UDim2.new(0, 20, 1, -54), Text = "HAND IN", Font = Ui.Title, TextSize = 26,
		BackgroundColor3 = Ui.Green, TextColor3 = Ui.Paper, Visible = false, Parent = sheet.root,
	}, { Ui.corner(10) })
	hand.Activated:Connect(function()
		if os.clock() - handArmed < 3 then
			Actions.handIn()
		else
			handArmed = os.clock()
			hand.Text = "SURE? CLICK AGAIN"
			task.delay(3, function()
				if hand.Parent and not State.handedIn then hand.Text = "HAND IN" end
			end)
		end
	end)
	sheet.hand = hand
end

local function renderSheet()
	if not sheet then return end
	sheet.form.Text = "FORM " .. (State.form or "A")
	local results = State.phase == Constants.Phase.Results and State.mine ~= nil
	local key = results and State.mine.key
	local live = State.phase == Constants.Phase.Exam and State.questions ~= nil
	for i, bubbles in sheet.rows do
		local a = if live or results then (State.answers[i] or 0) else 0
		for c, b in bubbles do
			local mark = nil
			if key then
				if key[i] == c then mark = "right" elseif a == c then mark = "wrong" end
			end
			paintBubble(b, a == c, mark)
		end
	end
	local done = live and Actions.canAct() and Actions.answered() >= N
	sheet.hand.Visible = done or (live and State.handedIn)
	if State.handedIn then
		sheet.hand.Text = "HANDED IN"
		sheet.hand.BackgroundColor3 = Ui.Grey
	elseif os.clock() - handArmed >= 3 then
		sheet.hand.Text = "HAND IN"
		sheet.hand.BackgroundColor3 = Ui.Green
	end
end

-- ---------------------------------------------------------------- peeking
local function clearPeek()
	if peekGui then
		peekGui:Destroy()
		peekGui = nil
	end
end

local function showPeek(data)
	clearPeek()
	if State.pose ~= "LeanSide" and State.pose ~= "LeanAcross" then return end
	local desk
	for _, d in workspace.Classroom.Desks:GetChildren() do
		if d:GetAttribute("Index") == data.desk then desk = d end
	end
	if not desk then return end
	local view = sheetLayout(desk.Sheet, "Peek", false)
	peekGui = view.gui
	-- the desk across faces the other way: turn its sheet round so it can be read from here
	if State.deskModel and State.deskModel:GetAttribute("Across") == data.desk then view.root.Rotation = 180 end
	view.form.Text = "FORM " .. data.form
	view.name.Text = "Name: " .. tostring(data.name or "")
	for i, bubbles in view.rows do
		local ch = string.sub(data.answers, i, i)
		for c, b in bubbles do
			paintBubble(b, ch == LETTERS[c])
		end
	end
	if data.covered then
		Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.Paper, ZIndex = 8, Parent = view.root })
		Ui.label({ Size = UDim2.new(1, -20, 0, 120), Position = UDim2.new(0, 10, 0.35, 0), Text = "Covered!", Font = Ui.Title, TextSize = 46, TextColor3 = Ui.Red, ZIndex = 9, Parent = view.root })
	end
end

-- ---------------------------------------------------------------- stamps
local STAMP_COLORS = { ["A+"] = Ui.Green, A = Ui.Green, B = Ui.Blue, C = Ui.Yellow, D = Color3.fromHex("F08A3C"), F = Ui.Red }

local function setStamp(desk: Instance)
	local old = stamps[desk]
	if old then
		old:Destroy()
		stamps[desk] = nil
	end
	local grade = desk:GetAttribute("Stamp")
	if not grade then return end
	local part = desk:FindFirstChild("Sheet")
	if not part then return end
	local gui = Ui.surface(part, "Stamp", 100, holder)
	gui.ZOffset = 2
	local col = STAMP_COLORS[grade] or Ui.Red
	local label = Ui.label({
		Size = UDim2.fromScale(0.9, 0.5), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -14,
		Text = grade, Font = Ui.Title, TextScaled = true, TextColor3 = col, Parent = gui,
	}, { Ui.textStroke(3, Ui.Paper) })
	local scale = Ui.new("UIScale", { Scale = 2.6, Parent = label })
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	stamps[desk] = gui
	if desk == State.deskModel then Audio.play("Stamp") end
end

-- ---------------------------------------------------------------- wiring
local function rebuild()
	local desk = State.deskModel
	if desk == builtFor then return end
	builtFor = desk
	if booklet then booklet.gui:Destroy(); booklet = nil end
	if sheet then sheet.gui:Destroy(); sheet = nil end
	if not desk then return end
	buildBooklet(desk:WaitForChild("Booklet"))
	buildSheet(desk:WaitForChild("Sheet"))
end

function DeskView.init()
	holder = Instance.new("Folder")
	holder.Name = "DeskGuis"
	holder.Parent = player:WaitForChild("PlayerGui")

	State.on("state", function()
		rebuild()
		renderBooklet()
		renderSheet()
	end)
	State.on("answers", function()
		renderBooklet()
		renderSheet()
	end)
	State.on("page", function()
		renderBooklet()
		Audio.play("Page")
	end)
	State.on("handedIn", renderSheet)
	State.on("pose", function(pose)
		if pose ~= "LeanSide" and pose ~= "LeanAcross" then clearPeek() end
	end)
	State.on("peek", showPeek)

	local desks = workspace:WaitForChild("Classroom"):WaitForChild("Desks")
	for _, d in desks:GetChildren() do
		d:GetAttributeChangedSignal("Stamp"):Connect(function() setStamp(d) end)
		setStamp(d)
	end
end

return DeskView
