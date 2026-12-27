--!strict
-- Rare versions of ordinary loot. You can see which one it is before you touch it; nothing here is ever rolled for money.

export type Variant = {
	key: string,
	name: string,
	chance: number, -- when a spot refills
	pay: number,
	xp: number,
	tough: number, -- times
	fleas: number, -- extra ones
	color: Color3,
	tint: Vector3, -- multiplies the texture
}

local rgb = Color3.fromRGB

local list: { Variant } = {
	{ key = "Golden", name = "Golden", chance = 0.05, pay = 4, xp = 2, tough = 1.3, fleas = 0, color = rgb(255, 208, 64), tint = Vector3.new(1.9, 1.3, 0.35) },
	{ key = "Dreaming", name = "Dreaming", chance = 0.05, pay = 2, xp = 2, tough = 0.6, fleas = -1, color = rgb(150, 226, 255), tint = Vector3.new(0.75, 1.1, 1.75) },
	{ key = "Rainbow", name = "Rainbow", chance = 0.008, pay = 10, xp = 5, tough = 1.8, fleas = 1, color = rgb(255, 120, 214), tint = Vector3.new(1.7, 0.7, 1.5) },
	{ key = "Cursed", name = "Cursed", chance = 0.05, pay = 3, xp = 3, tough = 1.5, fleas = 2, color = rgb(196, 84, 255), tint = Vector3.new(0.75, 0.3, 1.25) },
}

local Variants = { list = list }

local byKey: { [string]: Variant } = {}
for _, variant in list do
	byKey[variant.key] = variant
end

function Variants.get(key: string?): Variant?
	return if key then byKey[key] else nil
end

-- `luck` multiplies every chance; some dreams are more generous than others.
function Variants.roll(random: Random, luck: number?): string?
	local at = random:NextNumber() / (luck or 1)
	for _, variant in list do
		at -= variant.chance
		if at < 0 then
			return variant.key
		end
	end
	return nil
end

return Variants
