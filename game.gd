extends Node3D

var level : PackedScene = preload("res://levels/start.tscn")
var player_scene : PackedScene = load("uid://crojqk2bffl1l")
var lobby_id : int = 0
var invite_lobby_id: int = 0
var peer : SteamMultiplayerPeer

var steam_setup : bool = false
var player_count : int = 0
var multiplayer_data : Dictionary = {
	"ready_count": 0
}


func _ready() -> void:
	Steamworks.initialize_steam()
	await get_tree().create_timer(0.1).timeout
	steam_check()



func steam_check():
	if Steamworks.steam_enabled == true:
		Steam.initRelayNetworkAccess()
		Steam.lobby_created.connect(on_lobby_created)
		Steam.lobby_joined.connect(on_lobby_joined)
		Steam.join_requested.connect(_on_lobby_join_requested)
		
		Steam.getPlayerAvatar()
		Steam.avatar_loaded.connect(_on_loaded_avatar)
		$SteamCheck.stop()
		$TitleScreen/SteamDisabled.hide()

@warning_ignore("unused_parameter")
func _on_loaded_avatar(user_id: int, avatar_size: int, avatar_buffer: PackedByteArray):
	var avatar_image: Image = Image.create_from_data(avatar_size, avatar_size, false, Image.FORMAT_RGBA8, avatar_buffer)
	if avatar_size > 128:
		avatar_image.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	
	#var avatar_texture: ImageTexture = ImageTexture.create_from_image(avatar_image)
	#%avatar.set_texture(avatar_texture)

func _on_host_pressed() -> void:
	Steam.createLobby(Steam.LOBBY_TYPE_FRIENDS_ONLY, 20)

func _on_join_pressed() -> void:
	lobby_id = %code.text.to_int()
	Steam.joinLobby(lobby_id)


@warning_ignore("shadowed_variable")
func on_lobby_created(result: int, lobby_id: int):
	if result == Steam.Result.RESULT_OK:
		self.lobby_id = lobby_id
		
		peer = SteamMultiplayerPeer.new()
		peer.create_host()
		peer.server_relay = true
		
		multiplayer.multiplayer_peer = peer
		
		multiplayer.peer_connected.connect(add_player)
		multiplayer.peer_disconnected.connect(remove_player)
		add_player()
		
		print(lobby_id)
		$TitleScreen.hide()
		$UI.show()

@warning_ignore("shadowed_variable")

func on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int):
	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		return
	
	var id = Steam.getLobbyOwner(lobby_id)
	if id == Steam.getSteamID():
		return
	
	self.lobby_id = lobby_id
	peer = SteamMultiplayerPeer.new()
	peer.create_client(Steam.getLobbyOwner(lobby_id))
	peer.server_relay = true
	multiplayer.multiplayer_peer = peer
	$TitleScreen.hide()

@warning_ignore("shadowed_variable")
func _on_lobby_join_requested(lobby_id: int, friend_id: int) -> void:
	var friend_joining: String = Steam.getFriendPersonaName(friend_id)
	print("Joining lobby with..." % friend_joining)
	
	Steam.joinLobby(lobby_id)
	invite_lobby_id = lobby_id

func add_player(id: int = 1):
	var player = player_scene.instantiate()
	player.name = str(id)
	call_deferred("add_child", player)
	await get_tree().create_timer(0.1).timeout
	player.position = Vector3(0, 5.0, 0)
	
	player_count += 1

func remove_player(id: int):
	if !self.has_node(str(id)):
		return
	
	self.get_node(str(id)).queue_free()

func _on_copy_pressed() -> void:
	var text_to_copy = str(lobby_id)
	DisplayServer.clipboard_set(text_to_copy)


func _on_steam_check_timeout() -> void:
	Steamworks.initialize_steam()
	await get_tree().create_timer(0.1).timeout
	steam_check()
	$SteamCheck.stop()


## Ready Up Code
func _on_ready_up_toggled(toggled_on: bool) -> void:
	if toggled_on == true: data_modify.rpc("ready_count", multiplayer_data["ready_count"] + 1)
	else: data_modify.rpc("ready_count", multiplayer_data["ready_count"] - 1)


@rpc("any_peer", "call_local", "reliable")
func data_modify(data, value):
	multiplayer_data[data] = value



@rpc("any_peer", "call_local", "reliable")
func start():
		KingHappiness.show()
		$Start.stop()
		
		var start_level = level.instantiate()
		add_child(start_level)
		$Lobby.queue_free()


func _on_start_timeout() -> void:
	if player_count > 0:
		if multiplayer_data["ready_count"] == player_count:
			print("STARTING GAME")
			start.rpc()
