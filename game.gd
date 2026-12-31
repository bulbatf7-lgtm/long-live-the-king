extends Node3D

var player_scene : PackedScene = load("uid://crojqk2bffl1l")
var lobby_id : int = 0
var invite_lobby_id: int = 0
var peer : SteamMultiplayerPeer
var player_node : CharacterBody3D

var steam_setup : bool = false



func _ready() -> void:
	steam_check()
	
	add_player()
	
	await get_tree().create_timer(0.1).timeout
	for player in get_tree().get_nodes_in_group("player"):
		if player.is_multiplayer_authority():
			player_node = player

func steam_check():
	if Steamworks.steam_enabled == true:
		Steam.initRelayNetworkAccess()
		Steam.lobby_created.connect(on_lobby_created)
		Steam.lobby_joined.connect(on_lobby_joined)
		Steam.join_requested.connect(_on_lobby_join_requested)
		
		if invite_lobby_id > 0:
			Steam.joinLobby(invite_lobby_id)
			invite_lobby_id = 0 # Make sure to reset this lobby ID
			
		
		Steam.getPlayerAvatar()
		Steam.avatar_loaded.connect(_on_loaded_avatar)

@warning_ignore("unused_parameter")
func _on_loaded_avatar(user_id: int, avatar_size: int, avatar_buffer: PackedByteArray):
	var avatar_image: Image = Image.create_from_data(avatar_size, avatar_size, false, Image.FORMAT_RGBA8, avatar_buffer)
	if avatar_size > 128:
		avatar_image.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	
	#var avatar_texture: ImageTexture = ImageTexture.create_from_image(avatar_image)
	#%avatar.set_texture(avatar_texture)

func _on_host_pressed() -> void:
	Steam.createLobby(Steam.LOBBY_TYPE_FRIENDS_ONLY, 3)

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
		
		%host_code.text = "Join Code: " + str(lobby_id)
		print(lobby_id)

@warning_ignore("shadowed_variable")

func on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int):
	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		return
	
	var id = Steam.getLobbyOwner(lobby_id)
	if id == Steam.getSteamID():
		%join_multiplayer.hide()
		return
	
	self.lobby_id = lobby_id
	peer = SteamMultiplayerPeer.new()
	peer.create_client(Steam.getLobbyOwner(lobby_id))
	peer.server_relay = true
	multiplayer.multiplayer_peer = peer
	
	%ui.hide()

@warning_ignore("shadowed_variable")
func _on_lobby_join_requested(lobby_id: int, friend_id: int) -> void:
	var friend_joining: String = Steam.getFriendPersonaName(friend_id)
	print("Joining lobby with..." % friend_joining)
	
	Steam.joinLobby(lobby_id)
	invite_lobby_id = lobby_id
	
	%character_select.show()
	$"../loading2".start()
	%ui.hide()

func add_player(id: int = 1):
	var player = player_scene.instantiate()
	player.name = str(id)
	call_deferred("add_child", player)
	
	#player_node = get_node(str(id))

func remove_player(id: int):
	if !self.has_node(str(id)):
		return
	
	self.get_node(str(id)).queue_free()
