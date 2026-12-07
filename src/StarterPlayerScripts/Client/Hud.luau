--!nonstrict
-- Screen interface: clock, the suspicion meter with its watching eye, action buttons (which double as the
-- touch controls), pop-up banners, the between-tests panel with the shop, and the results card.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local GuiService = game:GetService("GuiService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local State = require(script.Parent.ClientState)
local Actions = require(script.Parent.Actions)
local Audio = require(script.Parent.Audio)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World)

local player = Players.LocalPlayer
local Hud = {}

local gui: ScreenGui
local scale: UIScale
local clock, clockBox, subLine, coinLabel, coinPill
local touchMode: boolean? = nil
local meter, meterFill, eyeLid, eyePupil, eyeLabel, eyeWhite
local vignette = {}
local hint, banner, flash
local buttons = {}
local interPanel, interTitle, interTeacher, interCount, shopList, howTo
local resultPanel, resGrade, resScore, resLines, resRows
local caughtPanel
local hintUntil = 0
local rootFrame: Frame
local shownResultsFor = -1

local WHITE = Color3.new(1, 1, 1)

local function pop(obj: GuiObject, from: number?)
	local s = obj:FindFirstChildOfClass("UIScale") or Ui.new("UIScale", { Parent = obj })
	s.Scale = from or 1.35
	TweenService:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function Hud.banner(text: string, color: Color3?, seconds: number?)
	banner.Text = text
	banner.TextColor3 = color or WHITE
	banner.TextTransparency = 0
	banner.Visible = true
	local stroke = banner:FindFirstChildOfClass("UIStroke")
	stroke.Transparency = 0
	pop(banner, 1.6)
	local stamp = os.clock()
	banner:SetAttribute("Stamp", stamp)
	task.delay(seconds or 2.2, function()
		if banner:GetAttribute("Stamp") ~= stamp then return end
		TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
end

function Hud.hint(text: string, seconds: number?)
	hint.Text = text
	hintUntil = os.clock() + (seconds or 3)
end

function Hud.flash()
	flash.BackgroundTransparency = 0.05
	TweenService:Create(flash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

-- ---------------------------------------------------------------- construction
local HOW_TO_KEYS = "<b><font size=\"24\">HOW TO PASS</font></b>\n\n"
	.. "<b>W</b>  Look at your paper and click your answers.\n\n"
	.. "<b>F</b>  Phone: photograph a page, hide the phone, read the answers.\n\n"
	.. "<b>Q / E</b>  Hold to peek beside you or across your table. Kids in glasses know their stuff. Kids in a tie tell the teacher.\n\n"
	.. "<b>G</b>  Throw a paper ball to send the teacher the wrong way.\n\n"
	.. "<b>S</b>  Look up and act natural when the eye opens.\n\n"
	.. "<font color=\"#D9483F\"><b>Fill the red bar and you fail.</b></font>  No cheating at all pays double."
local HOW_TO_TOUCH = "<b><font size=\"24\">HOW TO PASS</font></b>\n\n"
	.. "<b>PAPER</b>  Look at your test and tap your answers.\n\n"
	.. "<b>PHONE</b>  Photograph a page, hide the phone, read the answers.\n\n"
	.. "<b>PEEK</b>  Hold to peek beside you or across your table. Kids in glasses know their stuff. Kids in a tie tell the teacher.\n\n"
	.. "<b>THROW</b>  Look where you want it to land, then throw a paper ball to send the teacher the wrong way.\n\n"
	.. "<b>LOOK UP</b>  Act natural when the eye opens.\n\n"
	.. "<font color=\"#D9483F\"><b>Fill the red bar and you fail.</b></font>  No cheating at all pays double."

local function actionButton(parent, order: number, key: string, text: string, color: Color3)
	local b = Ui.button({
		Size = UDim2.fromOffset(118, 78), LayoutOrder = order, BackgroundColor3 = Ui.Paper, Text = "", Parent = parent,
	}, { Ui.corner(14), Ui.stroke(3) })
	Ui.frame({ Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 1, -8), BackgroundColor3 = color, Parent = b }, { Ui.corner(6) })
	local keyLabel = Ui.label({ Name = "Key", Size = UDim2.fromOffset(30, 26), Position = UDim2.fromOffset(6, 5), Text = key, TextSize = 16, BackgroundTransparency = 0, BackgroundColor3 = Ui.Ink, TextColor3 = WHITE, Parent = b }, { Ui.corner(6) })
	local label = Ui.label({ Name = "Label", Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 32), Text = text, Font = Ui.Title, TextSize = 19, Parent = b })
	local count = Ui.label({ Name = "Count", Size = UDim2.fromOffset(40, 26), Position = UDim2.new(1, -46, 0, 5), Text = "", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right, Parent = b })
	return { button = b, label = label, count = count, color = color, key = keyLabel }
end

local function build()
	gui = Ui.new("ScreenGui", { Name = "Hud", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5, Parent = player.PlayerGui })
	-- edge glow that reddens as suspicion climbs
	for i, spec in { { UDim2.new(1, 0, 0.22, 0), UDim2.fromScale(0, 0), 90 }, { UDim2.new(1, 0, 0.22, 0), UDim2.fromScale(0, 0.78), -90 }, { UDim2.new(0.16, 0, 1, 0), UDim2.fromScale(0, 0), 0 }, { UDim2.new(0.16, 0, 1, 0), UDim2.fromScale(0.84, 0), 180 } } do
		local f = Ui.frame({ Size = spec[1], Position = spec[2], BackgroundColor3 = Ui.Red, BackgroundTransparency = 1, Parent = gui })
		Ui.new("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
		vignette[i] = f
	end
	flash = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 50, Parent = gui })

	local root = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	scale = Ui.new("UIScale", { Parent = root })
	rootFrame = root

	-- top: clock on the left and the suspicion meter on the right, one row, so neither sits on the test
	local top = Ui.frame({ Size = UDim2.fromOffset(250, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -232, 0, 44), BackgroundColor3 = Ui.Ink, Parent = root }, { Ui.corner(18), Ui.stroke(3, WHITE, 0.2) })
	clockBox = top
	clock = Ui.label({ Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, 4), Text = "0:00", Font = Ui.Title, TextSize = 46, TextColor3 = WHITE, Parent = top })
	subLine = Ui.label({ Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 56), Text = "", TextSize = 15, TextColor3 = Ui.Yellow, Parent = top })

	-- suspicion meter with the eye
	meter = Ui.frame({ Size = UDim2.fromOffset(360, 30), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 177, 0, 71), BackgroundColor3 = Ui.Ink, Visible = false, Parent = root }, { Ui.corner(15), Ui.stroke(3, WHITE, 0.2) })
	local track = Ui.frame({ Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), BackgroundColor3 = Color3.fromHex("33363E"), ClipsDescendants = true, Parent = meter }, { Ui.corner(10) })
	meterFill = Ui.frame({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.Green, Parent = track }, { Ui.corner(10) })
	Ui.frame({ Size = UDim2.new(0, 3, 1, 0), Position = UDim2.fromScale(Constants.SUSPICION_WARN / 100, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.4, Parent = track })
	local eyeRim = Ui.frame({ Size = UDim2.fromOffset(82, 58), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -8, 0.5, 0), BackgroundColor3 = Ui.Ink, Parent = meter }, { Ui.corner(0.5, true) })
	eyeWhite = Ui.new("CanvasGroup", { Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = eyeRim }, { Ui.corner(0.5, true) })
	eyePupil = Ui.frame({ Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Ui.Ink, Parent = eyeWhite }, { Ui.corner(0.5, true) })
	eyeLid = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromHex("C9A27E"), Parent = eyeWhite })
	Ui.frame({ Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 1, -4), BackgroundColor3 = Ui.Ink, Parent = eyeLid })
	eyeLabel = Ui.label({ Size = UDim2.fromOffset(360, 24), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Text = "", Font = Ui.Title, TextSize = 20, TextColor3 = WHITE, Parent = meter }, { Ui.textStroke(3) })

	-- coins
	coinPill = Ui.frame({ Size = UDim2.fromOffset(150, 44), Position = UDim2.fromOffset(24, 60), BackgroundColor3 = Ui.Ink, Parent = root }, { Ui.corner(22), Ui.stroke(3, WHITE, 0.2) })
	Ui.frame({ Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(9, 8), BackgroundColor3 = Ui.Yellow, Parent = coinPill }, { Ui.corner(0.5, true), Ui.stroke(3, Color3.fromHex("B88A12")) })
	coinLabel = Ui.label({ Size = UDim2.new(1, -52, 1, 0), Position = UDim2.fromOffset(46, 0), Text = "0", Font = Ui.Title, TextSize = 24, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Parent = coinPill })

	-- banner + hint
	banner = Ui.label({ Size = UDim2.new(1, -80, 0, 80), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.26, 0), Text = "", Font = Ui.Title, TextSize = 60, TextColor3 = WHITE, Visible = false, ZIndex = 20, Parent = root }, { Ui.textStroke(5) })
	hint = Ui.label({ Size = UDim2.new(1, -80, 0, 34), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -128), Text = "", Font = Ui.Bold, TextSize = 22, TextColor3 = WHITE, Parent = root }, { Ui.textStroke(3) })

	-- action bar
	local bar = Ui.frame({ Size = UDim2.new(1, 0, 0, 84), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), BackgroundTransparency = 1, Parent = root }, {
		Ui.new("UIScale", { Name = "Grow" }),
		Ui.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	buttons.LeanSide = actionButton(bar, 1, "Q", "PEEK SIDE", Ui.Blue)
	buttons.Write = actionButton(bar, 2, "W", "PAPER", Ui.Green)
	buttons.Idle = actionButton(bar, 3, "S", "LOOK UP", Ui.Grey)
	buttons.Phone = actionButton(bar, 4, "F", "PHONE", Ui.Red)
	buttons.Throw = actionButton(bar, 5, "G", "THROW", Ui.Yellow)
	buttons.LeanAcross = actionButton(bar, 6, "E", "PEEK OVER", Ui.Blue)
	buttons.Write.button.Activated:Connect(function() Actions.setPose("Write") end)
	buttons.Idle.button.Activated:Connect(function() Actions.setPose("Idle") end)
	buttons.Phone.button.Activated:Connect(function()
		if State.pose == "PhoneAim" then Actions.snap() else Actions.phone() end
	end)
	buttons.Throw.button.Activated:Connect(Actions.throw)
	for name, dir in { LeanSide = "Side", LeanAcross = "Across" } do
		-- hold to peek; the release is watched globally so a finger that slides off the button still lets go
		local b = buttons[name].button
		local held: InputObject? = nil
		b.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				held = input
				Actions.lean(dir, true)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if held and (input == held or (held.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
				held = nil
				Actions.lean(dir, false)
			end
		end)
	end
	buttons.bar = bar

	-- between tests: who is next, how to play, shop
	interPanel = Ui.frame({ Size = UDim2.fromOffset(880, 566), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), BackgroundColor3 = Ui.Paper, Visible = false, Parent = root }, { Ui.corner(22), Ui.stroke(5) })
	interTitle = Ui.label({ Size = UDim2.new(1, -60, 0, 50), Position = UDim2.fromOffset(30, 18), Text = "NEXT TEST", Font = Ui.Title, TextSize = 40, TextXAlignment = Enum.TextXAlignment.Left, Parent = interPanel })
	interCount = Ui.label({ Size = UDim2.fromOffset(200, 50), Position = UDim2.new(1, -230, 0, 18), Text = "", Font = Ui.Title, TextSize = 40, TextColor3 = Ui.Red, TextXAlignment = Enum.TextXAlignment.Right, Parent = interPanel })
	interTeacher = Ui.label({ Size = UDim2.new(1, -60, 0, 30), Position = UDim2.fromOffset(30, 68), Text = "", TextSize = 22, TextColor3 = Ui.Graphite, TextXAlignment = Enum.TextXAlignment.Left, Parent = interPanel })
	Ui.frame({ Size = UDim2.new(1, -60, 0, 4), Position = UDim2.fromOffset(30, 106), BackgroundColor3 = Ui.Ink, Parent = interPanel })
	howTo = Ui.label({
		Size = UDim2.fromOffset(380, 432), Position = UDim2.fromOffset(30, 120), TextSize = 18, Font = Ui.Body, RichText = true, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = interPanel,
		Text = HOW_TO_KEYS,
	})
	Ui.label({ Size = UDim2.fromOffset(410, 30), Position = UDim2.fromOffset(440, 118), Text = "SCHOOL SHOP", Font = Ui.Title, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, Parent = interPanel })
	shopList = Ui.frame({ Size = UDim2.fromOffset(410, 366), Position = UDim2.fromOffset(440, 152), BackgroundTransparency = 1, Parent = interPanel }, {
		Ui.new("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for key, pass in Constants.GamePasses do
		if pass.id <= 0 then continue end
		local row = Ui.frame({ Name = "Pass_" .. key, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = 0, BackgroundColor3 = Ui.Blue, Parent = shopList }, { Ui.corner(10) })
		Ui.label({ Size = UDim2.new(1, -130, 0, 24), Position = UDim2.fromOffset(12, 5), Text = pass.name, TextSize = 19, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		Ui.label({ Size = UDim2.new(1, -130, 0, 22), Position = UDim2.fromOffset(12, 28), Text = pass.desc, Font = Ui.Body, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local buy = Ui.button({ Name = "Buy", Size = UDim2.fromOffset(104, 38), Position = UDim2.new(1, -112, 0, 8), Text = `R$ {pass.price}`, Font = Ui.Title, TextSize = 20, BackgroundColor3 = WHITE, Parent = row }, { Ui.corner(10), Ui.stroke(2.5) })
		buy.Activated:Connect(function()
			if State.profile.passes and State.profile.passes[key] then return end
			Audio.play("Click")
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end)
	end
	for i, u in Constants.Upgrades do
		local row = Ui.frame({ Name = u.id, Size = UDim2.new(1, 0, 0, 54), LayoutOrder = i, BackgroundColor3 = Ui.PaperDark, Parent = shopList }, { Ui.corner(10) })
		Ui.label({ Size = UDim2.new(1, -130, 0, 24), Position = UDim2.fromOffset(12, 5), Text = u.name, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
		Ui.label({ Size = UDim2.new(1, -130, 0, 22), Position = UDim2.fromOffset(12, 28), Text = u.desc, Font = Ui.Body, TextSize = 13, TextColor3 = Ui.Graphite, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local buy = Ui.button({ Name = "Buy", Size = UDim2.fromOffset(104, 38), Position = UDim2.new(1, -112, 0, 8), Text = tostring(u.price), Font = Ui.Title, TextSize = 20, BackgroundColor3 = Ui.Yellow, Parent = row }, { Ui.corner(10), Ui.stroke(2.5) })
		buy.Activated:Connect(function()
			Audio.play("Click")
			Actions.buy(u.id)
		end)
	end

	-- results card
	resultPanel = Ui.frame({ Size = UDim2.fromOffset(820, 470), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), BackgroundColor3 = Ui.Paper, Visible = false, Parent = root }, { Ui.corner(22), Ui.stroke(5) })
	Ui.label({ Size = UDim2.new(1, -60, 0, 50), Position = UDim2.fromOffset(30, 16), Text = "REPORT CARD", Font = Ui.Title, TextSize = 38, TextXAlignment = Enum.TextXAlignment.Left, Parent = resultPanel })
	Ui.frame({ Size = UDim2.new(1, -60, 0, 4), Position = UDim2.fromOffset(30, 70), BackgroundColor3 = Ui.Ink, Parent = resultPanel })
	resGrade = Ui.label({ Size = UDim2.fromOffset(250, 210), Position = UDim2.fromOffset(40, 84), Text = "A", Font = Ui.Title, TextSize = 190, TextColor3 = Ui.Green, Rotation = -8, Parent = resultPanel })
	resScore = Ui.label({ Size = UDim2.fromOffset(280, 34), Position = UDim2.fromOffset(30, 300), Text = "", Font = Ui.Title, TextSize = 28, Parent = resultPanel })
	resLines = Ui.label({ Size = UDim2.fromOffset(280, 120), Position = UDim2.fromOffset(30, 338), Text = "", TextSize = 19, Font = Ui.Body, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = resultPanel })
	resRows = Ui.label({ Size = UDim2.fromOffset(440, 370), Position = UDim2.fromOffset(350, 86), Text = "", TextSize = 20, Font = Ui.Body, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = resultPanel })

	-- caught overlay
	caughtPanel = Ui.frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.Red, BackgroundTransparency = 1, Visible = false, ZIndex = 30, Parent = gui })
	Ui.label({ Name = "Big", Size = UDim2.new(1, 0, 0, 160), Position = UDim2.fromScale(0, 0.3), Text = "CAUGHT!", Font = Ui.Title, TextSize = 150, TextColor3 = WHITE, ZIndex = 31, Parent = caughtPanel }, { Ui.textStroke(8) })
	Ui.label({ Name = "Small", Size = UDim2.new(1, 0, 0, 50), Position = UDim2.new(0, 0, 0.3, 170), Text = "Zero marks. See me after class.", Font = Ui.Title, TextSize = 36, TextColor3 = WHITE, ZIndex = 31, Parent = caughtPanel }, { Ui.textStroke(4) })
end

-- ---------------------------------------------------------------- refresh
local GRADE_COLORS = { ["A+"] = Ui.Green, A = Ui.Green, B = Ui.Blue, C = Color3.fromHex("C9960A"), D = Color3.fromHex("F08A3C"), F = Ui.Red }

local function refreshShop()
	local p = State.profile
	coinLabel.Text = tostring(p.coins or 0)
	for key, pass in Constants.GamePasses do
		local row = shopList:FindFirstChild("Pass_" .. key)
		if row then
			local has = p.passes ~= nil and p.passes[key] == true
			row.Buy.Text = if has then "OWNED" else `R$ {pass.price}`
			row.Buy.BackgroundColor3 = if has then Ui.Green else WHITE
			row.Buy.TextColor3 = if has then WHITE else Ui.Ink
		end
	end
	for _, u in Constants.Upgrades do
		local row = shopList:FindFirstChild(u.id)
		if row then
			local buy = row.Buy
			if p.upgrades and p.upgrades[u.id] then
				buy.Text = "OWNED"
				buy.BackgroundColor3 = Ui.Green
				buy.TextColor3 = WHITE
				buy.Active = false
			else
				buy.Text = tostring(u.price)
				buy.BackgroundColor3 = if (p.coins or 0) >= u.price then Ui.Yellow else Ui.PaperDark
				buy.TextColor3 = Ui.Ink
				buy.Active = true
			end
		end
	end
end

local function refreshResults()
	local mine, res = State.mine, State.results
	if mine then
		resGrade.Text = mine.grade
		resGrade.TextColor3 = GRADE_COLORS[mine.grade] or Ui.Red
		resScore.Text = if mine.caught then "Caught cheating" else `{mine.correct} / {mine.total} correct`
		local lines = {}
		if mine.caught then
			table.insert(lines, "No coins this time.")
		else
			if mine.honest and mine.correct / mine.total >= 0.55 then table.insert(lines, "<font color=\"#3FA66B\"><b>HONEST x2</b></font>") end
			if (mine.closeCalls or 0) > 0 then table.insert(lines, `Close calls: {mine.closeCalls}`) end
			table.insert(lines, `<b><font size="26">+{mine.coins} coins</font></b>`)
		end
		resLines.Text = table.concat(lines, "\n")
	else
		resGrade.Text = "-"
		resGrade.TextColor3 = Ui.Grey
		resScore.Text = "You sat this one out"
		resLines.Text = ""
	end
	local rows = { `<b><font size="24">CLASS RANKING</font></b>   <font color="#8C939C">class average {res and res.classAverage or 0}%</font>`, "" }
	if res then
		local function line(i, r)
			local tag = if r.caught then "<font color=\"#D9483F\">CAUGHT</font>" elseif r.honest then "<font color=\"#3FA66B\">honest</font>" else ""
			local name = if r.userId == player.UserId then `<font color="#3F7FD9"><b>{r.name} (you)</b></font>` elseif r.npc then `<font color="#55585F">{r.name}</font>` else `<b>{r.name}</b>`
			return `{i}.  {name}   <b>{r.grade}</b>  {r.correct}/{r.total}  {tag}`
		end
		local mineAt = 0
		for i, r in res.rows do
			if r.userId == player.UserId then mineAt = i end
		end
		for i, r in res.rows do
			if i > 10 then break end
			if i == 10 and mineAt > 10 then
				table.insert(rows, "...")
				table.insert(rows, line(mineAt, res.rows[mineAt]))
			else
				table.insert(rows, line(i, r))
			end
		end
	end
	resRows.Text = table.concat(rows, "\n")
end

local function refreshPhase()
	local exam = State.phase == Constants.Phase.Exam
	local acting = exam and State.active and not player:GetAttribute("Caught")
	meter.Visible = acting
	clockBox.Position = UDim2.new(0.5, if acting then -232 else 0, 0, 44)     -- alone, the clock sits in the middle
	buttons.bar.Visible = acting and not State.handedIn
	interPanel.Visible = State.phase == Constants.Phase.Intermission
	resultPanel.Visible = State.phase == Constants.Phase.Results
	if State.phase == Constants.Phase.Results then
		refreshResults()
		if shownResultsFor ~= State.round then
			shownResultsFor = State.round
			pop(resultPanel, 0.7)
			pop(resGrade, 3)
			if State.mine and (State.mine.coins or 0) > 0 then Audio.play("Coin") end
		end
	end
	if State.phase == Constants.Phase.Intermission and State.teacher then
		interTeacher.Text = `{State.teacher.name}, {State.teacher.title}, is setting the next paper.`
	end
	if not exam then caughtPanel.Visible = false end
	refreshShop()
end

local TOUCH_HINTS = {
	Idle = "Drag to look around",
	PhoneAim = "Tap the test to take the photo",
	PhoneLap = "Phone hidden in your lap. Wait for the answers.",
	LeanSide = "Let go before they notice",
	LeanAcross = "Let go before they notice",
}

local POSE_HINTS = {
	Idle = "Mouse: look around    W: your paper    F: phone    hold Q: peek beside    hold E: peek across    G: throw",
	Write = "Click an answer    A / D: turn the page    S: look up",
	PhoneAim = "Click or Space: take the photo    A / D: turn the page    S: put it away",
	PhoneLap = "Phone hidden in your lap. F: camera    S: put it away",
	LeanSide = "Peeking beside you... let go of Q before they notice",
	LeanAcross = "Peeking across the table... let go of E before they notice",
}

local function step(dt: number)
	local vp = workspace.CurrentCamera.ViewportSize
	local k, grow = State.layout(vp)
	local touch = State.touchOnly()
	scale.Scale = k
	rootFrame.Size = UDim2.fromScale(1 / k, 1 / k)      -- UIScale shrinks the frame too; undo that so it still fills the screen
	if touch ~= touchMode then
		-- phones and tablets: bigger buttons, no key names
		touchMode = touch
		buttons.bar.Grow.Scale = grow
		hint.Position = UDim2.new(0.5, 0, 1, -(30 + 84 * grow + 14))
		howTo.Text = if touch then HOW_TO_TOUCH else HOW_TO_KEYS
		for _, name in { "LeanSide", "Write", "Idle", "Phone", "Throw", "LeanAcross" } do
			buttons[name].key.Visible = not touch
			buttons[name].label.Position = UDim2.fromOffset(4, if touch then 20 else 32)
		end
	end
	-- keep the coins clear of the Roblox buttons in the top-left corner
	coinPill.Position = UDim2.fromOffset(24, math.max(60, (GuiService:GetGuiInset().Y + 10) / k))

	-- clock
	local left = State.endsAt - State.now()
	clock.Text = Ui.clock(left)
	local exam = State.phase == Constants.Phase.Exam
	clock.TextColor3 = if exam and left <= 20 then Ui.Red else WHITE
	if exam then
		subLine.Text = string.upper(`{State.subject}  -  {State.teacher and State.teacher.name or ""}`)
	elseif State.phase == Constants.Phase.Results then
		subLine.Text = "PENCILS DOWN"
	else
		subLine.Text = "NEXT TEST STARTS IN"
	end
	interCount.Text = Ui.clock(left)

	-- suspicion
	local s = (player:GetAttribute("Suspicion") or 0) / 100
	local watched = player:GetAttribute("Watched") == true
	meterFill.Size = meterFill.Size:Lerp(UDim2.fromScale(s, 1), 1 - math.exp(-14 * dt))
	meterFill.BackgroundColor3 = if s < 0.4 then Ui.Green:Lerp(Ui.Yellow, s / 0.4) else Ui.Yellow:Lerp(Ui.Red, math.clamp((s - 0.4) / 0.45, 0, 1))
	local open = 0
	if exam and State.active then
		open = if watched then 1 else 0.55 * World.awareness(State.deskCF * Constants.HEAD_OFFSET)
	end
	local lidGoal = UDim2.fromScale(1, 0.94 - 0.88 * open)
	eyeLid.Size = eyeLid.Size:Lerp(lidGoal, 1 - math.exp(-18 * dt))
	eyePupil.BackgroundColor3 = if s > 0.3 and watched then Ui.Red else Ui.Ink
	local t = os.clock()
	eyePupil.Position = UDim2.fromScale(0.5 + math.sin(t * 2.3) * 0.12, 0.5)
	local risky = Constants.Pose[State.pose] and Constants.Pose[State.pose].exposure > 0
	eyeLabel.Text = if watched and risky then "TEACHER SEES YOU!" elseif watched then "watching you" else ""
	eyeLabel.TextColor3 = if watched and risky then Ui.Red else WHITE
	meter.Rotation = if s > 0.7 then math.sin(t * 40) * 1.2 else 0
	for _, f in vignette do
		f.BackgroundTransparency = if exam and State.active then 1 - math.clamp((s - 0.25) / 0.75, 0, 1) * 0.75 else 1
	end
	Audio.loop("Ambience", if exam then 1 else 0.45)
	Audio.loop("Heartbeat", if exam and State.active then math.clamp((s - 0.35) / 0.5, 0, 1) else 0, 0.9 + s * 0.5)

	-- buttons
	if buttons.bar.Visible then
		buttons.Phone.count.Text = "x" .. Actions.photos()
		buttons.Throw.count.Text = "x" .. Actions.balls()
		buttons.Phone.label.Text = if State.pose == "PhoneAim" then "SNAP!" else "PHONE"
		for name, b in buttons do
			if name ~= "bar" then
				local on = (name == State.pose) or (name == "Phone" and (State.pose == "PhoneAim" or State.pose == "PhoneLap"))
				b.button.BackgroundColor3 = if on then b.color else Ui.Paper
			end
		end
	end

	-- hint line
	if os.clock() > hintUntil then
		local text = ""
		if exam and State.active then
			text = if State.handedIn then "Handed in. Sit tight and look innocent." else (POSE_HINTS[State.pose] or "")
			if touch and not State.handedIn then text = TOUCH_HINTS[State.pose] or "" end
		elseif exam then
			text = if player:GetAttribute("Caught") then "You are out until the next test." else "Test in progress. You join the next one."
		end
		hint.Text = text
	end
end

function Hud.showCaught()
	caughtPanel.Visible = true
	caughtPanel.BackgroundTransparency = 0.35
	TweenService:Create(caughtPanel, TweenInfo.new(1.2), { BackgroundTransparency = 0.8 }):Play()
	pop(caughtPanel.Big, 3)
	task.delay(5, function()
		caughtPanel.Visible = false
	end)
end

function Hud.init()
	build()
	State.on("state", refreshPhase)
	State.on("profile", refreshShop)
	State.on("handedIn", refreshPhase)
	State.on("hint", function(text) Hud.hint(text, 2.5) end)
	State.on("snap", function()
		Hud.flash()
		Audio.play("Shutter")
	end)
	RunService.RenderStepped:Connect(step)
end

return Hud
