--!strict
-- Meshes made for this game with Studio's own generator. `native` is the size the mesh was exported at.
-- `tint` multiplies the painted texture: the generator paints gold as cream, so gold pieces are pushed warmer.

export type PropDef = { mesh: number, texture: number, native: Vector3, tint: Vector3, flat: boolean? }

local GOLD = Vector3.new(1.25, 0.95, 0.42)
local RICH = Vector3.new(1.12, 1, 0.72)
local PLAIN = Vector3.new(1, 1, 1)

local function prop(mesh: number, texture: number, native: Vector3, tint: Vector3, flat: boolean?): PropDef
	return { mesh = mesh, texture = texture, native = native, tint = tint, flat = flat }
end

-- `flat` pieces were modelled standing up and are laid on their back, so they face away from whatever they sit on.
local props: { [string]: PropDef } = {
	Coin = prop(138161220773900, 92777526391678, Vector3.new(1.998, 2, 0.766), GOLD, true),
	Thimble = prop(77602071774448, 134266241826869, Vector3.new(4, 2.855, 3.999), PLAIN),
	Signet = prop(99549040642051, 107381649352714, Vector3.new(7.133, 8.785, 6), Vector3.new(1.25, 0.86, 0.45)),
	Buckle = prop(95685769493307, 101621733564363, Vector3.new(7.602, 9, 2.917), GOLD, true),
	Pouch = prop(130265408136157, 137744699215306, Vector3.new(6, 6.399, 5.887), Vector3.new(1.15, 1, 0.95)),
	Watch = prop(128795346064519, 87647110875687, Vector3.new(3.119, 4, 4.033), GOLD, true),
	BeltBuckle = prop(120251472097494, 73641168093277, Vector3.new(6.303, 4.814, 4), Vector3.new(1.2, 1, 0.45), true),
	Bead = prop(108503377518851, 76214768855646, Vector3.new(4.444, 5, 4.492), RICH),
	Comb = prop(116631864752629, 138350838275944, Vector3.new(6.952, 8, 2.066), GOLD, true),
	Brooch = prop(106605471963587, 87203716152202, Vector3.new(7.696, 7.799, 3), GOLD, true),
	Earring = prop(112874936913159, 85779283703361, Vector3.new(7.797, 12, 2.597), Vector3.new(1.2, 0.98, 0.5), true),
	Gem = prop(119041401932405, 75276888370234, Vector3.new(9, 8.881, 6.048), Vector3.new(1.15, 0.85, 0.95)),
	Jewel = prop(124833131302309, 119660513220176, Vector3.new(14, 10.581, 13.94), Vector3.new(1.22, 0.9, 0.62)),
	Sapphire = prop(119041401932405, 0, Vector3.new(9, 8.881, 6.048), Vector3.new(0.16, 0.5, 1.35)), -- the ruby's shape, unpainted

	Button = prop(127479028828439, 133893004423436, Vector3.new(2.002, 0.502, 2), Vector3.new(1.3, 0.42, 0.42)),
	Marble = prop(110701360830250, 78531998778319, Vector3.new(5.987, 6, 5.981), Vector3.new(0.82, 1, 1.25)),
	Sock = prop(75998955860032, 129403764634783, Vector3.new(1.773, 3.957, 4), PLAIN),
	Domino = prop(78698685081780, 123132361459299, Vector3.new(3.376, 5.645, 2), PLAIN, true),
	Boat = prop(107708354117665, 92473647369078, Vector3.new(8.707, 10.54, 6), PLAIN),
	Keys = prop(75963745338991, 112828621274784, Vector3.new(9.953, 10.481, 3), Vector3.new(1.2, 0.98, 0.6), true),
	Canteen = prop(108226842337485, 93024016174617, Vector3.new(7.894, 8.644, 5), Vector3.new(1.05, 0.72, 0.55), true),
	Spyglass = prop(138795080081158, 80087564782261, Vector3.new(1.955, 1.965, 5), Vector3.new(1.15, 0.95, 0.7)),
	Toffee = prop(101286843207570, 84791983739188, Vector3.new(1.92, 1.963, 6), Vector3.new(1.15, 0.8, 0.95)),
	Compass = prop(91365750997800, 71728195895819, Vector3.new(5.148, 2.305, 4), Vector3.new(1.2, 0.95, 0.5)),
	MusicBox = prop(76721234658595, 106265838332038, Vector3.new(5.82, 8, 7.806), Vector3.new(1.12, 0.88, 0.78)),
	Nest = prop(135551935337670, 84235924990371, Vector3.new(6.635, 6, 4.381), Vector3.new(1.1, 1, 0.9), true),
	Fork = prop(78611202178444, 131284868145034, Vector3.new(2.55, 8.801, 2), Vector3.new(1.1, 0.85, 0.85), true),
	Drumstick = prop(131399924016600, 135621397817355, Vector3.new(6, 6.594, 5.72), Vector3.new(1.12, 0.74, 0.46)),
	Harmonica = prop(105535381550642, 109513901474965, Vector3.new(5.4, 3.012, 4), Vector3.new(1.15, 0.72, 0.72)),
	Candle = prop(130415749537555, 135274882696838, Vector3.new(6.959, 9.379, 7), RICH),
	Tooth = prop(118312292692126, 88961756641249, Vector3.new(7.031, 8.062, 7), Vector3.new(1.35, 0.98, 0.32)),
	Glasses = prop(72002164039019, 113608366069028, Vector3.new(10.142, 4.584, 8), PLAIN, true),
	Sceptre = prop(129592006732332, 113504544134380, Vector3.new(6, 11.999, 3.692), GOLD, true),
	Goblet = prop(102525939956619, 105229345986322, Vector3.new(9, 9.788, 8.941), Vector3.new(1.25, 0.92, 0.5)),

	-- Shapes we already have, in other materials. Unpainted ones take their whole colour from the tint.
	Pearl = prop(110701360830250, 0, Vector3.new(5.987, 6, 5.981), Vector3.new(1.05, 0.94, 1)),
	Florin = prop(138161220773900, 92777526391678, Vector3.new(1.998, 2, 0.766), Vector3.new(0.82, 0.95, 1.2), true),
	Topaz = prop(119041401932405, 0, Vector3.new(9, 8.881, 6.048), Vector3.new(1.35, 0.62, 0.08)),
	Emerald = prop(119041401932405, 0, Vector3.new(9, 8.881, 6.048), Vector3.new(0.1, 0.95, 0.4)),
	Amethyst = prop(119041401932405, 0, Vector3.new(9, 8.881, 6.048), Vector3.new(0.66, 0.24, 1.25)),
	MoonRing = prop(99549040642051, 107381649352714, Vector3.new(7.133, 8.785, 6), Vector3.new(0.78, 0.98, 1.4)),
	SilverGoblet = prop(102525939956619, 105229345986322, Vector3.new(9, 9.788, 8.941), Vector3.new(0.86, 0.96, 1.2)),

	Flea = prop(109247015719773, 75626149355779, Vector3.new(3.788, 5, 3.977), PLAIN),
	Padlock = prop(104736630191817, 122538931533252, Vector3.new(7.057, 10, 3.556), GOLD),

	Tree = prop(129205507259240, 99150508489242, Vector3.new(11.929, 13.877, 12), Vector3.new(0.92, 1.02, 0.62)),
	Mushrooms = prop(89967805800226, 102113421450586, Vector3.new(6, 5.657, 3.903), PLAIN),
	Tent = prop(101102672281221, 80348769434038, Vector3.new(15.692, 11.243, 16), Vector3.new(1.08, 1, 0.95)),
	Stall = prop(114331732739052, 76263967276876, Vector3.new(11.58, 7.349, 12), Vector3.new(1.08, 1, 0.92)),
}
props.Change = props.Coin

return props
