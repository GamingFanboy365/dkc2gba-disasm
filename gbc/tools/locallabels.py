"""Descriptive names for the local labels.

tools/localnames.py names every jump target after the shape of the code around
it (.loop, .skip, .else_5a84). Here they get names for what the code there
does, from reading it. A label not listed keeps its structural name, where
that already says it (.return, .jp_NextObject, .done for a plain exit).

TEXT: bank -> lines of "Routine: address=name ...", continued on indented
lines. Addresses are the CPU's. names() checks that every entry still is a
local label of the routine it is listed under.
"""

TEXT = {
    0x00: """
OAMDMARoutine: 001f=delay
FillMemory: 002d=fill
SetDoubleSpeed: 00b0=wait_switch
SetNormalSpeed: 00cb=wait_switch
Init: 0155=restart 017d=clear_hram 01a9=clear_wram_bank 01b2=clear_wram 01d8=copy_oam_dma
    01e8=wait_release 021c=main_loop 0248=wait_vblank
NotGBC: 0293=wait_vblank 02ca=hang
Random: 0370=check_bit_1 0376=shift
HDMACopy: 03ad=wait_not_hblank 03b8=wait_hdma
GetBitMask: 03cb=low_shift 03cd=shift_low 03d3=high_byte 03dc=high_shift 03de=shift_high
Decompress: 03ef=fill 03f7=not_a_run 03fe=copy_literals 0406=back_reference 0414=copy_back
State_EnterCrankysCabin: 052e=enter
State_EnterShop: 05a8=candy 05bf=cranky 05d6=funky 05ed=banana_hoard
LCDSplitHandler: 0635=near_bottom 063c=set_edge_colour 0650=at_top 0658=blank_palette
    0667=at_bottom 0671=restore_palette 067e=done
LoadRandomText: 0696=first_draw 0699=reduce 069f=below
LoadTextString: 06d4=next_char 06e6=advance 06e9=new_line 06f9=end_of_text
WriteScrollEdges: 072e=column_tiles 0747=row_tiles 075d=column_attrs 0778=row_attrs
UpdateMapScroll: 0791=load_column 07a0=load_row 07a4=vertical 07ae=load_column_vertical
    07bd=load_row_vertical
LoadMapColumn: 07e3=got_tile_x 07ec=got_map_bank 0823=got_tile_y 083c=next_block
    0852=got_block_bank
LoadMapRow: 08b3=got_tile_y 0903=got_tile_x 090c=got_map_bank 0921=next_block
    0937=got_block_bank 097a=same_map_bank
LoadMapColumn_Vertical: 09a0=got_tile_x 09d4=got_tile_y 09dd=got_map_bank 09fb=next_block
    0a11=got_block_bank 0a65=same_map_bank
LoadMapRow_Vertical: 0a8b=got_tile_y 0a94=got_map_bank 0adc=got_tile_x 0afa=next_block
    0b10=got_block_bank
LoadMap: 0b9c=load_layer 0bc3=load_extra_layer
DrawMapArea: 0c26=next_row 0c29=next_block 0c33=got_map_bank 0c4a=got_block_bank
    0c56=got_plane 0c62=next_tile_row 0c64=next_tile 0c7f=same_map_bank 0ca2=wait_hdma
DrawMapArea_Vertical: 0ce6=next_row 0ce9=next_block 0cf3=got_map_bank 0d13=got_block_bank
    0d1f=got_plane 0d2d=next_tile_row 0d2f=next_tile 0d68=wait_hdma
ApplyMapPatch: 0d85=next_row 0d87=next_cell
SetMapCell: 0daf=got_map_bank 0dcc=vertical 0dd4=got_map_bank_vertical 0df6=draw_if_visible
    0e3c=got_block_bank 0e45=next_tile_row 0e47=wait_drawing 0e4c=wait_hblank 0e56=copy_tiles
    0e61=wait_drawing_2 0e66=wait_hblank_2 0e73=copy_attrs 0e8f=done
LoadCommonSpriteTiles: 0ea9=wait_not_hblank 0eb3=wait_hdma 0ecc=wait_not_hblank_2
    0ed6=wait_hdma_2
ClearOAM: 0ef4=fill
BuildOAM: 0f1d=backward
AnimateSpriteTiles: 0f4c=wait_hdma
CopyOAMBuffersForward: 0f61=copy_layer_2 0f74=layer_1 0f80=copy_layer_1 0f93=layer_0
    0f9f=copy_layer_0 0fae=fill_rest 0fb3=hide_next
CopyOAMBuffersBackward: 0fca=copy_layer_0 0fe2=layer_1 0fee=copy_layer_1 1006=layer_2
    1012=copy_layer_2 102a=fill_rest 102b=hide_next
DrawSpriteFrame: 1064=got_tile_count 1080=got_sprite_count 10a6=choose_flip 10b5=next_sprite
    10c4=got_x 10d6=got_y 10f8=advance 10fd=finish 1109=wait_hdma 110e=done 1110=cancel_hdma
    111e=hdma_over 1120=flip_x 112c=next_sprite_flip_x 113b=got_x_flip_x 114d=got_y_flip_x
    116f=advance_flip_x 1177=flip_y 1183=next_sprite_flip_y 1192=got_x_flip_y
    11a4=got_y_flip_y 11c6=advance_flip_y 11ce=own_attrs 11d7=next_sprite_attrs
    11e6=got_x_attrs 11f8=got_y_attrs 121b=advance_attrs 1224=flip_x_attrs
    1230=next_sprite_flip_x_attrs 123f=got_x_flip_x_attrs 1251=got_y_flip_x_attrs
    1274=advance_flip_x_attrs
AnimateObject: 1295=next_command 12b6=command 12db=cmd_jump 12e0=cmd_call 12ed=cmd_speed
    12f6=cmd_xor_attr 1301=cmd_clear_flag 130b=cmd_sfx_1 1312=cmd_sfx_2 1319=cmd_sfx_3
    1320=cmd_sfx_4 1327=cmd_hitbox 1331=cmd_word
DrawObject: 134f=draw 138c=restore_bank
HUD_DrawBananas: 13d2=units_digit
HUD_DrawLives: 143f=units_digit 144a=store_layer_fill
HUD_DrawItems: 148a=kong_letters 14ac=letter_o 14c7=letter_n 14e2=letter_g 14fb=letters_done
    1504=row_of_icons 151c=next_icon 1535=icons_done 153a=icon_and_number 1587=units_digit
    1590=number_done
DrawRope: 15d8=limit_bottom 15dc=got_bottom 15ea=next_piece 1600=store_layer_fill
InitObjectSlots: 1689=fill_free_list
BuildSpawnGrid: 16b3=next_object 16cf=find_end 16d7=advance 16dd=vertical
    16e0=next_object_vertical 1707=find_end_vertical 170f=advance_vertical
LoadLevelObjects: 171b=next_object 1724=copy_fields 1737=copy_string 1740=banana_strings
    1747=next_banana_string 1757=copy_rows
SpawnLevelObjects: 17e0=spawn 1823=banana_string 1828=object_group 182b=next_object
SpawnObjectGroup: 1873=count_member 187e=spawn
ApplyObjInit: 188f=start_list 1893=next_field 18a2=word_field 18ad=control 18b7=include_list
AllocObject: 18c8=take_slot 18dd=clear_slot
DeleteObject: 190f=free_slot
UpdateSpawnWindow: 1992=water_level
SpawnObjectsOnScroll: 1a04=next_column 1a15=vertical 1a34=next_row 1a36=next_cell
State_WorldMapInit: 1a73=play_song 1aee=copy_raster_table
State_WorldMapLook: 1b7b=scroll_left 1b80=check_right 1b90=scroll_right 1b93=draw_column
    1b97=stop_looking
State_WorldMapWalk: 1c18=scale_x 1c30=scale_y 1c5b=set_step_frames 1c66=start_step
    1c6e=arrived
AddSignedWordTo24: 1ca7=add
WorldMapLCDHandler: 1d03=load_palette 1d0e=wait_hblank 1d26=set_next_line
WorldMap_ReadNode: 1d8d=enter_level 1d9c=change_map 1da6=enter_shop 1db6=crosshair_cranky
    1df8=got_direction
DrawWorldMapColumn: 1e5c=copy_tiles 1e75=copy_attrs
GetWorldMapColumnToDraw: 1e99=moving_left
InitWorldMapGraphics: 1ea6=next_tile_set
AnimateWorldMapTiles: 1ed8=got_frame
DrawWorldMapScreen: 1f38=next_row 1f3a=next_tile
CopyWorldTileMap: 1f97=next_column 1f98=copy_column
GetWorldMapScrollTarget: 1fba=not_negative 1fc4=check_max
UpdateWorldMapScroll: 1fef=scroll_left 1ff5=scroll
WorldMap_UpdateNodeSong: 2032=got_attr 2058=next_char 2076=advance 207c=end_of_line
    2088=centre_line 2094=line_centred 209f=end_of_text 20a8=hide_rest
UpdateWorldMapSprites: 20d3=hide_rest
UpdateCameraRegion: 20ec=check_region 2125=next_region 212d=found_region 214b=limit_left
    2151=got_left 2164=got_right 2189=limit_top 218f=got_top 21a2=got_bottom
GetCameraRegionEdge: 21b9=got_edge
SetCameraRegion: 21cd=copy
GetTerrainUnderObject: 2231=get_row 2238=got_row 2252=got_map_bank 227e=found 22a5=search_up
    22b9=above_map 22bc=search_down 22d0=below_map 22d3=vertical 22e1=get_row_vertical
    22ea=got_row_vertical 2321=got_map_bank_vertical 233d=found_vertical
    2365=search_up_vertical 2379=got_bank_up 238e=above_map_vertical 2390=search_down_vertical
    23a5=got_bank_down 23bb=no_ground 23d3=solid_to_top
RasterLCDHandler: 2457=return
State_EnterLevel: 2490=got_entrance
State_LoadLevel: 258a=check_stop_go 2593=check_loopy_lights 259c=check_flicker 25a5=check_snow
    25ac=draw_level 25f7=check_entrance_1 260f=check_entrance_2 262c=start_level
State_Level: 2664=play_frame 267d=pause 268e=paused 269c=unpause 26ad=select_pressed
    26b3=leave_level 26f6=add_bananas 2713=add_lives 272d=over_99_lives 273a=choose_next
    2758=game_over 275e=ending
UpdateCamera: 28cb=shift_x_positive 28cc=store_shift_x 28cf=move_x 2903=move_right 2914=add_x
    2929=update_y 293c=shift_y_step 293f=shift_y_positive 2940=store_shift_y 2943=move_y
    2956=got_target_y 297c=move_down 298d=add_y
GetCameraTargetX: 29df=got_left 29f0=got_right
GetCameraTargetY: 2a21=check_ground_line 2a38=got_player_y 2a4d=got_top 2a5e=got_bottom
Pause_LoadPalette: 2abf=wait_hblank
CommitPlatformList: 2b00=copy
State_RareLogo: 2b44=finished
CopyScreenTileMap: 2bfe=next_row 2bff=next_tile
PreloadObjPalettes: 2cc0=next_palette 2cda=copy_colours 2ced=list_free_slots
    2cf5=store_free_count
AllocObjPalette: 2d0c=none_free 2d12=load 2d43=copy_colours
UpdatePalettes: 2d87=to_white 2d8d=upload
LoadBGPalettesHL: 2db4=copy
UploadBGPalettes: 2dc5=next_palette
LoadOBJPalettesHL: 2de7=copy
LoadOBJPalettesInHBlank: 2df8=next_palette
FadePalettesToBlack: 2e17=next_colour 2e22=next_bit 2e27=no_add 2e35=store
FadePalettesToWhite: 2e49=next_colour 2e58=next_bit 2e5d=no_add 2e6b=store
State_BeginFade: 2e8f=start_at_zero
State_Fading: 2eb1=store_fade_out 2eb6=fade_in 2ec5=store_fade_in 2ec8=apply 2ed7=to_white
    2edd=check_blank_palette
StartSFX: 2f64=start 2f79=not_channel_1
UpdateSFXChannel: 2fba=keep_note 2fd5=set_timer 2fe0=write_regs 2fe8=command 2ff9=no_tick
    3008=slide_step 301c=slide 3026=got_slide_sign 303a=vibrato
PlaySong: 3137=init_channel
StartQueuedSFX: 3188=check_queue_2 3193=check_queue_3 319e=check_queue_4 31a9=clear_queue
UpdateMusic: 31c2=next_channel 31e6=write_channel 31f2=check_nrx2 31fa=check_nrx3
    3202=check_nrx4 320d=next_registers
UpdateMusicChannel: 323a=read_stream 323f=next_byte
Music_JumpHL: 3285=default_envelope 3288=store_envelope 3289=start_note 32b0=set_note_timer
    32b4=rest
Music_UpdateVibrato: 32d3=delay_over 32de=got_count 32ec=up 32ee=add_depth 32f3=got_high
Sound_WriteChannelRegisters: 3355=got_mask
MusCmd_Ret: 34d8=last_level
MusCmd_LoopEnd: 3554=count_down
RunFlowScript: 38d5=follow_pointer 38ee=save_pointer 38f7=three_args 3905=two_args
    390f=one_arg 3915=one_arg_2
State_ChooseEndingMessage: 3965=by_language
ApplyXVelocity: 39c2=add 39d5=got_high
UndoYVelocity: 39f8=got_high
UpdateVelocity: 3a2c=x_increased 3a35=decrease_x 3a51=x_decreased 3a58=update_y
    3a89=y_increased 3a91=decrease_y 3aad=y_decreased
DespawnIfOutOfRange: 3ac9=check_spawn_point 3b02=check_position 3b34=despawn
CheckRangeLimit: 3b7b=minus_side 3b83=check_sign
TurnAtRangeLimit: 3b92=vertical 3b95=check
SwingingRope_Touch: 3c2e=no_grab 3c31=check_segments 3c74=next_segment 3c89=segment_missed
    3c8e=next_segment_flipped 3ca2=segment_missed_flipped 3ca5=got_segment 3cd9=finish
LoadBGPaletteSet: 3cf0=copy
State_FrontEnd: 3d51=store_file 3d5a=store_language 3d63=store_lives 3d6c=reset_lives
    3d79=set_flow 3d7f=resume
""",
    0x05: """
WorldMap_DrawMetasprite: 400d=next_sprite
WorldMap_DrawKong: 4178=not_flying 4182=got_kong 418a=got_metasprite
WorldMap_DrawLevelMarkers: 41a9=next_node 41da=advance 41de=done 41e1=off_screen
WorldMap_DrawGalleon: 41ee=has_galleon
WorldMap_DrawCursor: 422e=next_path 424c=no_path 4252=done
WorldMap_LoadGalleonTiles: 427d=has_galleon
WorldMap_SetUpMarkers: 42bc=next_node 42eb=advance 42f2=last_node 42f3=end_list
    42f9=clear_node 4304=level_node 4320=level_not_cleared 4326=level_paths 4334=check_cleared
    433c=world_node 4368=world_not_cleared 436e=world_paths 4383=shop_node 43b4=cranky_node
    43c3=check_node_5 43c8=open_node 43d9=cranky_node_5 43f2=check_galleon
    440c=cranky_not_cleared 4422=galleon_node 4432=flight_node
WorldMap_GetLevelState: 4464=not_cleared 4466=store_state
WorldMap_GetPathBits: 4480=check_right 4487=check_down 448e=check_left 4495=store_exits
""",
    0x07: """
Title_Init: 407e=next_row 407f=copy 408d=wait_hblank 4093=wait_not_hblank 40b0=wait_hblank_2
    40b6=wait_not_hblank_2 40be=upload_row
Title_UpdatePalettes: 41a8=next_swap 41b3=apply_swap 41c9=copy 41d6=store_swap_start
    41f5=fade_in 4205=fade_out 4214=wait_timer 421c=next_step 4224=scroll
    4242=load_sprite_palettes 424a=wait_button
Title_StartHDMA: 43dd=wait_tile_row 43f8=wait_attr_row
""",
    0x08: """
Obj_ReleaseSpawnGroup: 401c=next_group
Coconut: 409e=got_x_offset 40b1=got_x_high 40c5=got_y_high
CollideWithTerrain: 40eb=check_position 4141=deep_in_ceiling 4144=not_ceiling
    4151=at_or_below_ground 4194=snap_to_ground 41ab=set_on_ground 41b2=undo_x_move
    41ba=undo_y_move 41c2=deep_below 41cb=blocked 41fe=try_offset 4207=got_x_offset
    421d=got_x_high 422a=offset_y 422f=got_y_offset 4245=got_y_high 4250=next_offset
    4259=check_platforms 428f=next_platform 42b8=got_x_distance 42c7=take_platform
    42cf=skip_platform 42d2=advance 42d8=wrong_height 42dd=too_far_aside 42e2=all_checked
    430e=got_platform_x 432a=got_platform_y
SpellBonus: 438e=next_item 43c1=blue_banana 43cb=green_banana 43d3=set_up_item
SpellBonus_Main: 4445=turn_ring 4475=won 447a=lost 44a1=touched_palette 44a3=set_palette
    44a6=place_on_ring
SpellBonus_Item_Spread: 44de=spread_out
SpellBonus_Item_Circle: 4507=lost 4516=won 452c=got_place
SpellBonus_Item_Gather: 456f=move_in
MatchBonus: 45b5=next_item
MatchBonus_Main: 4632=won 4645=lost
MatchBonus_Item_Cycle: 4673=got_step 46b9=no_picture
MatchBonus_Item_Stopped: 46ef=won
MatchBonus_Item_FlyTogether: 4734=fly
ShuffleBonus: 4793=next_spot
ShuffleBonus_Shuffle: 4811=pick_spot 4820=start_choice
ShuffleBonus_WaitForChoice: 4842=won 484f=next_spot 485c=at_prize_spot 4868=lost
ShuffleBonus_Spot: 4897=hide 48a2=shuffle_over 48b9=no_prize_here 48bd=cover_spot
ShuffleBonus_Spot_Reveal: 48eb=won 48f1=lost
StompBonus: 4945=next_klaptrap 4960=got_palette
StompBonus_Main: 49c8=won 49e9=lost
StompBonus_Klaptrap_Walk: 4a0f=playing 4a31=check_facing 4a45=update_timer 4a5b=animate
StompBonus_Klaptrap_Stomped: 4a8c=got_side 4abd=speed_up 4acf=speed_up_left 4ad7=drop_bananas
    4b09=got_xvel 4b11=animate
StompBonus_Bananas: 4b5d=move 4b61=animate 4b67=remove
BonusPrize_WaitCollected: 4b94=no_next_round 4ba2=animate
Tire: 50f7=check_stopped 5112=got_roll_speed 5119=update_frame 5143=check_range 5149=animate
BarrelCannon_Loaded: 51b7=check_swing 51be=set_handler
BarrelCannon_TurnToAim: 51fb=decrease_angle 5209=at_aim 521d=set_handler
BarrelCannon_Fire: 52a8=check_half_x 52b0=set_xvel 52d3=check_half_y 52db=set_yvel
    5318=got_facing 532c=riding_animal 5344=set_animal_anim 534a=set_after_fire
BarrelCannon_TurnBack: 53eb=got_turn_step 53f4=at_rest
BarrelCannon_AutoRotate: 541f=carry_player
BarrelCannon_SwingForward: 5488=update_frame 548e=at_limit
BarrelCannon_SwingBack: 54ca=update_frame 54d0=at_limit
BarrelCannon_SetFrame: 5512=got_index
OpenedWall: 558d=opened 559a=delete
BreakableWall: 55bf=stay_closed 55c6=opened 55e0=become_entrance
Entrance: 5622=set_idle 5629=opened 5643=delete
Entrance_BananaHoard: 567d=got_destination
StickerBananaBunch: 56d2=set_handler
StickerPad: 56f7=delete
Sticker_Appear: 570a=animate
IsStickerAvailable: 578a=check_sticker_2 579a=check_sticker_3 57aa=check_taken
InitBuriedItem: 57ef=check_letter 580d=check_item_1 5817=check_item_2 5821=check_item_3
    582b=bananas_instead 582d=got_item
MineCart_JumpedOut: 59f4=check_rider 5a1a=carry_player 5a2f=animate 5a35=roll_away
MineCart_RollAway: 5a5d=check_range
MineCartKrash_Main: 5a7d=set_slope_anim
AnimalCrate: 5c43=hide 5c51=set_idle
SquawksCrate: 5c6c=delete
SquawksCrate_Open: 5c8d=animate
Squawks: 5cb3=got_x_offset 5cd6=target_left 5cdf=set_xvel 5d09=follow_y 5d2e=target_above
    5d37=set_yvel
AnimalBonus_LoadMask: 5d66=next_row 5d67=copy
TileAnimator: 605f=shift_bit 6066=got_cell_bit 610c=count_down 6148=draw_count
AnimalBonus_CountTokens: 6190=draw_count 6196=all_counted
BigAnimalToken_Count: 61ef=all_added
SpawnObjectDigits: 6255=next_row 6258=next_column 6260=place_token 627f=advance 628d=row_done
AnimalBonus_DrawCount: 634b=no_hundreds 6352=draw_tens 6362=draw_ones 6381=draw_time
""",
    0x09: """
DroppedEnemy: 4040=animate
ReturnExit_Touch: 407b=leave
GiveExtraLife: 40ab=over_99
LoseLife: 40c6=no_spares 40d3=last_life
SetOrbitPosition: 40ec=x_bit_4 40f3=x_bit_3 40fa=x_bit_2 4101=x_bit_1 4108=x_bit_0
    410f=x_scaled 4116=got_x_high 413d=y_bit_4 4144=y_bit_3 414b=y_bit_2 4152=y_bit_1
    4159=y_bit_0 4160=y_scaled 4167=got_y_high
Enemy_HandleContact: 4192=hit_by_object 4199=defeat 41b3=defeated 41b5=survived
Obj_PatrolOnTerrain: 423b=check_range
CheckPlayerContact: 43f5=store_object 4439=got_left_flipped 443d=not_flipped 444b=got_left
    444d=get_top 445c=got_top 4462=check_object 446e=check_collision 448f=check_x_distance
    44cf=got_other_top 44e2=check_y_distance
SpellBonus_CheckTouch: 451b=ignored
SpellBonus_Letter_Touch: 4543=right_letter 454a=wrong_letter
MatchBonus_Item_Touch: 45cd=any_order 45f0=check_same 45fc=matched 4615=lose
ShuffleBonus_Spot_Touch: 4653=right_spot
StompBonus_Klaptrap_Touch: 4698=hurt 469b=lose
StompBoss_Touch: 4730=check_attack 4758=apply_hit 4760=guarded 476e=bounce_off
    4773=roll_or_slap 4778=player_hurt 4789=defeated 479c=apply_defeat
QueenB_Touch: 47fd=hit_by_barrel 481d=apply_hit 4836=set_speed
KingKRool_Touch: 4890=not_guarded 48b8=apply_hit 48bb=bounce 48c0=fake_defeat 48db=push_player
    48f1=remove_crown 490b=play_sound 4913=roll_or_slap
Player_EnterLevel_Begin: 49be=choose_player 49d3=start_as_kong 49e8=on_land 49ed=in_water
    49f2=animal_level 4a00=keep_animal 4a0c=winky 4a11=rambi 4a16=expresso 4a1b=enguarde
    4a20=check_entry 4a2e=launched 4a69=launched_animal 4a81=set_animation 4a89=walk_in
Player_EnterLevel_Walk: 4ab2=walk
Player_SetKongOnLand: 4ac5=set_palette 4ae0=set_accel
Player_OnGround: 4b0e=check_b 4b1d=check_select 4b24=check_down 4b2a=check_direction
    4b51=update 4b5c=start_crouch 4b78=held_right 4b86=walk_right 4baa=no_run_right
    4bc1=set_speed_right 4bdc=right_done 4bdf=held_left 4bed=walk_left 4c11=no_run_left
    4c28=set_speed_left 4c43=left_done 4c46=pressed_a 4c68=pressed_b 4ca0=roll_right
    4caa=roll_right_standing 4caf=roll_left 4cb9=roll_left_standing 4cbc=start_roll
    4cd9=set_roll_time 4cdf=swap_kongs 4cea=start_crawl
Player_InAir: 4d23=check_landing 4d3f=move
Player_Crouch: 4d6d=diddy 4d6f=check_stand_up 4d83=update
Player_HandSlap: 4dc0=place_hitbox 4dde=slap_done 4ddf=update
Player_HandSlapEnd: 4e18=update
Player_Roll: 4e38=check_end 4e51=roll_on 4e5d=stop_rolling 4e6e=coast 4e7a=move 4e94=held_left
    4eac=held_right 4eb6=turn_right 4ec8=jump 4ede=pause
Player_Crawl: 4f10=set_animation 4f19=check_ceiling 4f28=update 4f33=crawl_left
    4f49=crawl_right
Player_RollPause: 4f69=update 4f71=pause_over
Player_SetKongSwimming: 4f86=set_palette
Player_Swim: 4fb5=steer 4fc1=got_side_speed 4fd2=move 4fdd=held_down 4fe9=set_dive_speed
    4ff1=stroke 4ffc=get_stroke_speed 5008=check_down 501a=set_stroke_speed 5022=swap_kongs
PlayerRambi: 5066=check_b 5080=check_a 50a7=check_direction 50d5=update 50e0=held_right
    50ee=walk_right 5112=get_speed_right 511e=set_speed_right 512b=held_left 5139=walk_left
    515e=get_speed_left 516a=set_speed_left 5178=dismount
PlayerRambi_InAir: 5198=check_landing 519f=move
PlayerExpresso: 522b=check_a 5232=check_direction 5260=update 526b=pressed_a 5292=walk_right
    52b6=set_speed_right 52c6=walk_left 52eb=set_speed_left 52fd=dismount
PlayerExpresso_InAir: 532b=steer 5338=move 5346=pressed_a
PlayerExpresso_Flap: 5390=move
PlayerEnguarde: 53ea=check_stab 5411=up_down 5417=move 5422=stab 5427=held_right
    543a=held_left 544b=turn 545f=dismount
PlayerEnguarde_Stab: 547d=set_speed
PlayerWinky: 54cd=check_a 54d4=check_direction 5502=update 550d=pressed_a 552f=walk_right
    5553=set_speed_right 5563=walk_left 5588=set_speed_left 559a=dismount
PlayerWinky_InAir: 55ea=check_landing
Player_LeaveAnimal: 5648=in_water
Player_Defeated_Fall: 5664=move
Player_Defeated_Wait: 56a2=animate
Player_Defeated_Exit: 56bd=animate
Player_Launched: 56d9=check_steer 56e3=check_coast 56ef=move 5701=hit_something 5724=in_water
    5729=riding_animal 573f=rambi 5744=expresso 5749=enguarde 574e=winky
Player_HoldBarrel: 5773=check_direction 579d=update 57b0=pressed_a 57d2=held_right
    57e0=walk_right 57f4=set_speed_right 5804=held_left 5812=walk_left 5827=set_speed_left
    5839=released_b 5856=throw
Player_HoldBarrel_InAir: 5884=set_accel 5890=move 58a6=throw
Player_LiftBarrel: 58e1=move
Player_ThrowBarrel: 5901=move
Player_ThrowCarried: 5926=set_speed 593f=done
Player_PutDownBarrel: 596b=move
Player_OnRope: 59ef=check_turn 59fb=follow_rope 5a56=check_bottom 5a6d=look_and_move
    5a84=rope_carries 5a99=look_along_motion 5aa1=set_look 5ab5=climb_up 5abf=set_climb_speed
    5ad9=slide_down 5ae3=set_slide_speed 5afd=held_left 5b15=held_right 5b2d=jump_off
    5b47=set_jump_speed
Player_OnSwingingRope: 5c0d=update 5c18=jump_off
HurtKong_RunAway: 5c59=gone 5c66=set_palette 5c99=in_water 5cb5=check_look_ahead
CheckPlayerAttack: 5d1c=attack_works 5d1e=hand_slap 5d4c=give_banana 5d51=no_attack
    5d53=riding_animal 5d5d=winky 5d75=rambi 5da6=other_animal
HurtPlayer: 5dd2=in_mine_cart 5ddc=check_bonus_room 5e20=return_zero 5e22=partner_takes_over
    5e61=set_partner_anim 5e72=set_partner_palette 5edf=set_hurt_anim 5ef0=set_hurt_palette
    5f3c=lose_animal
Player_LetGoWhenHurt: 5fa1=rope 5fb9=swinging_rope 5fd2=mine_cart
BouncePlayer: 6031=count_bounce 603e=extra_life 6046=launch 604c=done 604e=rolling
    6068=rolling_left 6072=riding_animal
Player_Jump: 60a6=set_speed 60d1=holding_barrel 60df=riding_animal
BouncePlayerOffBoss: 6105=check_right_edge
Player_Recoil: 614e=set_animation
Player_SteerX: 617d=right 618b=left
PlayerEnguarde_UpDown: 61ae=down 61b2=up
Player_SetGravity: 61e5=set
Player_SwapKongs: 6204=check_partner 624c=set_partner_anim 625d=set_partner_palette
    62ca=set_leaving_anim 62db=set_leaving_palette
Obj_MoveForTime: 633c=time_over
SwapKongs_Partner: 6351=arrived 635e=set_palette 6383=in_water
Player_ApplySlope: 63a8=got_table 63bf=subtract
Player_InMineCart: 6405=check_launch 6413=move 6426=draw 6432=pressed_a 6467=jump_out
    6493=launch
Player_MineCartJump: 64b9=move
Player_SetMineCartFrame: 64e7=got_index
Player_RidingBarrel: 6568=check_wall 6591=turn_barrel 65a2=move 65c8=jump_off
Player_WinAndExit: 6659=diddy 665f=done
Player_LoseAndExit: 66a8=diddy 66ae=done
Player_ExitAfterJingle: 673d=still_playing
Player_EnterInBarrel: 6764=animate
Player_ClampToLevel: 678c=left_is_link 6793=check_right 67b0=right_is_link 67b7=check_vertical
    67ce=check_bottom 67da=past_left 67df=past_right 67e2=switch_region 67f0=stop_at_edge
    6802=past_top 6807=past_bottom 6840=leave_bonus_room 6850=switch_region_vertical
Player_GetFacingOffset: 6873=use_look_ahead 6877=got_look_ahead 6899=step_forward 689a=store
Player_StoreFacing: 68c9=set_look
Obj_KnockAway: 68df=set_speed
SetPlayerAnimation: 68f8=got_index
KongLetter_Touch: 69c7=find_hud_x 69ef=letter_k 69f6=letter_o 69fd=letter_n
AnimalToken_Touch: 6a62=find_hud_x 6a64=next_place
Bananas_Touch: 6aae=next_row 6ac7=got_y_distance 6acc=next_banana 6ae1=got_x_distance
    6afd=advance_x 6b0f=advance_y
CollectedBanana_Fly: 6be4=count_down
SpawnCollectedBanana: 6c40=spawn
Barrel_Thrown: 6df1=start_rolling 6e30=break
Barrel_Rolling: 6e43=move 6e56=hit_wall 6e65=steel_barrel 6e90=turned 6e92=fall
DKBarrel_Touch: 6ee5=dk_barrel
BreakBarrel: 6f4c=not_held 6f59=smash 6f73=delete 6f7f=dk_barrel 6fa9=tnt_barrel
Barrel_BreakAfterDelay: 7081=animate
Zinger_Touch: 70a0=hurt 70a5=hit_by_barrel 70ac=defeat 70d9=winky
Klump_Touch: 711c=bounce 711f=defeat 712d=recoil 713c=hit_by_barrel
BouncingCoconut_Touch: 7165=rambi 716f=hit_by_barrel 7176=knock_away 7195=set_speed
Tire_Touch: 723a=tire_on_left 7244=tire_on_right 7252=push_tire 7259=got_high
Tire_Top_Touch: 72a4=squash
Tire_BouncePlayer: 72c4=small_bounce 72dc=big_bounce
Army_Touch: 736a=bounce 736d=defeat 737b=roll_up 738a=hit_by_barrel
Fish_HandleContact: 7400=hurt 7405=defeat
BuriedItem_Touch: 7424=check_landing 744b=dig_up 745d=set_speed
BreakableWall_Touch: 7480=patch_map
Entrance_Touch: 74da=check_button 74f1=enter 7517=go_through
Klaptrap_Touch: 75db=defeat 75ea=hit_by_barrel 75f3=hurt
Rockkroc_Run: 7620=animate
Rockkroc_CurledUp: 7667=animate
Rockkroc_Uncurl: 7694=animate
BlackDrum_Touch: 76f6=blow_up 770c=delete 7711=touched_by_player 7732=drum_above
    773b=drum_below 774a=hurt 7750=on_top 775f=push_y 7766=got_y_high 778b=check_side
    77a7=drum_on_left 77ac=drum_on_right 77b5=push_x 77bc=got_x_high
ArrowPlatform_Move: 77e4=update 77f1=fall
Krusha_Touch: 784b=bounce 784e=defeat 785c=recoil 785f=unhurt 7868=hit_by_barrel
Nut_Touch: 7890=hit_by_barrel
MankyBarrel_Touch: 78ea=hurt 78ef=hit_by_barrel
AnimalCrate_Touch: 79fd=open
AnimalCrate_Open: 7a4c=opened 7a73=resume 7a83=rambi 7a97=expresso 7aab=enguarde 7abf=winky
    7ad3=no_animal
""",
    0x0a: """
Obj_GetFacingOffset: 4010=store_xoffset 4019=xoffset_high 4025=yoffset_high
Obj_MoveToTarget: 40d7=check_y 40fd=not_there_yet 40ff=move_left 411d=set_left_xvel
    4126=move_right 413e=set_right_xvel 4148=move_up 4166=set_up_yvel 4170=move_down
    4188=set_down_yvel
VeryGnawty: 41b0=prepare_hop
VeryGnawty_Hop: 4210=set_xvel 4235=update
VeryGnawty_Land: 429c=update
VeryGnawty_Recoil: 42ca=update
VeryGnawty_Hit: 42f9=set_handler 4306=update
VeryGnawty_AngryHop: 434b=set_xvel 4379=update
VeryGnawty_AngryLand: 43b1=set_handler 43b8=update
VeryGnawty_TurnAtEdge: 43e9=check_right_edge
MasterNecky: 440f=set_nuts
MasterNecky_Spit: 44cd=spawn_nut
MasterNecky_AfterSpit: 454b=spit_again
MasterNecky_Defeated: 45cb=fully_in 45d1=animate
MasterNecky_Recoil: 4606=resume 4609=animate
MasterNecky_Nut: 466b=animate
QueenB_Fly: 46c3=check_direction 46d0=face_left 46d8=face_right 46e0=animate
QueenB_Hit: 471d=update
QueenB_HitRise: 4739=update
QueenB_Charge: 4764=set_xvel
QueenB_Wave: 478e=set_height 47a1=update 47aa=calm_down
BossDefeated: 47f8=animate
DumbDrum_Hover: 4908=update
DumbDrum_Pause: 4927=animate
DumbDrum_Drop: 4951=animate
DumbDrum_Rise: 496f=set_handler 4976=animate
DumbDrum_Descend: 49ba=update
DumbDrum_SpawnEnemies: 4a11=bob 4a33=leave
DumbDrum_Leave: 4b35=move
DumbDrum_WaitForEnemies: 4b5e=defeated
KingKRool: 4b97=in_air 4bae=aim_camera
KingKRool_Wait: 4beb=animate
KingKRool_Throw: 4c3f=spawn_crown 4c6c=place_crown 4c88=store_crown_slot
KingKRool_WaitForCrown: 4cd6=animate
KingKRool_BeginRuns: 4d29=animate 4d32=start_runs 4d35=start_hops 4d48=start_throws
KingKRool_RunPause: 4d7f=animate
KingKRool_Run: 4da7=set_xvel 4dc8=check_left_edge 4dd3=move 4de3=turn_at_edge
KingKRool_Hop: 4e44=set_xvel 4e4b=set_handler
KingKRool_Hopping: 4e83=in_air 4e96=last_hop_landed 4eb2=place_at_edge 4ee6=drop_leftwards
    4ef5=set_ball_count 4f2e=spawn_cannonball
KingKRool_ThrowPause: 4fd0=set_xvel 4ff2=update
KingKRool_JumpBetweenThrows: 5025=check_left_edge 5030=check_landed 504c=turn
KingKRool_LandAfterTurn: 507d=in_air
KingKRool_Defeated: 511b=set_kong_anim 513b=animate
Crownerang: 51aa=move
Crownerang_Return: 51bd=move_back
Cannonball: 51e9=update 51fb=despawn_check
KingKRool_AimCamera: 5220=set_camera 5227=player_left
BossDefeated_Banana: 5240=world_boss 524d=spawn_banana
GiantBanana: 529a=animate
KingKRool_AfterKredits: 52c0=scroll_left 52c7=set_camera 52cf=camera_in_place
KingKRool_KreditsRoll: 5339=store_y 5340=draw_captions 535b=time_up
KingKRool_KreditsDrawCaption: 5371=set_position 5390=look_up_caption
KingKRool_KreditsScrollBack: 5425=scroll_left 542c=set_camera 5435=camera_back
HUD_Bananas_Shown: 5491=count_down
HUD_Lives_Shown: 551f=count_down
HUD_Items_Hidden: 55bf=rambi_token 55ca=expresso_token 55d5=enguarde_token 55e0=winky_token
    55eb=bonus_coin 55f6=sticker
HUD_Items_Shown: 5635=count_down 5650=slide_out 565c=start_reward
HUD_Items_Draw: 56b9=kong_letters 56ce=animal_tokens 56da=bonus_coins 56eb=stickers
HUD_Items_Reward: 5739=send_k 5754=fly_letter 5770=send_o 5787=send_n 579e=send_g
KongLetter: 580a=already_found
KongLetter_Collected: 584f=delete
AnimalToken_FlyToHUD: 5868=animate
AnimalToken_Count: 58ba=not_three_yet
Bananas: 58fc=draw_row 5910=draw_column 592e=check_second_tile 593f=off_screen
    5943=next_column 5953=next_row 596e=finish
DKBarrel_Wait: 59c5=animate
DKBarrel2: 59ea=both_kongs
StarBarrel: 5ac1=delete
Barrel_Dropped: 5af6=on_platform 5b04=dk_barrel 5b12=tnt_barrel 5b26=other_barrel
    5b32=apply_init 5b38=despawn_check
RunKritterScript: 5b5a=follow_goto 5b5d=next_command 5b74=wait 5b88=turn_round 5b8f=walk
    5bba=jump 5bd2=save_position 5bf0=restore_position 5c0e=store_script_pos
Kritter_JumpStart: 5c5f=animate 5c68=jump
Kritter_Jumping: 5cda=face_left 5cdc=check_ground 5ce4=animate 5ced=landed
Kritter_Jump: 5d2c=face_left
Kritter_Jump_Loop: 5d5d=animate
Zinger_Move2_Loop: 5df9=check_angle_b 5e04=set_position
Klump_Recoil: 5e2e=animate 5e37=recovered 5e57=dropped_enemy
RunNeckyScript: 5e69=follow_goto 5e6c=next_command 5e7a=wait 5e90=set_idle_anim 5e9d=throw
    5ec7=store_script_pos
Necky_ThrowNuts: 5ee5=animate
Necky_Throw: 5ef6=animate 5efc=throw_nut
BouncingCoconut_Fall: 5fa5=start_bounce 5fb1=animate
Rope: 601a=player_on_left 6020=check_height 6054=not_grabbed
Rope_Slide: 6079=move 6080=stop
SwingingRope_SetFrame: 60c1=set_flip 60cd=look_up_frame
SwingingRope_Held: 6215=offset_left 6220=set_y 623a=set_frame
Army: 6299=roll 62bb=roll_right 62c4=face_direction 62d7=face_left 62dd=move 62e7=animate
Army_Idle: 6333=update
Army_Roll: 6357=animate 6360=recovered
Chomps_Swim: 6411=update
ChompsJr_Swim: 643d=update
Fish_TurnAndFace: 6474=no_turn
Squidge: 647f=update 648e=new_stroke 64a8=set_xvel
RunClamboScript: 64be=follow_goto 64c1=next_command 64d2=wait 64e6=open_shell 64f3=close_shell
    6500=throw_pearl 6539=store_script_pos
Clambo: 655f=animate 6568=run_script
Klaptrap_Walk: 65c8=animate
LoopElevator: 6605=step_up 6611=above_screen 6618=step_down 6624=first_on_screen
    6633=draw_platform 6677=out_of_range 6678=delete_platform
Platform_RunScript: 668d=follow_goto 6692=next_command 66ac=skip_byte 66af=set_target_x
    66be=set_target_y 66cd=set_speed 66e2=fall 66ec=end_script 66ef=store_script_pos
TrackPlatform_Wait: 671e=animate
TrackPlatform_Move: 6735=move
FuelPlatform_Wait: 675e=register
FuelPlatform_Move: 6785=check_fuel 6798=fuel_remains 67a3=use_fuel 67ba=travel
FuelPlatform_Refuel: 67fb=travel 6801=refuelled
FuelPlatform_Travel: 6827=clamp_fuel 6836=check_blink 6841=round_up 6842=set_frame
    688b=register
ArrowPlatform_Wait: 68e0=register
Krusha2: 6989=animate
MiniNecky_RunScript: 6996=follow_goto 69a7=wait 69ba=swoop 69cd=spit 69ec=store_script_pos
MiniNecky_Hover: 6a1c=animate 6a25=run_script
MiniNecky_Spit: 6a32=animate 6a42=release_nut 6a59=spawn_nut 6a70=run_script
MiniNecky_Swoop: 6ab9=move_up 6ac1=animate 6aca=run_script
RunMankyKongScript: 6af0=follow_goto 6afe=wait 6b11=throw_barrel 6b4e=spawn_barrel
    6b6d=store_script_pos
MankyKong_Throw: 6bc0=throw 6c03=throw_left 6c0c=run_script
MankyKong_Wait: 6c22=animate
MankyBarrel_Rolling: 6c59=break_barrel
RunCroctopusScript: 6c64=follow_goto 6c69=next_command 6c7e=chase 6c8e=set_target_x
    6c9d=set_target_y 6cac=stop 6cbd=wait_for_player 6ccd=store_script_pos
Croctopus_WaitForPlayer: 6d5c=animate
StopGoBarrel: 6d6f=check_timer 6d96=set_normal_frame 6da1=switched 6dbc=set_switched_frame
    6dc6=despawn_check
OnOffBarrel: 6dd6=check_timer 6de8=set_frame
LightsFlicker: 6e11=dim
StopGoTimer: 6e69=red_palettes 6e6e=green_palettes 6e71=load_palettes
LightsTimer: 6ec4=lights_on 6ecb=lights_off 6ed0=update_palettes
LevelFadeIn: 6f01=store_brightness 6f05=fade_finished
Player_ExitFade: 6f20=store_brightness 6f24=fade_finished
Millstone_Roll: 6f83=update_rider
Millstone_UpdateRider: 6fa8=place_rider 6fc3=done
RunMillstoneScript: 6fc9=follow_goto 6fce=next_command 6feb=skip_byte 6fee=set_target_x
    6ffd=set_target_y 700c=set_speed 7021=set_x_speed 7030=set_y_speed 703f=despawn
    704c=store_script_pos
Millstone_Wait: 707c=update_rider 7082=start_moving
Millstone_Move: 709c=update_rider
Snowflakes_Init: 70d6=next_snowflake
Snowflakes: 70fe=next_snowflake 7125=check_end 712c=finish 7133=respawn
RunBlackDrumScript: 7140=follow_goto 7143=next_command 714e=wait 7158=spawn_enemy
    71a3=no_free_slot 71a8=store_script_pos
OilDrum_RunScript: 71ef=follow_goto 71f2=next_command 7210=sound_94 7217=sound_9a
    721e=flames_hurt 7228=flames_harmless 7232=die_down 723c=flare_up 7246=wait_burning
    7256=wait_unlit 7266=store_script_pos
ExtraLifeBalloon: 72e0=check_timer 72e9=animate 72f2=float_up 7302=delete
""",
    0x0d: """
RareLogo_Init: 419b=next_attr_row 419d=fill 41cd=next_column 41cf=next_tile
RareLogo_LoadAttributes: 422f=next_row 4231=copy
RareLogo_DecodeFrame: 4273=next_run 427c=copy 4284=skip_bytes 4289=save_position
""",
    0x0f: """
Shop_CandysChallenge: 402e=store_state 4063=first_visit 406c=coin_taken
Shop_CrankysCabin: 40fb=ending_scene 4102=not_visited 4107=random_text
Shop_FunkysFlights: 4180=random_text 4184=first_visit
Shop_SpawnKong: 4213=got_init
Shop_SpawnOnce: 4261=animate
Shop_KongReactTimer: 429a=delete 429d=move
Shop_KongCelebrate: 42be=animate
Shop_Input: 42ee=animate 42f4=accept 4313=begin 4322=got_accept_anim 432a=leave
    4336=got_leave_anim
Shop_SetKongAnim: 4385=got_anim 4391=animate
Shop_LeaveTimer: 43b6=move
Shop_FlyAwayTimer: 43d2=time_up
Shop_Update: 4417=cranky 4430=ending_cranky 4456=place_box 445e=got_box_lines 447e=open_box
    4495=show_text 44a4=check_button 44bb=next_page 44cd=start_scroll 44e2=scroll_text
    44ea=close_box 44fc=second_text 4513=not_101_percent 4516=load_text 451b=next_hint
    4550=load_hint 455c=next_step 4561=wait_music
NewGame_InitState: 45f2=got_mode 45ff=fill 4622=got_world_byte 462b=got_world
    462f=set_location 463f=next_level 4646=advance
Save_MarkLevelCleared: 466d=set_mode_bit 467d=check_star_barrels 468a=normal_mode
    4693=newly_cleared 469b=update_bonuses 46cd=store_play_time 46e8=store_world
Save_CheckFiles: 4747=next_file 4754=repair 475b=next_byte 477c=store_byte 478e=advance
    4794=no_two_agree 4796=erase_file 47a2=fill
Save_Checksum: 47f2=next_byte
Save_EraseFile: 480d=fill
Save_ComputeSummaries: 4818=next_summary 483e=next_file 4845=next_level 486a=shift_bit
    4870=got_bit 4873=advance 4886=check_file_1 488d=check_file_2 4894=store_most
    48a0=store_title_picture
Save_CountCompletion: 48d4=next_level 48e9=next_boss 48f4=advance 48fd=count_galleon
""",
    0x50: """
Fishing_Start: 400f=wait_not_vblank 4015=wait_vblank 4026=fill 403c=copy
    404a=wait_not_vblank_2 4050=wait_vblank_2
Fishing_LinkGame: 40c3=wait_not_vblank 40c9=wait_vblank 40d5=use_external_clock 40ea=main_loop
    40f2=wait_not_vblank_2 40f8=wait_vblank_2 4102=wait_vblank_end 410a=check_end
    4130=game_over 4168=compare_scores 419e=won 41a3=tied 41a8=lost 41ab=return_result
Fishing_OnePlayerGame: 41d5=wait_not_vblank 41db=wait_vblank 41e8=fill 4212=main_loop
    4218=wait_not_vblank_2 421e=wait_vblank_2 4228=wait_vblank_end 4230=check_meter
    4252=game_over 4289=return_score
Fishing_InstallRuntime: 42af=copy
Fishing_LinkFrame: 4330=role_bb 4390=begin_frame
Fishing_CheckScore5Million: 44a1=passed_5_million
Fishing_LinkCheckEnd: 44bd=own_game_ended 44c5=both_ended 44da=done
Fishing_LinkDrainMeter: 44e4=not_empty 44f0=drain_one
Fishing_InitSound: 45a4=fill_wave_ram
Fishing_ClearCatchList: 46d1=fill
Fishing_Init: 4899=one_player 48bf=init_rows 48ff=wait_not_vblank 4905=wait_vblank
Fishing_LinkSendState: 493a=buffer_a 493d=build_packet 4974=add_byte
Fishing_LinkReceiveState: 4993=packet_arrived
Fishing_LinkCheckPacket: 4a04=add_byte 4a1d=bad_packet 4a22=done
Fishing_LinkVBlankWork: 4a51=stop_sample 4a5a=flip_tile_buffer
Fishing_VBlankWork: 4aa0=stop_sample 4aa9=flip_tile_buffer
Fishing_MoveRod: 4dd9=move_right 4df9=stop_at_edge
Fishing_MoveHook: 4e39=move_right 4e45=check_y_speed 4e62=move_up 4e6f=going_down
    4e80=move_down 4e8d=stop_at_limit
Fishing_ScrollWater: 4ede=scroll_back 4f0b=turn_round 4f11=bob_up_and_down
Fishing_AnimateFish: 4f4e=check_slot 4f65=next_slot
Fishing_UpdateHookedFish: 4f76=update_fish 4f80=check_slot 4f92=next_slot
Fishing_UpdateHookedOne: 4fbe=move_right 4fcd=check_y_speed 4ff2=move_down
Fishing_MoveFish: 5019=check_slot 5049=move_left 505c=check_gone 506f=still_swimming
    5073=check_count 5075=next_slot
Fishing_LinkStartCombo: 50aa=check_partner_combo
Fishing_HookPhysics: 523a=going_down 5265=going_up 5286=at_top 5295=back_at_surface
    52b4=clear_timer 52c7=facing_left 52d0=full_speed
Fishing_ReelInHookedFish: 5337=reel_in_fish 533f=check_slot 534b=next_slot
Fishing_ReelInOne: 53ac=go_right 53d7=full_x_speed 53e3=check_y_direction 5403=falling
    5428=not_caught 5453=rising 5478=at_top 5481=remove_fish 5492=full_y_speed
Fishing_IsInRect: 54ab=check_right 54b6=check_y 54c2=inside
Fishing_ReelHook: 54f8=go_right 551f=full_x_speed 5529=check_hook_state 5533=read_buttons
    5550=check_down 5565=slow_down 557d=stop 5581=speed_up 55a1=check_low_byte
    55a7=full_y_speed 55ab=store_speed
Fishing_Input: 55e9=cast_left 55f6=play_cast_sample 5605=check_left 562c=turn_left
    5634=turn_enguarde_left 5649=check_right 566f=turn_right 5677=turn_enguarde_right
    568a=slow_down 56a2=stop 56a6=speed_up 56c6=check_low_byte 56cc=full_speed
    56d0=store_speed
Fishing_CheckHookOnFish: 56ea=check_slot 5721=not_hooked 5722=check_count 572a=next_slot
    572f=disarm_hook
Fishing_FishHitbox: 57bb=kinds_1_to_3 57cf=kind_4 57e3=kind_5 57f7=kind_6
Fishing_FindFreeFishSlot: 5813=next_slot
Fishing_SetFishType: 5835=kind_1 583f=kind_1_left 5845=kind_2 584f=kind_2_left 5855=kind_3
    585f=kind_3_left 5865=kind_4 586f=kind_4_left 5875=kind_5 587b=kind_6
Fishing_SpawnFish: 588d=spawn 58ea=from_right 58ec=set_position
Fishing_CheckNextLevel: 594b=next_level 59a2=level_3 59b3=level_5
Fishing_Compare32: 59cd=compare_c 59d6=compare_d 59de=compare_e
Fishing_DrawMeter: 5a04=fill 5a08=last_tile 5a15=empty_tile
Fishing_DrawLinkMeter: 5a3b=fill 5a3f=last_tile 5a4c=empty_tile
Fishing_ScoreCatch: 5b59=no_combo 5b5e=link_game 5b91=no_link_combo 5b94=add_kind_1
    5bbc=add_kind_2 5be4=add_kind_3 5c0c=add_kind_4 5c34=subtract_kinds_5_6 5c61=add_to_score
    5cc8=clear_catch
Fishing_PointsByType: 5cd6=next_fish 5cf4=empty_slot 5cf8=kind_1 5d0a=kind_2 5d1c=kind_3
    5d2e=kind_4 5d40=kind_5 5d58=kind_6
Fishing_AddToMeter: 5d83=meter_full 5d89=meter_empty
Fishing_CheckCombo: 5da5=check_kind_2 5db8=check_kind_3
Fishing_ComboByCount: 5dd7=full_combo 5de9=two_fish 5df7=store_combo 5dfc=three_fish
    5e0f=keep_rest
Fishing_DrawComboText: 5e32=no_letters 5e41=one_letter 5e51=two_letters 5e61=three_letters
    5e71=four_letters 5e81=all_letters
Fishing_ComboTextTimer: 5ea0=time_up
Fishing_IsPointInBox: 5ead=check_right 5eb2=check_top 5eb7=check_bottom
Fishing_PlayMeterSample: 5ed6=sample_due 5eee=drain_meter 5f0c=done 5f0e=meter_empty
Fishing_CheckEnd: 5f27=game_over 5f29=still_fishing 5f35=sample_due 5f4d=drain_meter 5f6b=done
    5f6d=meter_empty
Fishing_AnimateWater: 5fa4=step_anim_1 5fb8=set_tiles_1 5fc5=count_anim_2 5fd1=step_anim_2
    5fe5=set_tiles_2 5fea=count_anim_3 5ff5=step_anim_3 6009=set_tiles_3
Fishing_BlinkMessage: 6044=blink 606a=first_text 6076=stop_blinking
Fishing_FadeIn: 6091=fade
Fishing_FadeOut: 60a7=fade
Fishing_ClearRestOfOAM: 60b4=fill
Fishing_FindButton: 61c7=found
Fishing_SetDoubleSpeed: 61e2=restore_interrupts
Fishing_InitLCD: 6219=copy
Fishing_ClearWRAM: 6229=clear
Fishing_ClearVRAM: 623b=clear_bank_0 624a=clear_bank_1
Fishing_ClearHRAM: 625c=fill
Fishing_ClearOAMBuffer: 6267=fill
Fishing_OAMDMA_Code: 6272=delay
Fishing_HighestBitMask: 6299=bit_7 629c=bit_6 629f=bit_5 62a2=bit_4 62a5=bit_3 62a8=bit_2
    62ab=bit_1 62ae=bit_0
Fishing_RangeMask16: 62bc=low_byte_only
Fishing_InitRandomFromDIV: 62c5=copy 62d4=mix_seed
Fishing_InitRandom: 62ea=copy 62fa=mix_seed
Fishing_RandomRange: 63a6=try_again 63d0=in_range
Fishing_RandomRange16: 63e2=try_again 6403=in_range
Fishing_MultiplySigned: 6430=check_de_sign 6440=store_sign 6450=next_bit 6469=check_rest
    647a=apply_sign
Fishing_Multiply16: 64ab=next_bit 64c4=check_rest
Fishing_Multiply8: 64dd=bit_0_done 64e7=bit_1_done 64f1=bit_2_done 64fb=bit_3_done
    6505=bit_4_done 650f=bit_5_done 6519=bit_6_done
Fishing_Divide: 652b=bit_7_done 6532=bit_6_done 6539=bit_5_done 6540=bit_4_done
    6547=bit_3_done 654e=bit_2_done 6555=bit_1_done 655c=return_result
Fishing_IsWithin: 6570=within_below 6573=above 6578=within_above
Fishing_IsBelow: 6583=not_below
Fishing_LoadPalette: 65ce=bg_palette
Fishing_UploadOBJPalettes: 678b=copy
Fishing_UploadOBJPalettesN: 679d=copy
Fishing_UploadBGPalettesN: 67af=copy
Fishing_MultiplyFade: 67c0=bit_4_done 67c5=bit_3_done 67ca=bit_2_done 67cf=bit_1_done
    67d4=round
Fishing_ScalePalettes: 67da=next_palette 67dc=next_colour
Fishing_UnpackPalettes: 682c=next_colour
Fishing_FadePalettes: 6870=check_direction 6876=store_levels 687a=next_step 688c=brighter
    6895=show_step 68a6=wait_not_vblank 68ac=wait_vblank 68bd=last_step 68cd=wait_not_vblank_2
    68d3=wait_vblank_2
Fishing_FadeAllPalettes: 68ff=check_direction 6905=store_levels 6909=next_step 691b=brighter
    6924=show_step 6942=wait_not_vblank 6948=wait_vblank 695f=last_step 697c=wait_not_vblank_2
    6982=wait_vblank_2
Fishing_SubClamped: 69ab=below_limit
Fishing_AddClamped: 69c2=above_limit
Fishing_AnimTimer: 69db=store_count
Fishing_Animate: 6a3e=count_up 6a50=store_count
Fishing_DrawPauseWindow: 6b5e=wait_not_vblank 6b64=wait_vblank 6b7c=draw_paused
    6b90=next_sprite 6bae=next_letter
Fishing_DrawPauseText: 6bbb=wait_not_vblank 6bc1=wait_vblank 6bcc=clear_sprites
    6be3=first_line_selected 6bed=check_page 6c05=next_continue_sprite
    6c23=next_continue_letter 6c2c=draw_quit 6c41=next_quit_sprite 6c5f=next_quit_letter
    6c67=confirm_page 6c7b=next_question_sprite 6c99=next_question_letter 6ca2=draw_yes
    6cb7=next_yes_sprite 6cd5=next_yes_letter 6cde=draw_no 6cf3=next_no_sprite
    6d11=next_no_letter
Fishing_LinkDrawPauseWindow: 6d1f=wait_not_vblank 6d25=wait_vblank 6d3d=draw_paused
    6d51=next_sprite 6d6f=next_letter
Fishing_LinkDrawPauseText: 6d7c=wait_not_vblank 6d82=wait_vblank 6d8d=clear_sprites
    6da4=first_line_selected 6dae=check_page 6dca=next_continue_sprite
    6de8=next_continue_letter 6df1=draw_quit 6df4=wait_not_vblank_2 6dfa=wait_vblank_2
    6e1a=next_quit_sprite 6e38=next_quit_letter 6e40=confirm_page 6e43=wait_not_vblank_3
    6e49=wait_vblank_3 6e64=next_question_sprite 6e82=next_question_letter 6e8b=draw_yes
    6e8e=wait_not_vblank_4 6e94=wait_vblank_4 6eb4=next_yes_sprite 6ed2=next_yes_letter
    6edb=draw_no 6ede=wait_not_vblank_5 6ee4=wait_vblank_5 6f04=next_no_sprite
    6f22=next_no_letter
Fishing_DrawPauseCursor: 6f3a=first_line_selected 6f44=check_page 6f5f=wait_not_vblank
    6f65=wait_vblank 6f6c=colour_continue 6f87=wait_not_vblank_2 6f8d=wait_vblank_2
    6f94=colour_quit 6f9a=confirm_page 6fb0=wait_not_vblank_3 6fb6=wait_vblank_3
    6fbd=colour_yes 6fd8=wait_not_vblank_4 6fde=wait_vblank_4 6fe5=colour_no
Fishing_LinkWaitForPartner: 6fee=wait_to_pause 7028=wait_to_resume
Fishing_Pause: 7076=wait_not_vblank 707c=wait_vblank 7095=pause_loop 7098=wait_not_vblank_2
    709e=wait_vblank_2
Fishing_LinkPause: 70dd=wait_not_vblank 70e3=wait_vblank 7100=pause_loop 7119=packet_arrived
    7126=read_buttons 7129=wait_not_vblank_2 712f=wait_vblank_2
Fishing_PauseInput: 7173=check_start 7177=choose 7186=answered_no 7190=on_menu_page
    71a0=resume 71a2=check_up_down 71ac=switch_line 71b4=redraw
Fishing_LinkPauseInput: 71e1=check_start 71e5=choose 71f4=answered_no 71fe=on_menu_page
    720e=resume 7210=check_up 721e=check_down 722c=no_change 722e=redraw 7241=recolour_lines
Fishing_PartnerPaused: 725d=wait_not_vblank 7263=wait_vblank 7275=pause_loop
    7288=packet_arrived 7295=read_buttons 7298=wait_not_vblank_2 729e=wait_vblank_2
Fishing_DimForPause: 72c8=wait_not_vblank 72ce=wait_vblank 72db=fill
Fishing_UndimAfterPause: 72ed=wait_not_vblank 72f3=wait_vblank 7300=fill
Fishing_LinkDimForPause: 730f=wait_not_vblank 7315=wait_vblank 7322=fill
Fishing_LinkUndimAfterPause: 7334=wait_not_vblank 733a=wait_vblank 7347=fill
Fishing_PauseFade: 7368=undim
Fishing_SetUpPauseText: 73b1=english 7442=french 74d3=spanish 7564=italian 75f5=german
Fishing_TextToTiles: 7698=end_of_text
""",
    0x51: """
Fishing_LoadScreen: 4017=wait_not_vblank 401d=wait_vblank 403b=link_screen 4044=load_side_map
    4052=next_attribute_row 4058=wait_not_vblank_2 405e=wait_vblank_2 4066=copy
    4082=next_tile_row 4088=wait_not_vblank_3 408e=wait_vblank_3 4096=copy_2
Fishing_UploadScreenMap: 40b9=next_attribute_row 40bf=wait_not_vblank 40c5=wait_vblank
    40cd=copy 40e9=next_tile_row 40ef=wait_not_vblank_2 40f5=wait_vblank_2 40fd=copy_2
Fishing_LoadTiles: 4112=wait_not_vblank 4118=wait_vblank 4133=wait_not_vblank_2
    4139=wait_vblank_2 4154=wait_not_vblank_3 415a=wait_vblank_3 4175=wait_not_vblank_4
    417b=wait_vblank_4 4196=wait_not_vblank_5 419c=wait_vblank_5 41b7=wait_not_vblank_6
    41bd=wait_vblank_6
""",
    0x52: """
Fishing_AllocOAM: 40d4=store_low 40db=store_high
Fishing_AllocTileBuffer: 4101=store_high
Fishing_WriteSprites: 411c=next_sprite
""",
    0x55: """
HiScore_Start: 401e=copy 404c=wait_not_vblank 4052=wait_vblank 4063=fill
    406b=wait_not_vblank_2 4071=wait_vblank_2 408e=new_score 40e4=next_entry 411e=show_table
    4126=wait_not_vblank_3 412c=wait_vblank_3
HiScore_InsertScore: 416c=ranked 41e0=last_place
HiScore_FindRank: 422b=first_place 422e=second_place 4231=third_place 4234=fourth_place
    4237=fifth_place 423a=not_ranked
HiScore_CompareScore: 4246=compare_c 424f=compare_d 4257=compare_e
HiScore_LoadTable: 42bd=copy 42e1=unpack
HiScore_ScoresToTiles: 436c=next_byte
HiScore_SetChecksum: 4393=add_byte
HiScore_WriteCopy: 43a9=copy
HiScore_ReadCopy: 43b2=copy 43ce=add_byte 43ea=bad_copy
HiScore_LoadScreen: 4403=wait_not_vblank 4409=wait_vblank
HiScore_DrawTable: 442c=wait_not_vblank 4432=wait_vblank
HiScore_UploadMap: 458b=next_attribute_row 4591=wait_not_vblank 4597=wait_vblank 459f=copy
    45bb=next_tile_row 45c1=wait_not_vblank_2 45c7=wait_vblank_2 45cf=copy_2
HiScore_LoadTiles: 45e4=wait_not_vblank 45ea=wait_vblank 4605=wait_not_vblank_2
    460b=wait_vblank_2 4626=wait_not_vblank_3 462c=wait_vblank_3 4647=wait_not_vblank_4
    464d=wait_vblank_4
HiScore_FadeIn: 4681=fade
HiScore_FadeInAll: 46b0=fade
HiScore_EnterName: 46d4=wait_not_vblank 46da=wait_vblank 472c=wait_not_vblank_2
    4732=wait_vblank_2 474e=fill
HiScore_EnterName_Loop: 4757=wait_not_vblank 475d=wait_vblank
HiScore_EnterName_Input: 47a6=next_letter 47aa=check_down 47c4=previous_letter 47c9=check_left
    47da=cursor_left 47de=place_cursor_left 47f3=check_right 4805=cursor_right
    4809=place_cursor_right
HiScore_InstallRuntime_Code: 4831=copy
""",
    0xf0: """
FE_OAMDMA_Code: 401c=delay
FE_HDMAAcrossBanks: 4069=crosses_bank 4092=send_second_part 4095=wait_frame
    40ab=send_first_part 40ae=wait_frame_2 40bc=in_one_bank 40c2=wait_frame_3
FE_FarCopy_Code: 40f6=copy
FE_ClearPalettes: 41ec=wait_frame 41f3=fill 41fc=fill_2
FE_FadeToTargetPalettes: 4215=wait_frame
FE_FadeIn: 4231=next_level 4247=wait_frame
FE_FadeOut: 425b=next_level 4271=wait_frame
FE_UnpackPalettes: 4288=next_color
FE_ReadPalettesFromHW: 42b0=wait_frame 42c3=next_bg_byte 42d3=next_obj_byte
FE_StepChannelTowards: 4316=clamp_to_target 4317=store_lowered 431a=step_up 4321=store_raised
    4324=already_there
FE_FadePaletteStep: 4333=next_color 4343=store_red 4349=step_green 4356=store_green
    435c=step_blue 4369=store_blue 436f=pack_color
FE_ScalePalettes: 4399=next_color 43ab=red_bit_3 43b0=red_bit_2 43b5=red_bit_1 43ba=red_bit_0
    43bf=red_scaled 43d3=green_bit_3 43d8=green_bit_2 43dd=green_bit_1 43e2=green_bit_0
    43e7=green_scaled 43fb=blue_bit_3 4400=blue_bit_2 4405=blue_bit_1 440a=blue_bit_0
    440f=blue_scaled
FE_ReadJoypadPressed_Link: 4579=wait_vblank 458e=delay
FE_WaitForButton: 45bf=wait_press 45c2=wait_frame
FE_RandomBelow: 4610=shrink_mask 4617=draw_number
FE_SeedRandom: 4649=store_seed
FE_Multiply: 4662=bit_1 466b=bit_2 4674=bit_3 467d=bit_4 4686=bit_5 468f=bit_6 4698=bit_7
    46a1=return_product
FE_Divide: 46ad=bit_6 46b4=bit_5 46bb=bit_4 46c2=bit_3 46c9=bit_2 46d0=bit_1 46d7=bit_0
    46de=return_quotient
FE_WaitFrames: 46e8=wait_frame
FE_InitLineStep: 4716=check_dy 4720=pick_kind 473c=x_major 474a=horizontal 4752=vertical
    475a=diagonal
FE_LineStep: 4778=horizontal 477c=vertical 4781=diagonal 4785=x_major 4795=y_major
FE_LoadPictureMap: 47bc=tiles_only 47c9=move_tile
FE_CopyPictureMap: 4806=next_attr_row 480a=copy_attr_row 4823=next_tile_row 4827=copy_tile_row
    484e=copy_unique_attrs 4869=copy_unique_tiles
FE_LoadPictureForPrinter: 492a=next_row 492d=next_cell 494d=copy_inverted 4962=count_cell
    4992=next_unique_tile 4995=copy_unique_inverted 49ad=check_wram_end 49b9=count_unique_tile
FE_UploadBGMap: 49ff=wait_frame
FE_UploadBGMap9C00: 4a29=wait_frame
FE_DrawSpriteAnim: 4fd2=stepped_flip 5005=fixed 5039=done 503c=stepped_flip_attrs
    507b=fixed_attrs 50ba=stepped_attrs
FE_PlaceSpritesFixed: 5107=next_sprite 5130=oam_full
FE_PlaceSpritesStepped: 514b=next_sprite 5174=oam_full
FE_AddSpriteAttributes: 518d=next_sprite
FE_PlaceSpritesSteppedFlip: 51b8=unflipped 51bb=next_unflipped 51e5=flip_x 51ec=next_flipped_x
    5217=oam_full 5222=flip_y 5229=next_flipped_y 5254=flip_both 525f=next_flipped_both
FE_FarCopySprites_Code: 529a=copy
FE_ClearOAM: 52da=fill
FE_DrawText: 6b2f=next_column 6b32=new_line 6b3e=done
FE_DrawTextOnMap: 6b6a=next_char 6ba2=next_column 6ba5=new_line 6bb0=done
FE_DrawBox: 6bde=top_edge 6bfb=next_row 6c0d=fill_row 6c3e=bottom_edge
""",
    0xf1: """
FE_Main: 40d5=main_loop 40e1=run_crosshair
FE_ShowCrankyUnlocked: 41f1=wait_frame 4235=wait_message 4238=wait_frame_2 4272=wait_frame_3
    42b8=wait_message_2 42b9=wait_not_vblank 42c0=wait_vblank
FE_LoadGradientColours: 4304=copy
FE_ClearGradientColours: 4311=fill
FE_SetGradientColoursWhite: 431d=fill
FE_SetBGPalettesWhite: 4329=fill
FE_SetOBJPalettesWhite: 4335=fill
FE_LoadMenuOBJPalettes: 4342=copy
FE_ClearFirstTile: 43ad=wait_frame 43b9=fill
FE_LoadMenuFont: 43cd=wait_frame
FE_FadeInScreen: 43f9=next_level 442b=wait_frame
FE_FadeOutScreen: 4458=next_level 448a=wait_frame
FE_FadeOutScreen_NoInput: 44c7=next_level 44f1=wait_frame
FE_FadeOutScreenSlow: 452e=next_level 4560=wait_frame
FE_FadeInScreenSlow: 458a=next_level 45bc=wait_frame
FE_FadeToWhite: 461d=wait_frame
FE_FadeToColours: 465f=fade_step 4679=wait_frame 468a=wait_frame_2
FE_FadeToColoursWithGradient: 46bb=fade_step 46e3=wait_frame
FE_FadeToColoursSlow: 470f=fade_step 4729=wait_frame 4746=wait_frame_2
FE_GetRingItemPosition: 483f=pick_table 4854=not_four_items
FE_DrawMenu: 488a=wait_frame
FE_MenuInput: 48c9=check_b
FE_TurnRingRight: 48d9=next_item 48f4=turn_step 4901=store_angle 4917=store_item
FE_IsRingItemHidden: 4933=read_rule 4942=run_rule
FE_HideIfFileNotFinished: 49b1=check_file 49be=test_finished
FE_HideOptionsUntilFinished: 49e3=a_file_finished 49f3=dk_barrels_item
FE_RingRuleCommon: 4a0d=test_finished 4a21=show
FE_HideUnusedFile: 4a73=test_used
FE_HideUsedFile: 4a86=test_used
FE_TurnRingLeft: 4a8f=next_item 4aaa=turn_step 4ab7=store_angle 4acb=store_item
FE_DrawMenuTurning: 4aff=wait_frame
FE_LoadRing: 4b81=load_parent
FE_SetSaveFileIcons: 4ba2=check_second_file 4bae=check_third_file
FE_SelectRingItem: 4c2f=cycle_title_option 4c41=store_title_option 4c4e=toggle_option
    4c70=set_language
FE_BackToParentRing: 4cd1=read_item_steps
FE_SoundTest: 4d92=main_loop 4db6=wait_frame 4dbe=leave
FE_SoundTest_Play: 4dd0=read_entry 4de0=request_sound
FE_SoundTest_Previous: 4def=store_effect
FE_SoundTest_Next: 4dff=store_effect
FE_CopyTo_Confirm: 501d=copy 5030=get_dest_summary 503d=copy_summary 505f=show_files
FE_EraseFile_Confirm: 509d=fill 50ae=clear_summary 50d9=update_icons 50df=show_files
FE_ClearModeOptions: 5129=check_finished
FE_DrawRingLabel: 51b5=wait_frame
FE_ClearBGMap: 51d6=clear_cell 51ef=wait_frame
FE_DrawSaveFileInfo: 5274=draw_info
FE_DrawRingLabelPicture: 536b=next_row 536e=next_cell
FE_DrawRingExtras: 5425=save_files_ring 545b=file_used 545f=options_ring 54ad=title_item
LoadLanguageWordTiles: 54ed=wait_frame
FE_AskSure: 5523=wait_frame
FE_AskSure_FromF2: 5591=wait_frame
FE_DrawYesNo: 565b=wait_frame
FE_YesNoInput: 5693=wait_frame
FE_InstallInterruptHandlers: 56ec=copy 56fa=copy_2 5708=copy_3 5716=copy_4 5724=copy_5
    5732=copy_6 5740=copy_7 574e=copy_8 575c=copy_9
FE_ViewItems: 5a48=wait_frame
FE_LoadViewItemsScreen: 5b61=wait_frame 5b73=wait_frame_2
FE_CopyTileRows: 5b9d=copy_tile
FE_ViewItems_ScrollIn: 5bb5=scroll_step
FE_ViewItems_ScrollOut: 5be1=scroll_step
FE_ViewItems_DrawItems: 5c1e=draw_items 5c3f=draw_rest 5c51=wait_frame
FE_ViewItems_DrawItem: 5c7a=add_scroll 5c9f=next_item
FE_ViewItems_LoadPalettes: 5cd9=copy
FE_Printer_SendPacket: 5dc9=send 5dea=wait_sent 5e08=done 5e0b=retry
FE_Printer_DecodeStatus: 5e20=check_device_id 5e2b=check_packet_error 5e35=check_low_battery
    5e3f=check_other_error 5e49=check_paper_jam 5e53=check_printing 5e5d=check_checksum_error
FE_Printer_DecodeStatus2: 5e7b=no_error
FE_Printer_SendData: 5e91=next_packet
FE_Printer_CopyAcrossWRAMBanks: 5f2d=copy 5f3e=count_byte
FE_Printer_Checksum: 5f99=add_data 5fa6=got_sum
FE_PrinterSerial_Code: 5fc8=read_device_id 5fd2=send_next
FE_FarCopyBankSwitching_Code: 6021=copy 6034=count_byte
FE_SetDoubleSpeed_F1: 6060=restore_interrupts
FE_WaitVBlankTimer: 60af=wait_timer
FE_Multiply16: 60ce=check_de_sign 60de=store_sign 60ee=next_bit 6107=shift 6118=apply_sign
FE_WriteScreen: 6148=next_attr_row 614b=copy 6165=next_tile_row 6168=copy_2
FE_OrMapRect: 6180=next_or_row 6185=or_row 619c=next_add_row 61a1=add_row
FE_FillMapRect: 61b9=next_row 61bb=fill_row 61d0=next_row_2 61d2=fill_row_2
FE_IsPointInRect: 620b=check_right 6210=check_top 6215=check_bottom
FE_DelayLoop: 6237=delay
FE_PrintWRAMImage: 6298=print_failed 62a5=wait_print 62b4=wait_timer
FE_PrintPicture: 6320=print_failed 632d=wait_print 6337=poll_printer 6349=check_timer
FE_PrintStickerPage: 636e=next_part 63f0=poll_printer 6402=check_timer 6412=poll_printer_again
    6424=check_timer_again 6435=print_failed 6445=wait_last_part 644f=poll_last_part
    6461=check_last_timer
FE_SetPrintDarkness: 6479=valid
FE_GetPrintDarkness: 648e=check_level 6498=found
FE_Printer_ShowError: 64c0=store_text
FE_StickerBook: 7097=wait_frame
FE_StickerBook_PrintMenu: 71d8=open_darkness 71de=print 7243=close_box
FE_StickerBook_Browse: 7282=wait_frame
FE_StickerBook_ReadInput: 72b5=check_buttons 72cc=wait_frame
FE_MenuCursorNext: 72ef=wait_frame
FE_MenuCursorPrevious: 7329=first_page 734b=last_page
FE_StickerBook_ShowPage: 7397=wait_frame
FE_StickerBook_SelectSticker: 742a=wait_frame
FE_StickerBook_OpenOptions: 7472=wait_frame
FE_StickerBook_OpenDarkness: 749d=wait_frame
FE_StickerBook_OpenPrint: 74c7=wait_frame
FE_StickerBook_OpenSend: 74f1=wait_frame
FE_DrawSubMenu: 7561=next_option 7581=next_shadow 759c=wait_frame
FE_SlideMenuSpritesLeft: 75b8=slide_step 75c2=wait_frame 75ca=next_sprite
FE_SlideMenuSpritesRight: 75d9=slide_step 75e3=wait_frame 75eb=next_sprite
FE_LoadStickerFrameTile: 770e=wait_frame
FE_StickerBook_SendIR: 775c=failed
FE_StickerBook_ReceiveIR: 77b3=wait_frame
FE_StickerBook_IsStickerFound: 77f1=next_part 7801=missing
FE_StickerBook_UnlockReceived: 7832=next_part
FE_SetBitN_Body: 789c=set_bit7
FE_TestBitN_Body: 78cf=test_bit7
FE_IR_Receive: 78e0=try_handshake
FE_IR_Send: 796a=try_handshake
FE_StickerBook_DrawStickers: 79bd=next_sticker 79c7=next_part 79d4=count_part
FE_StickerBook_DrawSticker: 7a16=next_cell 7a42=wait_frame
FE_StickerBook_ScrollUp: 7a7d=wait_frame
FE_StickerBook_ScrollDown: 7aab=wait_frame
FE_LoadPictureRow: 7b55=has_attributes 7b59=add_tile_offset
FE_CopyPictureRowTiles: 7b96=got_dest
FE_LanguageSelect_Input: 7d15=check_left 7d23=check_select 7d32=draw
FE_LanguageSelect_Draw: 7d97=wait_frame
""",
    0xf2: """
FE_Alphabet: 4033=wait_frame
FE_Alphabet_Loop: 412a=check_open_menu 4139=check_right
FE_Alphabet_DrawArrows: 4188=upload_sprites 418b=wait_frame
FE_Alphabet_Next: 41ad=store_letter
FE_Alphabet_Previous: 41be=store_letter
FE_Alphabet_ShowLetter: 41ec=wait_frames 41ef=wait_frame
FE_Alphabet_OpenMenu: 4204=wait_frame 4222=wait_frame_2 426f=close_menu
FE_Alphabet_OpenPrintMenu: 4294=wait_frame 42b5=read_choice
FE_Alphabet_Print: 433f=close_box
FE_ClearBGMap9C00AndTiles: 435a=wait_frame 436e=wait_frame_2
FE_ClearBGMap9C00_Loop: 438a=wait_frame 4392=fill
FE_MakeFlag: 4406=wait_frame
FE_MakeFlag_DrawCursor: 45ca=hide_caret
FE_MakeFlag_TypeKey: 4650=go_to_line_2 4655=type_line_2 466c=line_2_full
FE_MakeFlag_DeleteCharacter: 469a=go_to_line_1 469e=delete_line_1
FE_MakeFlag_DrawKeyboard: 47ac=wait_frame
FE_MakeFlag_Menu: 47cf=main_loop
FE_MakeFlag_MenuInput: 481c=poll_input
FE_PrintMenuInput: 4890=check_up 48a1=wait_frame
FE_PrintMenuNext: 48dd=wait_frame
FE_LoadMenuFrameTiles: 495b=wait_frame
FE_SlideSpritesRight: 496a=slide_step 496f=next_sprite 497a=wait_frame
FE_ShiftSpritesX: 499b=next_sprite
FE_MakeFlag_DarknessMenu: 49e3=shift_sprites 49e9=wait_frame
FE_MakeFlag_PrintMenu: 4a5c=has_text 4a6f=wait_frame 4acf=wait_frame_2
FE_SlideSpritesLeftScroll: 4b39=slide_step 4b43=wait_frame 4b4b=next_sprite
FE_SlideSpritesRightScroll: 4b66=slide_step 4b70=wait_frame 4b78=next_sprite
FE_MakeFlag_OpenDarkness: 4ba6=wait_frame
FE_MakeFlag_OpenPrintChoice: 4bf2=wait_frame
FE_MakeFlag_BorderMenu: 4c4f=check_b
FE_MakeFlag_DrawBorderChoice: 4c91=upload_sprites 4c94=wait_frame
FE_MakeFlag_BorderLoop: 4cd2=wait_frame 4d0e=wait_frame_2
FE_TurnChoiceRight: 4d9d=turn_step 4daa=store_angle 4dc0=store_choice
FE_TurnChoiceLeft: 4de7=turn_step 4df4=store_angle 4e08=store_choice
FE_MakeFlag_PrintBanner: 4ff9=next_strip
FE_MakeFlag_SetUpLines: 5041=only_line_1 5056=only_line_2 506b=line_1_empty
FE_ScrollBannerBuffer: 5098=copy
FE_MakeFlag_PrintNextStrip: 50df=end_without_border 5104=end_banner
FE_DrawBannerText: 52db=next_letter 52f3=space
FE_BannerHasRoom: 530b=no_room
FE_DrawBigLetter: 5388=next_row 538c=next_tile
FE_CopyBannerPieceRows: 555f=next_row
FE_IR_Init: 676b=delay 6789=single_speed
FE_IR_LightOn: 67ab=delay
FE_IR_LightOff: 67b2=delay
FE_IR_SendBytes: 68b4=next_byte 68cf=no_carry 68d2=next_bit 68e7=send_zero 68f5=bit_sent
    6904=byte_sent 6906=send_end
FE_IR_ReceivePacket: 697a=send_status
FE_IR_ReceiveBytes: 69b8=next_byte 69bf=next_bit 69d3=got_zero 69d7=count_bit 69e9=store_byte
    69fd=no_carry 6a00=byte_stored 6a02=receive_end
FE_IR_Delay: 6a1f=delay_more
FE_LinkFishingResults: 6a70=wait_frame 6a97=tied 6ab4=lost 6adc=lost_as_player_2 6af1=won
    6b19=won_as_player_2 6b2c=show_result 6b3e=flash_text 6b41=wait_frame_2
FE_BonusGameResults: 6b7c=wait_frame 6bc1=flash_text 6bc4=wait_frame_2 6be2=read_joypad
FE_DrawScore: 6bfc=next_byte
FE_LinkGameResults: 6c74=wait_frame 6c89=load_screen 6ca9=run_result
FE_LinkResult_CompareBody: 6cc0=tied 6cd2=won 6ce4=lost 6cf4=show_result 6d07=flash_text
    6d0b=wait_frame 6d29=read_joypad
FE_LinkResult_GameOverBody: 6d67=flash_text 6d6a=wait_frame 6d88=read_joypad
FE_LinkResult_TwoScoresBody: 6da6=compare_low_byte 6dae=tied 6dc9=lost 6dee=lost_as_player_2
    6dfc=won 6e21=won_as_player_2 6e2d=show_result 6e3f=flash_text 6e42=wait_frame
FE_LinkResult_ZeroBody: 6e72=check_de 6e7a=both_win 6e8f=both_lose 6ea2=show_result
    6eb4=flash_text 6eb7=wait_frame
FE_RestartFrontEnd: 703a=wait_frame
FE_Link: 70e0=wait_frame 71c0=check_role 7205=wait_exchange 7214=wait_not_vblank
    721b=wait_vblank 7268=start_cranky
FE_Link_ShowScreen: 761c=wait_message 761d=wait_not_vblank 7624=wait_vblank
FE_LinkMenu_Input: 7675=check_left 7683=check_select
FE_LinkMenu_Select: 7728=draw_label 7731=view_items
FE_LinkMenu_Back: 7752=leave_link
FE_Link_WaitForPartner: 77cc=wait_vblank 7804=start_pressed 7814=wait_serial
FE_Link_ExchangeByte: 78b1=send_byte 78b6=delay 78c4=wait_serial 78d9=no_reply
""",
    0xf5: """
Cranky_HDMAAcrossBanks: 410f=one_bank 4116=upload
Cranky_InstallSpriteCopy: 41ec=copy
Cranky_ClearPalettes: 420f=fill 4218=fill_2
Cranky_FadeIn: 4230=next_level
Cranky_FadeOut: 4260=next_level
Cranky_FarCopySprites_Code: 44a7=copy
Cranky_UndimAfterPoster: 4527=next_level
Cranky_DimForPoster: 4558=next_level
Cranky_UndimBackground: 458a=next_level
Cranky_DimBackground: 45c3=next_level
Cranky_ResetState: 46a2=fill 46af=fill_2
Cranky_ClearGradient: 46c0=fill
Cranky_SetUpLinkGame: 46d7=jump_to_entry
Cranky_SetUpGame: 47c5=jump_to_entry
Cranky_LoadBackground: 495c=read_pointer
Cranky_LoadFont: 4984=wait_not_vblank 498b=wait_vblank
Cranky_DrawScreen: 49d5=wait_not_vblank 49dc=wait_vblank 4a1d=wait_not_vblank_2
    4a24=wait_vblank_2
""",
    0xfe: """
CrosshairCrankyLink: 4006=set_up 4041=wait_not_vblank 4048=wait_vblank
CrankyModeToGame_Unused: 40b9=read_game
Cranky_LinkLoop: 414d=wait_not_vblank 4154=wait_vblank
CrankyModeToGame: 41c0=read_game
Cranky_OnePlayerLoop: 41fb=wait_not_vblank 4202=wait_vblank
Cranky_CheckWon: 4323=wait_other_end 437f=wait_not_vblank 4386=wait_vblank 43b5=link_quit
    43ba=wait_other_quit 43d7=wait_not_vblank_2 43de=wait_vblank_2
CrankyShowInstructions: 444e=wait_button 4456=wait_not_vblank 445d=wait_vblank
Cranky_WinEffect: 44b8=jump_to_entry
Cranky_GalleonGunner_WinEffectBody: 451e=next_frame
Cranky_LoseEffect: 456f=jump_to_entry
Cranky_TallyBonus: 459a=more_to_take 45a3=next_frame 45fb=wait_other_end
Cranky_AreActorsGone: 4614=next_actor
Cranky_Input: 4686=check_start 46bd=set_target 46c7=check_other_shot
Cranky_CursorUp: 46e1=read_neighbour 46e9=role_bb 46f3=read_neighbour_2
Cranky_CursorDown: 470b=read_neighbour 4713=role_bb 471d=read_neighbour_2
Cranky_CursorLeft: 4739=read_neighbour 4741=role_bb 474b=read_neighbour_2
Cranky_CursorRight: 4767=read_neighbour 476f=role_bb 4779=read_neighbour_2
Cranky_Shoot: 47ec=jump_to_entry 47ed=no_ammo
Cranky_Shoot_BuddiesBeware_Body: 4819=check_plugged 4828=set_timer
Cranky_Shoot_BarrelOKremlings_Body: 4865=check_actor 4893=add_points 48aa=next_actor
Cranky_Shoot_Wanted_Body: 48d8=check_actor 491f=hit_wanted 4932=next_actor
Cranky_Shoot_Kremlings_Body: 49e0=check_actor 4a01=check_kremling_target
    4a35=check_kong_target 4a63=next_actor
Cranky_Shoot_GalleonGunner_Body: 4ab2=shut_port 4ac4=plug_port 4ace=show_plugged
Cranky_SpawnHitEffect: 4afb=read_position 4b98=jump_to_entry 4b99=no_ammo
Cranky_LinkShoot_BuddiesBeware_Body: 4bc2=check_plugged 4bd1=set_timer
Cranky_LinkShoot_BarrelOKremlings_Body: 4c0b=check_actor 4c39=add_points 4c50=next_actor
Cranky_LinkShoot_Wanted_Body: 4c78=check_actor 4cb9=hit_wanted 4ccd=next_actor
Cranky_LinkShoot_Kremlings_Body: 4d71=check_actor 4d92=check_kremling_target
    4dc6=check_kong_target 4df4=next_actor
Cranky_LinkReceiveShot: 4e0c=compare_shots 4e12=new_shot 4e28=find_handler 4e36=jump_to_entry
Cranky_LinkHit_BuddiesBeware_Body: 4e53=check_plugged 4e62=set_timer
Cranky_LinkHit_BarrelOKremlings_Body: 4e71=check_actor 4e92=next_actor
Cranky_LinkHit_Wanted_Body: 4ea1=check_actor 4ec4=next_actor
Cranky_LinkHit_Kremlings_Body: 4f53=check_actor 4f74=check_kremling_target
    4fa1=check_kong_target 4fc7=next_actor
Cranky_Reload: 4fe3=jump_to_entry
Cranky_GetTargetRecord: 5071=read_pointer
Cranky_GetOtherTargetRecord: 508d=read_pointer
Cranky_UpdateTargets: 50ab=jump_to_entry
Cranky_UpdateTargets_BuddiesBeware_Body: 50c8=check_target 50f4=check_last_hole
    50fd=next_target
Cranky_TestBitN: 5111=jump_to_entry
Cranky_TestBitN_Body: 513e=test_bit7
Cranky_ResBitN: 514c=jump_to_entry
Cranky_ResBitN_Body: 5179=res_bit7
Cranky_SetBitN: 5187=jump_to_entry
Cranky_SetBitN_Body: 51b4=set_bit7
Cranky_DrawCrosshair: 51da=role_66
Cranky_DrawCrosshairBlinking: 51fc=pick_frame 521f=pick_frame_2
Cranky_DrawCrosshairAt: 5241=read_offset 526b=read_offset_2
Cranky_BeginOAM: 529e=second_buffer
Cranky_CopyOAMBuffer: 5322=copy
Cranky_ClearOAMTileBank: 533a=next_sprite
Cranky_ShiftOAMTiles: 5349=next_sprite
Cranky_AnimateBackgroundTiles: 5362=read_game_tiles 5382=test_target_1 5394=test_target_2
    53a6=test_target_3 53b8=test_target_4 53ca=test_target_5 53dc=test_target_6
    53ee=test_target_7 53ff=find_target 5406=read_target 5416=read_source
Cranky_DrawAmmo: 5438=draw
Cranky_SubtractPoint: 54c7=dec_tens 54ce=dec_units
Cranky_DrawScore: 54f6=hundreds_up 54ff=check_tens 5517=tens_up 5520=check_units 5538=units_up
    5541=draw_digits
Cranky_SetAmmoIcon: 55c0=jump_to_entry
Cranky_DrawPlayerIcon: 55f5=role_bb
Cranky_TakePendingPoint: 5641=take_point
Cranky_PartnerPaused: 56b9=wait_other 56d0=unpause
Cranky_Pause: 5744=show_menu 57d8=unpause
Cranky_PauseLoop: 580e=wait_button
Cranky_PauseNext: 583d=set_item
Cranky_PausePrevious: 5853=set_item
Cranky_PauseShowCursor: 5865=read_first_sprite 5876=read_sprite_count 5879=fill
Cranky_PauseHideCursor: 589d=read_first_sprite 58ae=read_sprite_count 58b1=fill
Cranky_PauseSetItem: 58d3=store_first_sprite 58dd=store_sprite_count
Cranky_DrawPauseText: 58eb=read_text_list 58f5=read_text 5907=next_letter 5923=read_tile
    5932=end_of_text
Cranky_SetPausePalettes: 5953=copy
Cranky_ClearPauseScreen: 5961=fill
Cranky_FlashScreen: 59ec=fill 5a04=restore_palettes
Cranky_HandleRemoteEvent: 5a38=jump_to_entry
Cranky_RemoteEvent_BuddyFell: 5a46=check_actor 5a57=found_actor 5ab5=flag_linked_actor
Cranky_RemoteEvent_TargetHit: 5acf=add_hit
Cranky_DrawTargets: 5aeb=read_targets 5afe=draw_target 5b0b=next_target 5b0f=draw_ammo
    5b1c=wait_not_vblank 5b23=wait_vblank 5b32=wait_not_vblank_2 5b39=wait_vblank_2
    5b48=wait_not_vblank_3 5b4f=wait_vblank_3 5b5e=wait_not_vblank_4 5b65=wait_vblank_4
    5b74=wait_not_vblank_5 5b7b=wait_vblank_5 5b8a=wait_not_vblank_6 5b91=wait_vblank_6
    5ba0=wait_not_vblank_7 5ba7=wait_vblank_7 5bb6=wait_not_vblank_8 5bbd=wait_vblank_8
Cranky_DrawTarget: 5bf4=first_tile 5bf5=next_row 5bf7=next_tile
Cranky_LoadPalettes: 5c1b=set_destination 5c20=next_palette 5c2e=copy_palette 5c30=copy
Cranky_RunActors: 5cc2=type_ok 5ccd=jump_to_entry
Cranky_Actor_BuddiesBeware_Buddy: 5d1d=animate 5d3d=falling
Cranky_Actor_BuddiesBeware_Run: 5d8f=check_hole
Cranky_Actor_BuddiesBeware_AtHole: 5db9=check_plugged 5e34=flag_linked_actor 5e37=hole_plugged
    5e40=set_hole_timer
Cranky_Actor_BuddiesBeware_CheckRowEnd: 5e5d=moving_right 5e6b=end_of_row 5eac=set_flip
    5ebc=end_of_last_row
Cranky_Actor_BuddiesBeware_FindHole: 5eff=find_row 5f15=hole_number
Cranky_Actor_Barrel: 5f34=animate_back 5f69=remove 5f77=animate_forward
Cranky_Actor_Kremling_Arrive: 5fe1=count_down
Cranky_Actor_Kremling_Steal: 607d=add_hit 608c=free_target
Cranky_Actor_Kremling_Leave: 6116=move
Cranky_Actor_Kong_Arrive: 6197=other_kong
Cranky_Actor_GalleonPort: 6256=check_open 627d=next_port_frame 6289=port_open 62b3=fire
    62d1=lose 62e3=fill
Cranky_Actor_GalleonSpawnShot: 632b=read_position
Cranky_Actor_GalleonCannonball: 63f0=count_down
Cranky_Actor_Type18: 640d=jump_to_entry
Cranky_Type18_ReachedTop: 6718=store_speed
Cranky_Type18_ReachedBottom: 674c=store_speed
Cranky_AnimateActor: 67d2=forwards 67e8=store_frame
Cranky_MoveActor: 67ff=next_step 6805=add_speed
Cranky_MoveActorStep: 682e=jump_to_entry
Cranky_MoveActorDir_Body: 68a0=dir7
Cranky_DrawActors: 68b6=check_actor 68ce=next_actor
Cranky_FindFreeActor: 6915=check_eight 6934=keep_looking
Cranky_Spawn: 6945=jump_to_entry
Cranky_Spawn_BuddiesBeware_Body: 6979=check_spawn 6980=next_spawn 6990=read_order
    69ac=find_entrance 69b9=read_entrance 69c0=pick_kind 69e4=spawn_buddy 69f2=spawn_kremling
    6a00=spawn_other
Cranky_BuddiesBeware_CountActors: 6a13=check_actor 6a25=check_hidden 6a33=next_actor
Cranky_BuddiesBeware_SpawnOther: 6b70=moving_right 6b74=spawn_second
Cranky_Spawn_BarrelOKremlings_Body: 6c74=check_role 6c88=compare_spawned 6c8e=store_spawned
    6c94=count_down 6c9f=spawn 6cc9=read_kind
Cranky_BarrelOKremlings_SpawnBarrel: 6cdc=pick_target 6d0d=read_position
Cranky_Spawn_Wanted_Body: 6db1=check_escaped 6dc1=clear_escaped 6dc5=check_actors_gone
    6dfe=next_wave 6e12=read_level 6e20=read_poster 6e2f=read_wave 6e3e=spawn_wanted
    6e49=spawn_random 6e53=next_level 6e67=read_level_2 6e79=check_posters 6e7f=next_poster
    6e93=read_level_3 6ea1=read_poster_2
Cranky_Wanted_ShowPoster: 6ed7=wait_other 6eef=show 6f07=next_suspect 6f15=count_suspect
    6f19=next_frame
Cranky_Wanted_PosterFrames: 6f6c=next_frame
Cranky_Wanted_SpawnRandom: 6fba=pick_kind 6ffe=read_position
Cranky_Spawn_Kremlings_Body: 70a0=count_down 70ab=spawn 70d6=pick_target 7108=read_position
Cranky_Kremlings_SpeedUp: 71c2=check_mode 71d0=set_delay
Cranky_Kremlings_SpawnWave: 71f6=link_game 7221=pick_target 7253=read_position
Cranky_Spawn_GalleonGunner_Body: 7311=check_ports_left 7321=pick_port 733d=check_plugged
    735e=open_port 737d=next_wave
Cranky_GalleonGunner_PickPort: 73b7=pick_port 73d3=check_plugged 73e5=read_x 7439=move_right
Cranky_LinkPacket_Code: 74ce=next_byte 74d7=count_byte
Cranky_LinkSendPacket_Code: 74f3=start_transfer
Cranky_LinkExchangeByte_Code: 750d=send_byte 750f=delay 751d=wait_byte 7532=no_answer
Cranky_InstallLinkRoutines: 7562=copy 7570=copy_2 757e=copy_3 75ae=wait_other 75d3=other_ready
    75de=role_66 75e0=wait_not_vblank 75e7=wait_vblank
Cranky_LinkSendState: 76d4=write_state
Cranky_LinkReceiveState: 7760=copy 776a=no_packet 777a=wait_not_vblank 7781=wait_vblank
Cranky_LinkAndWaitVBlank: 77c0=wait_not_vblank 77c7=wait_vblank 77d2=wait_not_vblank_2
    77d9=wait_vblank_2
""",
}


def parse():
    """{(bank, address): (routine, name)}"""
    res = {}
    for bank, text in TEXT.items():
        routine = None
        for line in text.splitlines():
            if not line.strip():
                continue
            if not line.startswith(" "):
                routine, line = line.split(":", 1)
            for item in line.split():
                addr, name = item.split("=")
                key = (bank, int(addr, 16))
                assert key not in res, "label listed twice: %02x:%s" % (bank, addr)
                res[key] = (routine, name)
    return res


def names(scopes):
    """scopes: {(bank, address): routine} of the local labels that exist.
    Returns {(bank, address): name}, or stops with the entries that are stale."""
    table = parse()
    stale = ["%02x:%04x %s.%s" % (k + v) for k, v in table.items() if scopes.get(k) != v[0]]
    if stale:
        raise SystemExit("tools/locallabels.py names labels that are not there: " + ", ".join(stale))
    return {k: v[1] for k, v in table.items()}
