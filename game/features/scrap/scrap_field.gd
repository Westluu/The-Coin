class_name ScrapField
extends Node3D
## All loose scrap (architecture 7.9). Until step 1.8 it only counts what bursts out.

signal burst_out(at: Vector3, metal: MetalDef, units: int)

var _units := 0


func burst(at: Vector3, metal: MetalDef, units: int) -> void:
	_units += units
	burst_out.emit(at, metal, units)


func total_units() -> int:
	return _units


func clear() -> void:
	_units = 0
