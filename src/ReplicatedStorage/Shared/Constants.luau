--!strict
-- Shared tuning and layout. Both sides read this; nothing secret lives here.
local Constants = {}

Constants.GAME_NAME = "Don't Get Caught Cheating"

-- Round timing (seconds)
Constants.INTERMISSION_TIME = 14
Constants.EXAM_TIME = 150
Constants.RESULTS_TIME = 14
Constants.LATE_JOIN_MIN_TIME = 45        -- join with at least this much of a test left and you sit it straight away

Constants.QUESTIONS_PER_TEST = 8
Constants.QUESTIONS_PER_PAGE = 2
Constants.CHOICES = { "A", "B", "C", "D" }

-- Classroom layout: desks sit in pods of four (see studio/build_classroom.lua). Each desk model carries
-- the attributes Pod, Side (-1/1: which way the pod-mate beside you sits), Beside and Across (desk indexes).
-- offsets from a desk's pivot (desk space: student sits at +Z and faces -Z)
Constants.EYE_OFFSET = Vector3.new(0, 4.55, 2.15)
Constants.HEAD_OFFSET = Vector3.new(0, 4.4, 2.45)      -- where the teacher "sees" a student
Constants.SEAT_OFFSET = Vector3.new(0, 1.7, 2.45)
Constants.BOOKLET_OFFSET = Vector3.new(-0.95, 3.34, 0.12)
Constants.SHEET_OFFSET = Vector3.new(0.72, 3.33, 0.15)

Constants.Phase = { Intermission = "Intermission", Exam = "Exam", Results = "Results" }

-- Poses the client can be in. "exposure" is how fast the teacher's suspicion fills while she sees you,
-- "range" scales her sight range for that pose (a phone under the desk is harder to spot).
Constants.Pose = {
	Idle = { exposure = 0, range = 0 },
	Write = { exposure = 0, range = 0 },
	PhoneAim = { exposure = 72, range = 1.0 },
	PhoneLap = { exposure = 32, range = 0.6 },
	LeanSide = { exposure = 54, range = 0.9 },      -- a glance at the desk beside you
	LeanAcross = { exposure = 64, range = 1.0 },    -- stretching over the table is harder to miss
	Throw = { exposure = 60, range = 0.9 },
	Out = { exposure = 0, range = 0 },
}

Constants.SUSPICION_MAX = 100
Constants.SUSPICION_WARN = 55
Constants.SUSPICION_DECAY_SAFE = 5      -- per second, while unseen and behaving
Constants.SUSPICION_DECAY_RISKY = 1.5   -- per second, while unseen but still up to something
Constants.CLOSE_RANGE = 5.5             -- studs: she notices anything this close in front of her

-- Phone
Constants.PHONE_PHOTOS = 3
Constants.PHONE_PROCESS_TIME = 8.0
Constants.PHONE_FASTDATA_MUL = 0.75      -- "5G Signal" coin upgrade
Constants.PHONE_PASS_MUL = 0.5           -- "QuizWiz Pro" game pass
Constants.PHONE_SNAP_COOLDOWN = 1.0
Constants.SHUTTER_HEARING = 1.0          -- multiplier on the teacher's hearing radius

-- Peeking
Constants.NEIGHBOR_NOTICE_MIN = 2.4      -- seconds of continuous staring before an NPC neighbour reacts
Constants.NEIGHBOR_NOTICE_MAX = 4.2
Constants.NEIGHBOR_COVER_TIME = 12
-- A teacher's pet (the classmate in a collar and tie) does not just cover up: they tell the teacher.
Constants.SNITCH_CHANCE = 0.17
Constants.SNITCH_NOTICE_MUL = 0.6        -- they notice sooner
Constants.SNITCH_SUSPICION = 22
Constants.SNITCH_STARE = 4.5             -- seconds the teacher stands over your table afterwards

-- Paper balls (distraction)
Constants.PAPER_BALLS = 1
Constants.BALL_FLIGHT_TIME = 0.9
Constants.BALL_DISTRACT_TIME = 6

-- Rewards
Constants.COINS_PER_CORRECT = 10
Constants.GRADE_BONUS = { ["A+"] = 80, A = 50, B = 30, C = 15, D = 5, F = 0 }
Constants.HONEST_MULTIPLIER = 2
Constants.CLOSE_CALL_BONUS = 15

Constants.Upgrades = {
	{ id = "QuietCam", name = "Silent Shutter", price = 150, desc = "Your camera makes no sound. The teacher never hears a photo." },
	{ id = "FastData", name = "5G Signal", price = 200, desc = "Photos are solved 25% faster." },
	{ id = "BigBattery", name = "Power Bank", price = 250, desc = "+2 photos every test." },
	{ id = "ExtraBall", name = "Scrap Paper", price = 120, desc = "+1 paper ball to throw as a distraction." },
	{ id = "PokerFace", name = "Poker Face", price = 300, desc = "Suspicion fades twice as fast." },
}

-- Game passes, bought with Robux (ids from the Creator Dashboard; 0 hides the offer).
Constants.GamePasses = {
	FastPhone = { id = 2108709683, name = "QuizWiz Pro", price = 60, desc = "Your phone finds the answers in half the time. Forever." },
}

-- Teachers. Looks use parts of the Kid asset; numbers drive the AI.
-- stepOut: chance per patrol decision that the teacher leaves the room for a moment (a free window, if you trust it).
Constants.Teachers = {
	{
		id = "Dozer", name = "Mr. Dozer", title = "Substitute", scale = 1.14,
		look = { Skin = "E9B48A", Shirt = "F2E8C9", Pants = "6B5A45", Shoes = "3A2A1E", HairColor = "6B5A45", Acc = { "Mustache", "Tie", "Collar" } },
		speed = 6.2, fov = 74, range = 28, hearing = 18, reaction = 0.8, scanChance = 0.32, boardEvery = 30, fakeOut = 0.1, stare = 2.4, stepOut = 0.1,
	},
	{
		id = "Hawk", name = "Ms. Hawk", title = "Head of Maths", scale = 1.12,
		look = { Skin = "F0C39A", Shirt = "7A4FA3", Pants = "2E2E36", Shoes = "1E1F24", Hair = "Hair_Bun", HairColor = "8C8C96", Acc = { "Glasses", "Lenses", "BrowsAngry", "Skirt", "Collar" } },
		speed = 7.8, fov = 95, range = 35, hearing = 27, reaction = 0.4, scanChance = 0.45, boardEvery = 44, fakeOut = 0.45, stare = 3.0, stepOut = 0.05,
	},
	{
		id = "Brick", name = "Coach Brick", title = "PE and Detention", scale = 1.2,
		look = { Skin = "C68E63", Shirt = "D9483F", Pants = "1E1F24", Shoes = "F4F2EC", HairColor = "2A2118", Acc = { "Cap", "BrowsAngry" }, CapColor = "1E1F24" },
		speed = 10.5, fov = 82, range = 31, hearing = 30, reaction = 0.3, scanChance = 0.24, boardEvery = 60, fakeOut = 0.25, stare = 2.2, stepOut = 0.07,
	},
}

Constants.Subjects = { "Science", "History", "Geography", "Maths", "Language", "Random" }

function Constants.grade(correct: number, total: number): string
	local pct = if total > 0 then correct / total else 0
	if pct >= 1 then return "A+" end
	if pct >= 0.85 then return "A" end
	if pct >= 0.7 then return "B" end
	if pct >= 0.55 then return "C" end
	if pct >= 0.4 then return "D" end
	return "F"
end

return Constants
