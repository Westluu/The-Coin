class_name ScrapLot
extends RefCounted
## Some units of one metal, off the floor: what the conveyor carries and the hopper takes.

var metal: MetalDef
var units := 0


static func of(metal_: MetalDef, units_: int) -> ScrapLot:
	var lot := ScrapLot.new()
	lot.metal = metal_
	lot.units = units_
	return lot
