--!strict
-- The palette and the rarity ladder. Gold is only ever treasure or a reward, so the eye always finds it.

export type Rarity = { name: string, order: number, color: Color3, dark: Color3 }

local rgb = Color3.fromRGB

local Look = {}

Look.SKY = rgb(43, 42, 91)
Look.MOSS = rgb(111, 168, 75)
Look.MOSS_LIGHT = rgb(152, 208, 86)
Look.SKIN = rgb(217, 142, 95)
Look.GOLD = rgb(255, 200, 61)
Look.CORAL = rgb(255, 93, 93)
Look.CREAM = rgb(255, 244, 220)
Look.INK = rgb(26, 21, 44)
Look.PANEL = rgb(47, 40, 78)

-- Button colours
Look.GREEN = rgb(94, 214, 62)
Look.PURPLE = rgb(168, 92, 255)
Look.BLUE = rgb(66, 160, 255)
Look.ORANGE = rgb(255, 146, 51)
Look.GREY = rgb(142, 138, 168)

local function rarity(name: string, order: number, color: Color3, dark: Color3): Rarity
	return { name = name, order = order, color = color, dark = dark }
end

Look.RARITY = {
	Common = rarity("Common", 1, rgb(226, 230, 242), rgb(96, 100, 128)),
	Uncommon = rarity("Uncommon", 2, rgb(112, 232, 88), rgb(38, 124, 52)),
	Rare = rarity("Rare", 3, rgb(84, 190, 255), rgb(30, 92, 176)),
	Epic = rarity("Epic", 4, rgb(204, 122, 255), rgb(104, 44, 178)),
	Legendary = rarity("Legendary", 5, rgb(255, 178, 46), rgb(184, 88, 16)),
	Mythic = rarity("Mythic", 6, rgb(255, 98, 176), rgb(172, 28, 104)),
} :: { [string]: Rarity }

-- 1234 -> "1.23K", so numbers stay short enough to read on a phone.
function Look.short(value: number): string
	local suffixes = { "", "K", "M", "B", "T" }
	local index = 1
	while value >= 1000 and index < #suffixes do
		value /= 1000
		index += 1
	end
	if index == 1 then
		return tostring(math.floor(value + 0.5))
	end
	local text = if value >= 100 then string.format("%.0f", value) elseif value >= 10 then string.format("%.1f", value) else string.format("%.2f", value)
	if string.find(text, ".", 1, true) then
		text = (string.gsub(string.gsub(text, "0+$", ""), "%.$", ""))
	end
	return text .. suffixes[index]
end

return Look
