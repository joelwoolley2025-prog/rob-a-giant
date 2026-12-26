--!strict
-- Placeholder sound and camera shake, built on the Audio API so M2 only has to swap the assets.

local SoundService = game:GetService("SoundService")

local SOUNDS: { [string]: string } = {
	tick = "rbxasset://sounds/volume_slider.ogg",
	boom = "rbxasset://sounds/impact_explosion_03.mp3",
	land = "rbxasset://sounds/action_jump_land.mp3",
	pop = "rbxasset://sounds/action_jump.mp3",
	squeak = "rbxasset://sounds/oof.ogg",
	ouch = "rbxasset://sounds/ouch.ogg",
	wind = "rbxasset://sounds/action_falling.ogg",
}
local VOICES = 4

local Fx = {}

local output = Instance.new("AudioDeviceOutput")
output.Name = "EffectsOut"
output.Parent = SoundService

local function voice(asset: string): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Parent = output
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	return player
end

local voices: { [string]: { AudioPlayer } } = {}
local turn: { [string]: number } = {}
for name, asset in SOUNDS do
	voices[name] = {}
	turn[name] = 0
	for _ = 1, VOICES do
		table.insert(voices[name], voice(asset))
	end
end

function Fx.play(name: string, speed: number?, volume: number?)
	turn[name] = turn[name] % VOICES + 1
	local player = voices[name][turn[name]]
	player.PlaybackSpeed = speed or 1
	player.Volume = volume or 0.6
	player.TimePosition = 0
	player:Play()
end

-- A short run of rising notes. `step` lifts the whole run, so streaks climb the scale.
local SCALE = { 1, 1.125, 1.25, 1.5, 1.667, 2, 2.25, 2.5, 3 }
function Fx.chime(step: number, notes: number)
	task.spawn(function()
		for index = 0, notes - 1 do
			Fx.play("tick", 1.4 * SCALE[math.min(step + index, #SCALE)], 0.9)
			task.wait(0.07)
		end
	end)
end

-- The snore: one looping breath whose pitch and loudness follow the giant's chest.
local breath = voice(SOUNDS.wind)
breath.Looping = true
breath.Volume = 0
breath.AutoLoad = true
function Fx.snore(lift: number, rising: boolean, loudness: number)
	if not breath.IsPlaying and breath.IsReady then
		breath:Play()
	end
	breath.PlaybackSpeed = if rising then 0.32 + 0.3 * lift else 0.5 - 0.2 * (1 - lift)
	breath.Volume = loudness * (if rising then 0.15 + 0.85 * lift else 0.35 * lift)
end

local trauma = 0
function Fx.shake(amount: number)
	trauma = math.min(1, math.max(trauma, amount))
end

function Fx.update(dt: number, humanoid: Humanoid?)
	trauma = math.max(0, trauma - dt * 1.1)
	if humanoid then
		local t, power = os.clock() * 22, trauma * trauma * 1.6
		humanoid.CameraOffset = Vector3.new(math.noise(t, 1), math.noise(t, 7), math.noise(t, 13)) * power
	end
end

return Fx
