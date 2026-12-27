--!strict
-- Body language for R15 characters: carrying, bonking, climbing, gliding and flailing.
-- Written straight onto the joints after the normal animations have run, so running legs still run under a heavy load.

local Players = game:GetService("Players")

type Joints = { [string]: AnimationConstraint }
type Rig = { character: Model, joints: Joints, weight: number, mode: string, stride: number, last: Vector3 }

local Poses = {}

local rigs: { [Player]: Rig } = {}

local function rigOf(player: Player): Rig?
	local character = player.Character
	local rig = rigs[player]
	if not character then
		return nil
	end
	if rig and rig.character == character then
		return rig
	end
	local joints: Joints = {}
	for _, item in character:GetDescendants() do
		if item:IsA("AnimationConstraint") then
			joints[item.Name] = item
		end
	end
	if not joints.RightShoulder or not joints.LeftShoulder then
		return nil -- still loading
	end
	local made: Rig = { character = character, joints = joints, weight = 0, mode = "", stride = 0, last = Vector3.zero }
	rigs[player] = made
	return made
end

local function a(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(x, y or 0, z or 0)
end

-- Joint angles for one moment of a move. Arms and legs that a move leaves out keep their normal animation.
local function poseFor(mode: string, t: number, stride: number): { [string]: CFrame }
	if mode == "Carry" then
		local sag = math.sin(t * 9) * 0.05
		return {
			RightShoulder = a(2.95 + sag, 0, 0.12), LeftShoulder = a(2.95 - sag, 0, -0.12),
			RightElbow = a(0.22), LeftElbow = a(0.22), Neck = a(-0.12),
		}
	elseif mode == "Strike" then
		-- Flying at it like a caped hero, bonker drawn right back
		return {
			RightShoulder = a(3.3, 0, 0.35), RightElbow = a(0.9), LeftShoulder = a(1.5, 0, -0.5), LeftElbow = a(0.2),
			Waist = a(-0.5, 0.35), Neck = a(0.35), RightHip = a(-0.7), LeftHip = a(-0.35), RightKnee = a(-0.9), LeftKnee = a(-0.5),
		}
	elseif mode == "Dodge" then
		-- Tucked into a ball
		return {
			Waist = a(-1), Neck = a(-0.6), RightShoulder = a(1.5, 0, -0.3), LeftShoulder = a(1.5, 0, 0.3), RightElbow = a(1.6), LeftElbow = a(1.6),
			RightHip = a(1.9), LeftHip = a(1.9), RightKnee = a(-2.1), LeftKnee = a(-2.1),
		}
	elseif mode == "Climb" then
		local s = math.sin(stride)
		return {
			RightShoulder = a(2.3 + s * 0.6, 0, 0.25), LeftShoulder = a(2.3 - s * 0.6, 0, -0.25),
			RightElbow = a(0.5 - s * 0.35), LeftElbow = a(0.5 + s * 0.35),
			RightHip = a(0.95 - s * 0.6, 0, 0.2), LeftHip = a(0.95 + s * 0.6, 0, -0.2),
			RightKnee = a(-1.25 + s * 0.45), LeftKnee = a(-1.25 - s * 0.45),
			Waist = a(0, 0, s * 0.1), Neck = a(0.35),
		}
	elseif mode == "Glide" then
		local sway = math.sin(t * 2.6) * 0.12
		return {
			RightShoulder = a(2.9, 0, 0.32), LeftShoulder = a(2.9, 0, -0.32), RightElbow = a(0.1), LeftElbow = a(0.1),
			RightHip = a(-0.45 + sway), LeftHip = a(-0.3 - sway), RightKnee = a(-0.5 - sway), LeftKnee = a(-0.35 + sway),
			Waist = a(-0.16), Neck = a(0.2),
		}
	elseif mode == "Down" or mode == "Thrown" then
		return {
			RightShoulder = a(2 + math.sin(t * 17) * 1.1, 0, 0.5), LeftShoulder = a(2 + math.sin(t * 15 + 2) * 1.1, 0, -0.5),
			RightElbow = a(0.6 + math.sin(t * 19) * 0.5), LeftElbow = a(0.6 + math.sin(t * 21) * 0.5),
			RightHip = a(math.sin(t * 16) * 0.9), LeftHip = a(math.sin(t * 16 + 2.4) * 0.9),
			RightKnee = a(-0.8 + math.sin(t * 18) * 0.6), LeftKnee = a(-0.8 + math.sin(t * 14) * 0.6),
			Neck = a(math.sin(t * 12) * 0.3, 0, math.sin(t * 9) * 0.3),
		}
	end
	return {}
end

-- Call in PreSimulation. `mode` is what to act out, or "" for nothing. `swing` runs from 1 to 0 as a bonk comes through.
function Poses.step(player: Player, mode: string, dt: number, swing: number)
	local rig = rigOf(player)
	if not rig then
		return
	end
	if swing > 0 then
		-- Over the top and down in front, twisting into it. This goes on over whatever else the body is doing.
		local arc = 3.4 - 3 * (1 - swing) ^ 0.6
		rig.joints.RightShoulder.Transform = a(arc, 0, -0.15)
		if rig.joints.RightElbow then
			rig.joints.RightElbow.Transform = a(0.25 + 0.7 * swing)
		end
		if rig.joints.Waist and mode ~= "Carry" then
			rig.joints.Waist.Transform = a(-0.35 * (1 - swing), 0.5 * swing - 0.25)
		end
	elseif mode == "" then
		-- Shouldering the bonker as you run
		rig.joints.RightShoulder.Transform = rig.joints.RightShoulder.Transform:Lerp(a(0.75, 0, 0.12), 0.75)
		if rig.joints.RightElbow then
			rig.joints.RightElbow.Transform = a(1.75)
		end
	end
	if mode ~= "" and mode ~= rig.mode then
		rig.mode = mode
		rig.weight = math.min(rig.weight, 0.4)
	end
	rig.weight = math.clamp(rig.weight + (if mode ~= "" then dt * 9 else -dt * 7), 0, 1)
	if rig.weight <= 0 then
		rig.mode = ""
		return
	end
	local root = rig.character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local moved = (root.Position - rig.last).Magnitude
		rig.last = root.Position
		if moved < 4 then
			rig.stride += moved * 1.5
		end
	end
	local ease = rig.weight * rig.weight * (3 - 2 * rig.weight)
	for name, angle in poseFor(rig.mode, os.clock(), rig.stride) do
		local joint = rig.joints[name]
		if joint and not (swing > 0 and (name == "RightShoulder" or name == "RightElbow")) then
			joint.Transform = joint.Transform:Lerp(angle, ease)
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	rigs[player] = nil
end)

return Poses
