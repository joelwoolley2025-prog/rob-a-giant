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

	Tree = prop(129205507259240, 99150508489242, Vector3.new(11.929, 13.877, 12), Vector3.new(0.92, 1.02, 0.62)),
	Mushrooms = prop(89967805800226, 102113421450586, Vector3.new(6, 5.657, 3.903), PLAIN),
	Tent = prop(101102672281221, 80348769434038, Vector3.new(15.692, 11.243, 16), Vector3.new(1.08, 1, 0.95)),
	Stall = prop(114331732739052, 76263967276876, Vector3.new(11.58, 7.349, 12), Vector3.new(1.08, 1, 0.92)),
}
props.Change = props.Coin

return props
