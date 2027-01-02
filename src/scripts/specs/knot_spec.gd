class_name KnotSpec
extends Resource

## Research-Backed Extensible Maritime Knot Specification Library.
## Models mechanics, retention efficiency, jamming thresholds, and physical behaviors for knots.

@export var knot_name: String = "Figure-8 Stopper"
@export_enum("loop", "stopper", "hitch", "bend", "slide_and_grip", "custom") var category: String = "stopper"
@export var extensible_tags: Array[String] = []

@export_range(0.0, 1.0) var breaking_strength_retention: float = 0.80 # e.g. 80% strength remaining
@export var jams_permanently_under_heavy_load: bool = false
@export var jam_load_threshold_n: float = 5000.0 # Load threshold where knot welds/jams

@export_enum("holds_dressed", "slips_when_slack", "capsizes") var slack_behavior: String = "holds_dressed"
@export_enum("fixed", "directional_grip", "bidirectional_friction") var slide_behavior: String = "fixed"
@export var releasable_under_load: bool = true


static func get_preset(name: String) -> KnotSpec:
	var spec = KnotSpec.new()
	match name.to_lower():
		"figure-8":
			spec.knot_name = "Figure-8 Stopper"
			spec.category = "stopper"
			spec.breaking_strength_retention = 0.85
			spec.jams_permanently_under_heavy_load = false
			spec.slack_behavior = "holds_dressed"
			spec.slide_behavior = "fixed"
			spec.releasable_under_load = true
		"bowline":
			spec.knot_name = "Bowline"
			spec.category = "loop"
			spec.breaking_strength_retention = 0.75
			spec.jams_permanently_under_heavy_load = false
			spec.slack_behavior = "slips_when_slack"
			spec.slide_behavior = "fixed"
			spec.releasable_under_load = true
		"cleat hitch":
			spec.knot_name = "Cleat Hitch"
			spec.category = "hitch"
			spec.breaking_strength_retention = 0.80
			spec.jams_permanently_under_heavy_load = false
			spec.slack_behavior = "slips_when_slack"
			spec.slide_behavior = "fixed"
			spec.releasable_under_load = true
		"clove hitch":
			spec.knot_name = "Clove Hitch"
			spec.category = "hitch"
			spec.breaking_strength_retention = 0.60
			spec.jams_permanently_under_heavy_load = true
			spec.jam_load_threshold_n = 3000.0
			spec.slack_behavior = "slips_when_slack"
			spec.slide_behavior = "fixed"
			spec.releasable_under_load = false
		"sheet bend":
			spec.knot_name = "Sheet Bend"
			spec.category = "bend"
			spec.breaking_strength_retention = 0.50
			spec.jams_permanently_under_heavy_load = false
			spec.slack_behavior = "slips_when_slack"
			spec.slide_behavior = "fixed"
			spec.releasable_under_load = true
		"prusik":
			spec.knot_name = "Prusik"
			spec.category = "slide_and_grip"
			spec.breaking_strength_retention = 0.70
			spec.jams_permanently_under_heavy_load = false
			spec.slack_behavior = "holds_dressed"
			spec.slide_behavior = "directional_grip"
			spec.releasable_under_load = true
		_:
			spec.knot_name = name
			spec.category = "stopper"
	return spec
