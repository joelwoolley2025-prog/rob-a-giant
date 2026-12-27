--!strict
-- Every sound in the game, plus camera shake and punch. Built on the Audio API:
-- each sound -> its bus (effects, snore or music) -> the speakers, so Options can turn each bus up and down.
-- Recordings come from the Pro Sound Effects and APM libraries that Roblox licenses for use in experiences.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Options = require(script.Parent.Options)

-- `from` skips silence at the front of a recording; `stop` cuts a long tail.
type Clip = { asset: string, from: number?, stop: number?, gain: number? }

local function licensed(id: number, from: number?, stop: number?, gain: number?): Clip
	return { asset = "rbxassetid://" .. id, from = from, stop = stop, gain = gain }
end
local function builtin(name: string, from: number?, gain: number?): Clip
	return { asset = "rbxasset://sounds/" .. name, from = from, gain = gain }
end

local CLIPS: { [string]: Clip } = {
	click = licensed(9119717523, nil, nil, 0.9),
	tick = builtin("clickfast.wav", nil, 0.8),
	note = builtin("electronicpingshort.wav", 0.09, 0.55),
	win = builtin("victory.wav", nil, 0.7),
	boom = licensed(9125484709),
	crash = licensed(9125484367),
	land = builtin("action_jump_land.mp3"),
	jump = builtin("action_jump.mp3"),
	pop = licensed(9113944096, 2.45, 3.2, 1.2),
	creak = licensed(9126282474, 0.22, 4.2, 0.8),
	squeak = licensed(9125994773),
	squeal = licensed(9125994778),
	doll = licensed(9114123168),
	coins = licensed(9113849651, nil, nil, 0.7),
	purse = licensed(9113704271),
	whoosh = licensed(9120718279, 0.32, 1.3),
	swish = licensed(9126283592, nil, nil, 1.6),
	roar = licensed(9113987603, 0.4, 5),
	bell = licensed(9113421646),
	splash = builtin("impact_water.mp3", nil, 0.9),
}
local VOICES = 4

local Fx = {}

local output = Instance.new("AudioDeviceOutput")
output.Name = "GameAudio"
output.Parent = SoundService

local function wire(from: Instance, to: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance, link.TargetInstance = from, to
	link.Parent = from
end

local function bus(name: string, into: Instance): AudioFader
	local fader = Instance.new("AudioFader")
	fader.Name = name
	fader.Parent = output
	wire(fader, into)
	return fader
end

local effectsBus = bus("Effects", output)
local musicBus = bus("Music", output)

local function voice(asset: string, into: Instance): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Parent = into
	wire(player, into)
	return player
end

local voices: { [string]: { AudioPlayer } } = {}
local turn: { [string]: number } = {}
for name, clip in CLIPS do
	voices[name] = {}
	turn[name] = 0
	for _ = 1, VOICES do
		local made = voice(clip.asset, effectsBus)
		if clip.stop then
			made.PlaybackRegion = NumberRange.new(clip.from or 0, clip.stop)
		end
		table.insert(voices[name], made)
	end
end

function Fx.play(name: string, speed: number?, volume: number?): AudioPlayer
	local clip = CLIPS[name]
	turn[name] = turn[name] % VOICES + 1
	local player = voices[name][turn[name]]
	player.PlaybackSpeed = speed or 1
	player.Volume = math.clamp((volume or 0.6) * (clip.gain or 1), 0, 3)
	player.TimePosition = clip.from or 0
	player:Play()
	return player
end

function Fx.stop(player: AudioPlayer)
	local fade = TweenService:Create(player, TweenInfo.new(0.08), { Volume = 0 })
	fade.Completed:Once(function()
		if player.Volume == 0 then
			player:Stop()
		end
	end)
	fade:Play()
end

-- A short run of rising notes on a major scale. `step` lifts the whole run, so streaks climb.
local SCALE = { 1, 1.125, 1.25, 1.5, 1.667, 2, 2.25, 2.5, 3, 3.333, 4 }
function Fx.chime(step: number, notes: number, volume: number?)
	task.spawn(function()
		for index = 0, notes - 1 do
			Fx.play("note", SCALE[math.min(step + index, #SCALE)], volume or 0.8)
			task.wait(0.065)
		end
	end)
end

-- The snore -------------------------------------------------------------------------------------------------------------
-- A low, sleepy purr that swells and sinks. Everything goes through a low-pass filter, so there is no hiss or rasp,
-- and nothing starts or stops suddenly: you hear it 80 times a session, so it has to stay out of the way.
local velvet = Instance.new("AudioFilter")
velvet.Name = "Velvet"
velvet.FilterType = Enum.AudioFilterType.Lowpass24dB
velvet.Frequency = 300
velvet.Parent = output
wire(velvet, effectsBus)
local snoreBus = bus("Snore", velvet)
local purrs = { voice("rbxassetid://9120047000", snoreBus), voice("rbxassetid://9120047000", snoreBus) }
local sigh = voice("rbxassetid://9120718279", snoreBus)
local purrTurn = 1
for _, player in purrs do
	player.AutoLoad = true
	player.Volume = 0
end
sigh.AutoLoad = true
local PURR, SIGH = 0.085, 0.045 -- a murmur under the music, not a noise of its own

local function swell(player: AudioPlayer, volume: number, seconds: number)
	TweenService:Create(player, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Volume = volume }):Play()
end

-- Start of a breath in. `seconds` is how long until the peak, which is the moment to let go.
function Fx.inhale(seconds: number, loudness: number)
	purrTurn = purrTurn % #purrs + 1
	local player = purrs[purrTurn]
	player.PlaybackSpeed = math.clamp(2.5 / seconds, 0.6, 1.1)
	player.Volume = 0
	player.TimePosition = 0
	player:Play()
	swell(player, PURR * loudness, seconds * 0.8)
end

function Fx.exhale(loudness: number)
	swell(purrs[purrTurn], 0, 0.9)
	sigh.PlaybackSpeed, sigh.TimePosition, sigh.Volume = 0.42, 0.32, SIGH * loudness
	sigh:Play()
end

-- Music -----------------------------------------------------------------------------------------------------------------
-- Bouncy ukulele, whistling and handclaps: as cheerful as robbing somebody can be. They take turns, so no tune wears out.
local TUNES = {
	"rbxassetid://9039987814", -- All Good Things
	"rbxassetid://9039987815", -- Feeling Fresh
	"rbxassetid://9039987953", -- The Right Stuff
}
local CALM = 0.55
local tune = 1
local calm = voice(TUNES[tune], musicBus)
local drums = voice("rbxassetid://9043602056", musicBus)
local muffle = Instance.new("AudioFilter")
muffle.FilterType = Enum.AudioFilterType.Lowpass24dB
muffle.Frequency = 22000
for _, track in { calm, drums } do
	track.Looping = track == drums
	track.AutoLoad = true
	track.Volume = 0
end
calm:FindFirstChildOfClass("Wire"):Destroy()
muffle.Parent = musicBus
wire(calm, muffle)
wire(muffle, musicBus)

-- The next tune starts as the last one ends.
calm.Ended:Connect(function()
	tune = tune % #TUNES + 1
	calm.Asset = TUNES[tune]
	calm.TimePosition = 0
	calm:Play()
end)

local mood = ""
local function fade(track: AudioPlayer, volume: number, seconds: number)
	TweenService:Create(track, TweenInfo.new(seconds), { Volume = volume }):Play()
end

-- The happy tunes nearly all the time, thin and muffled while he comes round, drums once he is furious.
function Fx.music(phase: string)
	local want = phase
	if want == mood then
		return
	end
	local before = mood
	mood = want
	if want == "Furious" then
		calm.Volume = 0
		drums.TimePosition = 0
		drums.Volume = 0.75
		drums:Play()
	else
		fade(drums, 0, 2.5)
		if not calm.IsPlaying then
			calm:Play()
		end
		fade(calm, if want == "Stirring" then CALM * 0.7 else CALM, if before == "Furious" then 3 else 1)
		TweenService:Create(muffle, TweenInfo.new(1.2), { Frequency = if want == "Stirring" then 480 else 22000 }):Play()
	end
end

-- A little quicker while the clock is running
function Fx.hurry(on: boolean)
	local speed = if on then 1.1 else 1
	if calm.PlaybackSpeed ~= speed then
		calm.PlaybackSpeed = speed
	end
end

Options.onChange(function()
	effectsBus.Volume = Options.effects
	musicBus.Volume = Options.music
	snoreBus.Volume = Options.snore
end)

-- Camera ----------------------------------------------------------------------------------------------------------------
local BASE_FOV = 70
local trauma, punch, widen = 0, 0, 0

function Fx.shake(amount: number)
	trauma = math.min(1, math.max(trauma, amount))
end

-- A quick zoom: negative pulls in, positive kicks out.
function Fx.punch(amount: number)
	punch = amount
end

-- `rush` is 0 to 1: how fast the player is flying, which widens the view.
function Fx.update(dt: number, humanoid: Humanoid?, rush: number)
	trauma = math.max(0, trauma - dt * 1.1)
	punch *= math.exp(-dt * 7)
	widen += (rush - widen) * math.min(1, dt * 4)
	local calmDown = if Options.shake then 1 else 0.12
	if humanoid then
		local t, power = os.clock() * 22, trauma * trauma * 1.6 * calmDown
		humanoid.CameraOffset = Vector3.new(math.noise(t, 1), math.noise(t, 7), math.noise(t, 13)) * power
	end
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.FieldOfView = BASE_FOV + (punch + widen * 14) * calmDown
	end
end

return Fx
