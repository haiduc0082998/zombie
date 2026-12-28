class_name Sleep
extends RefCounted
## Ngủ trên giường: thời gian trôi nhanh từng giờ, cơ thể, đồng hồ, lửa, máy phát và người trong căn cứ trôi theo.
## Có chuyện thì tỉnh giữa chừng.

## Node nào phải tính thời gian bị bỏ qua thì vào nhóm này và viết `pass_time(seconds)`.
const TIME_GROUP := "time_passers"
const MAX_HOURS := 10
## Còn tỉnh hơn mức này thì chưa ngủ được.
const AWAKE := 85.0
const CHASE_DISTANCE := 35.0
const SEARCH_DISTANCE := 15.0
const MACHINE_DISTANCE := 120.0
const TOO_HURT := 25.0
const EMPTY := 5.0


## Vì sao chưa ngủ được; chuỗi rỗng = ngủ được.
static func refusal(player: Player, bed: Node3D) -> String:
	var stats := player.stats
	var clock: WorldClock = player.get_tree().get_first_node_in_group(WorldClock.GROUP)
	if clock == null:
		return "Chỗ này không ngủ được"
	for member in Community.members(player.get_tree()):
		if member.bed == bed:
			return "Đây là giường của %s" % member.display_name
	if clock.is_blood_moon():
		return "Đêm trăng máu, không thể ngủ"
	if is_threatened(player):
		return "Có kẻ địch gần đây, không ngủ được"
	if stats.is_bleeding() or stats.is_poisoned():
		return "Phải cầm máu, giải độc trước đã"
	if stats.is_shivering():
		return "Lạnh quá, sưởi ấm đã rồi ngủ"
	if stats.thirst <= EMPTY * 2.0 or stats.hunger <= EMPTY * 2.0:
		return "Đói khát quá, không ngủ được"
	if stats.rest.value > AWAKE:
		return "Bạn chưa buồn ngủ"
	return ""


static func start(player: Player, bed: Node3D) -> void:
	var problem := refusal(player, bed)
	if problem:
		player.notified.emit(problem)
		return
	player.sleep_behind_fade(func() -> void: player.notified.emit(run(player)))


## Ngủ tới khi tỉnh hẳn hoặc có chuyện. Trả về câu kể lại cho người chơi.
static func run(player: Player) -> String:
	var tree := player.get_tree()
	var stats := player.stats
	var clock: WorldClock = tree.get_first_node_in_group(WorldClock.GROUP)
	var hours := 0.0
	var reason := ""
	stats.is_sprinting = false
	while stats.rest.value < Rest.MAX_VALUE and hours < MAX_HOURS and reason.is_empty() and not stats.is_dead:
		# Mỗi nhịp đi tới đúng đầu giờ kế tiếp, vì ngày và đêm trôi nhanh chậm khác nhau.
		var step := 1.0 - fmod(clock.hour, 1.0)
		var seconds := step * clock.seconds_per_hour()
		stats.chill = clock.chill(clock.is_roofed())
		stats.hotness = clock.hotness(clock.is_roofed())
		stats.is_near_fire = Campfire.is_warm_at(player)
		stats.sleep(seconds, step)
		tree.call_group(TIME_GROUP, "pass_time", seconds)
		clock.advance(seconds)
		hours += step
		reason = _disturbance(player, clock)
	if reason:
		return "%s Bạn mới ngủ được %d giờ" % [reason, roundi(hours)]
	return "Ngủ %d giờ, bạn tỉnh táo trở lại" % roundi(hours)


static func _disturbance(player: Player, clock: WorldClock) -> String:
	var stats := player.stats
	if clock.is_blood_moon():
		return "Trời đỏ rực, trăng máu lên rồi!"
	if int(clock.hour) == WorldEvents.HORDE_HOUR:
		return "Tiếng gầm của cả bầy làm bạn giật mình!"
	if is_threatened(player):
		return "Có tiếng động gần đây!"
	if stats.is_shivering():
		return "Bạn tỉnh giấc vì lạnh."
	if stats.thirst <= EMPTY or stats.hunger <= EMPTY:
		return "Bạn tỉnh giấc vì đói khát."
	if stats.health < TOO_HURT and (stats.illness.damage_per_second() > 0.0 or stats.temperature.has_heatstroke()):
		return "Cơn đau làm bạn tỉnh giấc."
	return ""


static func is_threatened(player: Player) -> bool:
	var tree := player.get_tree()
	var at := player.global_position
	for zombie: Zombie in tree.get_nodes_in_group(Zombie.GROUP):
		var distance := zombie.global_position.distance_to(at)
		if (zombie.state == Zombie.State.CHASE and distance < CHASE_DISTANCE
				or zombie.state == Zombie.State.SEARCH and distance < SEARCH_DISTANCE):
			return true
	for raider: Raider in tree.get_nodes_in_group(Raider.GROUP):
		if raider.state == Raider.State.COMBAT and raider.global_position.distance_to(at) < CHASE_DISTANCE:
			return true
	for machine: WarMachine in tree.get_nodes_in_group(WarMachine.GROUP):
		if machine.is_awake and machine.global_position.distance_to(at) < MACHINE_DISTANCE:
			return true
	return false
