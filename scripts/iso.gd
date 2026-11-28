class_name Iso
extends RefCounted
## Isometric grid helpers (diamond tiles).

const TILE_W := 64.0
const TILE_H := 32.0

static func grid_to_world(gx: float, gy: float) -> Vector2:
	return Vector2((gx - gy) * TILE_W * 0.5, (gx + gy) * TILE_H * 0.5)

static func world_to_grid(pos: Vector2) -> Vector2i:
	var gx := (pos.x / (TILE_W * 0.5) + pos.y / (TILE_H * 0.5)) * 0.5
	var gy := (pos.y / (TILE_H * 0.5) - pos.x / (TILE_W * 0.5)) * 0.5
	return Vector2i(roundi(gx), roundi(gy))

static func footprint_center(gx: int, gy: int, w: int, h: int) -> Vector2:
	return grid_to_world(gx + (w - 1) * 0.5, gy + (h - 1) * 0.5)

static func diamond_points(half_w: float = TILE_W * 0.5, half_h: float = TILE_H * 0.5) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, -half_h),
		Vector2(half_w, 0),
		Vector2(0, half_h),
		Vector2(-half_w, 0),
	])
