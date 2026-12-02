extends RefCounted

const ART = preload("res://addons/psx_toolkit/resources/genre_art.gd")
const RECENT := ["action_rpg", "vector_shmup", "roam_platformer", "stealth_shooter"]
const BONUS := "lost_echoes"
const NOTES := {
	"action_rpg": ["Final Broadcast", "Finish Keiko’s last shift at headquarters, then investigate the Glass Ward breach."],
	"vector_shmup": ["Copper Meridian", "Escort the convoy through side, overhead and chase views."],
	"roam_platformer": ["Bellwind Isle", "Glide between terraces and bring two wind bells back to the mill."],
	"stealth_shooter": ["Night Signal", "Slip past patrol drones and take the signal reel aboard the last tram."],
	"adventure": ["Mossbound Shrine", "Explore the courtyard, cross the moonwell and face the shrine warden."],
	"platformer": ["Fernway", "Cross the meadow, bounce off enemies and unlock routes on the stage map."],
	"run_and_gun": ["Copper Crossing", "Run, jump and fire through a branching series of stages."],
	"metroidvania": ["Moon Atrium", "Find abilities that open paths between the archive and laboratory."],
	"platformer_3d": ["Cloudbound Isles", "Follow the winding path through Windway Ruins and uncover a bonus stage."],
	"rpg_2d": ["Starwell Hamlet", "Take a three-member party from the hamlet into turn-based battles."],
	"rpg_3d": ["Starwell Hamlet", "Explore the hamlet in 3D and direct the party in a moving battle arena."],
	"survival_horror": ["The Silent Ward", "Search the ward for keys and fuses under the fixed cameras."],
	"action_3d": ["Beacon Plaza", "Power the relay, upgrade the buster and recover the ancient core."],
	"fps": ["Relay Outpost", "Explore the outpost in first person and open the way to the reactor."],
	"shmup": ["The Channel", "Fly through enemy waves, collect power-ups and challenge the stage boss."],
	"brawler": ["The Docks", "Work through the dockside crowds with close-range combos."],
	"dungeon": ["Sunken Vestibule", "Descend into the crypt with a blade, spells and a limited supply of stamina."],
	"tactics": ["Ashen Standard", "Position your squad on the crossing and use elevation to your advantage."],
	"rail_shooter_2d": ["Rail Route", "Track targets along a 2D route and chain hits for a higher score."],
	"rail_shooter_3d": ["Rail Route", "Travel a 3D camera path and pick targets out of incoming waves."],
	"rhythm": ["Neon Pulse", "Match taps and holds to the scrolling beat chart."],
	"lost_echoes": ["Lost Echoes", "Explore the Remembering Court as a swordswoman who can change the present."]
}

static func entries() -> Array[String]:
	var result: Array[String] = []
	result.assign(RECENT)
	for genre: String in PSXGameDefinition.GENRES:
		if not result.has(genre): result.append(genre)
	result.append(BONUS)
	return result

static func genre_title(id: String) -> String:
	if id == BONUS: return "Bonus prototype"
	return PSXGameDefinition.TITLES[PSXGameDefinition.GENRES.find(id)]

static func artwork(id: String) -> Texture2D:
	if id == BONUS: return preload("res://examples/demo_disc/lost-echoes.png")
	return ART.art(PSXGameDefinition.GENRES.find(id))

static func scene_path(id: String) -> String:
	if id == BONUS: return "res://lost_echoes/prototype/courtyard.tscn"
	if id == "action_rpg": return "res://examples/action_rpg/headquarters/vestibule.tscn"
	return "res://examples/%s/%s.tscn" % [id, PSXGameDefinition.EXAMPLE_ROOMS[id]]

static func save_profile(id: String) -> PSXSaveProfile:
	var folder := "res://lost_echoes/prototype/content" if id == BONUS else "res://examples/" + id
	return load(folder + "/save_profile.tres")
