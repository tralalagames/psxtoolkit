@tool
extends RefCounted

const ART := "res://addons/psx_toolkit/editor/art/"
static var _atlas: Texture2D
const EXTRA_CARDS := {"action_rpg": "action-rpg.png", "vector_shmup": "vector-shmup.png", "roam_platformer": "roam-platformer.png", "stealth_shooter": "stealth-shooter.png"}

static func art(index: int) -> AtlasTexture:
	if index >= 0 and index < PSXGameDefinition.GENRES.size() and EXTRA_CARDS.has(PSXGameDefinition.GENRES[index]):
		var card := AtlasTexture.new()
		card.atlas = load(ART + EXTRA_CARDS[PSXGameDefinition.GENRES[index]])
		card.region = Rect2(Vector2.ZERO, card.atlas.get_size())
		return card
	if _atlas == null: _atlas = load(ART + "genre-atlas.png")
	var texture := AtlasTexture.new()
	texture.atlas = _atlas
	var cell := _atlas.get_size() / Vector2(4, 5)
	var atlas_index := 17 if index < 0 else index
	texture.region = Rect2(Vector2(atlas_index % 4, floori(atlas_index / 4.0)) * cell, cell)
	texture.filter_clip = true
	return texture
