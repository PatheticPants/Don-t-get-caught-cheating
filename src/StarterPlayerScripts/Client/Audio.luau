--!nonstrict
-- Every sound in the game by name. Ids are filled in once the effects are uploaded; a missing id is silent.
local SoundService = game:GetService("SoundService")

local Audio = {}

Audio.Ids = {
	Shutter = 140212870007525,
	Step = 72923425225858,
	Bell = 105794425229595,
	Caught = 95664163769479,
	Pencil = 129725751489039,
	Page = 87821075483606,
	Ding = 91469845999927,
	Heartbeat = 134907890505806,
	Whoosh = 89352732994044,
	Thud = 136050407502397,
	Hey = 129285148894354,
	Warn = 95770123262844,
	Coin = 88545420184162,
	Stamp = 79073365593234,
	Ambience = 104466124719497,
	Click = 118880882127227,
}
Audio.Volume = {
	Shutter = 0.9, Step = 0.5, Bell = 0.55, Caught = 0.9, Pencil = 0.3, Page = 0.45, Ding = 0.7, Heartbeat = 0.9,
	Whoosh = 0.6, Thud = 0.5, Hey = 0.8, Warn = 0.8, Coin = 0.55, Stamp = 0.9, Ambience = 0.5, Click = 0.4,
}

local loops = {}

local function make(name: string, parent: Instance?): Sound?
	local id = Audio.Ids[name]
	if not id or id == 0 then return nil end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. id
	s.Volume = Audio.Volume[name] or 0.6
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 90
	s.Parent = parent or SoundService
	return s
end

-- one-shot; give a part to play it in the world
function Audio.play(name: string, parent: Instance?, pitch: number?, volumeMul: number?)
	local s = make(name, parent)
	if not s then return end
	s.PlaybackSpeed = pitch or 1
	s.Volume *= volumeMul or 1
	s.Ended:Once(function() s:Destroy() end)
	task.delay(12, function() if s.Parent then s:Destroy() end end)
	s:Play()
end

-- looping bed whose volume the caller keeps setting (0 stops it)
function Audio.loop(name: string, volume: number, pitch: number?)
	local s = loops[name]
	if volume <= 0.01 then
		if s and s.IsPlaying then s:Stop() end
		return
	end
	if not s then
		s = make(name)
		if not s then return end
		s.Looped = true
		loops[name] = s
	end
	s.Volume = volume * (Audio.Volume[name] or 1)
	if pitch then s.PlaybackSpeed = pitch end
	if not s.IsPlaying then s:Play() end
end

return Audio
