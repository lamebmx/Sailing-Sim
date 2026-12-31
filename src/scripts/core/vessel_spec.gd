class_name VesselSpec
extends Resource

## Vessel Specification Resource for Sailing Sim.
## Fully parameterizes hull dimensions, rig dimensions, volumetric mass distributions,
## standing rigging stays, hydrodynamic lifting foils (keels/rudders), and deck hardware.

const FT_TO_M: float = 0.3048
const M_TO_FT: float = 3.28084
const LBS_TO_KG: float = 0.45359237
const KG_TO_LBS: float = 2.20462262
const LEAD_DENSITY_KG_M3: float = 11340.0
const SEAWATER_DENSITY_KG_M3: float = 1025.0

@export_group("Hull Identification & Dimensions")
@export var vessel_name: String = "Ericson 28+"
@export var designer: String = "Bruce King"
@export var loa_ft: float = 28.5
@export var lwl_ft: float = 24.17
@export var beam_ft: float = 10.5
@export var draft_ft: float = 4.8
@export var displacement_lbs: float = 7500.0
@export var ballast_lbs: float = 3000.0

@export_group("Rig Dimensions & Mast Step")
@export var i_ft: float = 33.5
@export var j_ft: float = 12.83
@export var p_ft: float = 34.75
@export var e_ft: float = 11.17
@export var is_deck_stepped: bool = true
@export var mast_step_type: String = "deck_stepped"
@export var mast_step_node: String = "MastStep_Main"
@export var mast_partners_node: String = "MastPartners_Main"

@export_group("Masts / Spars")
@export var masts: Array[MastSpec] = []

@export_group("Mass Volumes")
@export var mass_volumes: Array[MassVolume] = []

@export_group("Standing Rigging")
@export var standing_stays: Array[StandingStaySpec] = []

@export_group("Hydrodynamic Foils")
@export var hydro_foils: Array[HydroFoilSpec] = []

@export_group("Mounted Deck Hardware")
@export var mounted_hardware: Array[MountedHardwareSpec] = []


func _init() -> void:
	if mass_volumes.is_empty() and standing_stays.is_empty() and hydro_foils.is_empty() and masts.is_empty():
		populate_ericson_28_defaults()


## Fills this resource with authentic Ericson 28+ factory defaults
func populate_ericson_28_defaults() -> void:
	vessel_name = "Ericson 28+"
	designer = "Bruce King"
	loa_ft = 28.5
	lwl_ft = 24.17
	beam_ft = 10.5
	draft_ft = 4.8
	displacement_lbs = 7500.0
	ballast_lbs = 3000.0

	i_ft = 33.5
	j_ft = 12.83
	p_ft = 34.75
	e_ft = 11.17
	is_deck_stepped = true
	mast_step_type = "deck_stepped"
	mast_step_node = "MastStep_Main"
	mast_partners_node = "MastPartners_Main"

	# --- 0. Masts / Spars ---
	masts.clear()
	masts.append(MastSpec.new(
		"main",
		"MastStep_Main",
		"MastPartners_Main",
		false,
		33.5,
		12.83,
		34.75,
		11.17,
		1.0
	))

		# --- 1. Volumetric Mass Volumes (Godot: -Z = Forward/Bow, +Z = Aft/Stern) ---
	mass_volumes.clear()

	# 3,000 lb lead ballast in upper/mid fin keel:
	var ballast_volume: MassVolume = MassVolume.new(
		"Mass_BallastLead",
		Vector3(0.25, 0.60, 0.80),
		Vector3(0.0, -0.75, -0.15),
		LEAD_DENSITY_KG_M3,
		1360.78,
		false,
		1.0,
		"3000lb internal lead ballast casting located in upper/mid fin keel"
	)
	mass_volumes.append(ballast_volume)

	# GRP Hull and deck structure (~3400 lbs / 1542.2 kg)
	var hull_volume: MassVolume = MassVolume.new(
		"Mass_HullDeck_GRP",
		Vector3(2.80, 1.20, 7.50),
		Vector3(0.0, 0.10, 0.0),
		1600.0,
		1542.20,
		false,
		1.0,
		"Molded fiberglass reinforced plastic hull and deck structure"
	)
	mass_volumes.append(hull_volume)

	# Inboard Universal diesel engine (~310 lbs / 140.6 kg)
	var engine_volume: MassVolume = MassVolume.new(
		"Mass_Engine_Diesel",
		Vector3(0.50, 0.50, 0.60),
		Vector3(0.0, -0.20, 1.10),
		2400.0,
		140.60,
		false,
		1.0,
		"Inboard marine diesel engine and transmission"
	)
	mass_volumes.append(engine_volume)

	# Dynamic fuel tank (~15 gal diesel / ~100 lbs / 45.4 kg)
	var fuel_volume: MassVolume = MassVolume.new(
		"Mass_FuelTank",
		Vector3(0.40, 0.30, 0.50),
		Vector3(0.0, -0.30, 1.60),
		850.0,
		45.40,
		true,
		1.0,
		"15 gallon diesel tank under cockpit sole"
	)
	mass_volumes.append(fuel_volume)

	# Dynamic fresh water tank (~20 gal / ~166 lbs / 75.3 kg)
	var water_volume: MassVolume = MassVolume.new(
		"Mass_WaterTank",
		Vector3(0.50, 0.30, 0.60),
		Vector3(0.0, -0.25, -1.50),
		1000.0,
		75.30,
		true,
		1.0,
		"20 gallon freshwater bladder under V-berth"
	)
	mass_volumes.append(water_volume)

	# Dynamic dual battery bank (~120 lbs / 54.4 kg)
	var battery_volume: MassVolume = MassVolume.new(
		"Mass_BatteryBank",
		Vector3(0.35, 0.30, 0.40),
		Vector3(0.35, -0.20, 0.80),
		2200.0,
		54.40,
		true,
		1.0,
		"Two Group 27 deep cycle marine house batteries"
	)
	mass_volumes.append(battery_volume)

	# Rigging, mast, boom and spars aloft (~164 lbs / 74.4 kg)
	var rig_volume: MassVolume = MassVolume.new(
		"Mass_Rigging_Spars",
		Vector3(0.20, 6.00, 0.20),
		Vector3(0.0, 3.50, -0.40),
		2700.0,
		74.40,
		false,
		1.0,
		"Extruded aluminum mast, boom, and stainless standing rigging aloft"
	)
	mass_volumes.append(rig_volume)


	# --- 2. Standing Rigging Stays ---
	standing_stays.clear()

	standing_stays.append(StandingStaySpec.new(
		"forestay",
		"Chainplate_Stemhead",
		"RigNode_Masthead",
		1.8e6,
		750.0,
		7000.0,
		1.0
	))
	standing_stays.append(StandingStaySpec.new(
		"backstay",
		"Chainplate_Stern",
		"RigNode_Masthead",
		1.8e6,
		600.0,
		7000.0,
		1.0
	))
	standing_stays.append(StandingStaySpec.new(
		"upper_shroud_port",
		"Chainplate_Port_Upper",
		"RigNode_Masthead",
		1.5e6,
		650.0,
		6000.0,
		1.0
	))
	standing_stays.append(StandingStaySpec.new(
		"upper_shroud_starboard",
		"Chainplate_Starboard_Upper",
		"RigNode_Masthead",
		1.5e6,
		650.0,
		6000.0,
		1.0
	))
	standing_stays.append(StandingStaySpec.new(
		"lower_shroud_port",
		"Chainplate_Port_Lower",
		"RigNode_Spreader_Port",
		1.4e6,
		500.0,
		5500.0,
		1.0
	))
	standing_stays.append(StandingStaySpec.new(
		"lower_shroud_starboard",
		"Chainplate_Starboard_Lower",
		"RigNode_Spreader_Starboard",
		1.4e6,
		500.0,
		5500.0,
		1.0
	))

	# --- 3. Hydrodynamic Foils (Keels & Rudders) ---
	hydro_foils.clear()

	hydro_foils.append(HydroFoilSpec.new(
		"keel_fin",
		"keel",
		"naca_63",
		"",
		1.45,
		0.95,
		1.25,
		18.0,
		Vector3(0.0, -0.40, 0.60),
		0.0,
		0.0,
		15.0,
		1.0,
		0.0,
		0.0,
		"Ericson 28+ lead-ballasted NACA 63 laminar series fin keel"
	))

	hydro_foils.append(HydroFoilSpec.new(
		"rudder_spade",
		"rudder",
		"naca_0012",
		"Pivot_Rudder_Main",
		0.42,
		0.28,
		1.05,
		12.0,
		Vector3(0.0, -0.25, -3.20),
		0.0,
		35.0,
		14.0,
		1.0,
		0.0,
		0.0,
		"Balanced spade semi-elliptical rudder mounted on stainless stock"
	))

	# --- 4. Mounted Hardware Entries ---
	mounted_hardware.clear()

	mounted_hardware.append(MountedHardwareSpec.new(
		"t_track_genoa_port",
		"DeckZone_SideDeck_Port",
		Vector3(-1.35, 0.45, 0.20),
		Vector3.ZERO,
		"t_track",
		3500.0,
		true,
		true,
		2.0
	))
	mounted_hardware.append(MountedHardwareSpec.new(
		"t_track_genoa_starboard",
		"DeckZone_SideDeck_Starboard",
		Vector3(1.35, 0.45, 0.20),
		Vector3.ZERO,
		"t_track",
		3500.0,
		true,
		true,
		2.0
	))
	mounted_hardware.append(MountedHardwareSpec.new(
		"traveler_main",
		"DeckZone_CockpitBridge",
		Vector3(0.0, 0.45, -1.20),
		Vector3.ZERO,
		"t_track",
		4000.0,
		true,
		true,
		1.2
	))


## Computes total mass, center of mass, and inertia tensor using the parallel axis theorem
func compute_mass_properties() -> Dictionary:
	var total_mass: float = 0.0
	var weighted_com: Vector3 = Vector3.ZERO

	for mv: MassVolume in mass_volumes:
		if mv == null:
			continue
		var m: float = mv.get_mass()
		total_mass += m
		weighted_com += mv.get_center_of_mass() * m

	var center_of_mass: Vector3 = Vector3.ZERO
	if total_mass > 0.0:
		center_of_mass = weighted_com / total_mass

	# Apply Parallel Axis Theorem for principal moments:
	var i_xx: float = 0.0
	var i_yy: float = 0.0
	var i_zz: float = 0.0

	for mv: MassVolume in mass_volumes:
		if mv == null:
			continue
		var m: float = mv.get_mass()
		var local_i: Vector3 = mv.get_inertia_local()
		var offset: Vector3 = mv.get_center_of_mass() - center_of_mass

		i_xx += local_i.x + m * (offset.y * offset.y + offset.z * offset.z)
		i_yy += local_i.y + m * (offset.x * offset.x + offset.z * offset.z)
		i_zz += local_i.z + m * (offset.x * offset.x + offset.y * offset.y)

	var inertia_diag: Vector3 = Vector3(i_xx, i_yy, i_zz)
	var inertia_tensor: Basis = Basis(
		Vector3(i_xx, 0.0, 0.0),
		Vector3(0.0, i_yy, 0.0),
		Vector3(0.0, 0.0, i_zz)
	)

	return {
		"total_mass": total_mass,
		"center_of_mass": center_of_mass,
		"inertia": inertia_diag,
		"inertia_tensor": inertia_tensor
	}


func get_loa_m() -> float:
	return loa_ft * FT_TO_M


func get_lwl_m() -> float:
	return lwl_ft * FT_TO_M


func get_beam_m() -> float:
	return beam_ft * FT_TO_M


func get_draft_m() -> float:
	return draft_ft * FT_TO_M


func get_displacement_kg() -> float:
	return displacement_lbs * LBS_TO_KG


func get_ballast_kg() -> float:
	return ballast_lbs * LBS_TO_KG


func get_i_m() -> float:
	return i_ft * FT_TO_M


func get_j_m() -> float:
	return j_ft * FT_TO_M


func get_p_m() -> float:
	return p_ft * FT_TO_M


func get_e_m() -> float:
	return e_ft * FT_TO_M
