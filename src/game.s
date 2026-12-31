/**
 * FILE: game.s
 *
 * DESCRIPTION:
 * The whole game tied together: the player, the doors, the inventory, the
 * sounds and the textured prop models, run as one loop. x19 holds the Game
 * in most functions. A raylib structure passed by value is copied first,
 * because raylib may change its copy.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 31, 2026
 * UPDATE DATE: December 31, 2026
 */

.include "constants.s"                                // numbers with a name

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.text                                                 // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Play one sound.
 *
 * @details PlaySound takes a Sound by value, 40 bytes.
 *
 * @param   x0  sound
 * @retval  None
 */
game_play:
.game_play_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  ldp     q0, q1, [x0]                                // load first 32 bytes
  stp     q0, q1, [sp, #16]                           // copy them
  ldr     x9, [x0, #32]                               // load last 8 bytes
  str     x9, [sp, #48]                               // copy them
  add     x0, sp, #16                                 // sound copy
  bl      _PlaySound                                  // call function
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw a model turned about the up axis, at full size.
 *
 * @details This is DrawModelEx with a fresh copy of the model; the scale is
 *          the third vector and goes on the stack.
 *
 * @param   x0  model
 * @param   s0  place (s0 to s2)
 * @param   s3  angle about the up axis, in degrees
 * @param   w1  tint color
 * @retval  None
 */
game_model_ex:
.game_model_ex_Copy:
  stp     x29, x30, [sp, #-208]!                      // save frame and return address
  stp     x19, x20, [sp, #176]                        // save registers
  stp     d8, d9, [sp, #192]                          // save registers
  mov     x29, sp                                     // set the frame
  mov     w19, w1                                     // keep tint
  stp     s0, s1, [sp, #16]                           // keep place x, y
  stp     s2, s3, [sp, #24]                           // keep place z and angle
  mov     x1, x0                                      // source model
  add     x0, sp, #32                                 // room for the model copy
  mov     x2, #Model.size                             // bytes to copy
  bl      _memcpy                                     // call function
.game_model_ex_Draw:
  sub     sp, sp, #16                                 // room for the scale
  fmov    s0, #1.0                                    // load one
  stp     s0, s0, [sp]                                // scale x, y
  str     s0, [sp, #8]                                // scale z
  add     x0, sp, #48                                 // model copy
  ldp     s0, s1, [sp, #32]                           // place x, y
  ldp     s2, s6, [sp, #40]                           // place z and angle
  fmov    s3, wzr                                     // axis x = 0
  fmov    s4, #1.0                                    // axis y = 1
  fmov    s5, wzr                                     // axis z = 0
  mov     w1, w19                                     // tint
  bl      _DrawModelEx                                // call function
  add     sp, sp, #16                                 // free the room
  ldp     x19, x20, [sp, #176]                        // restore registers
  ldp     d8, d9, [sp, #192]                          // restore registers
  ldp     x29, x30, [sp], #208                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Open the window and ask for a steady sixty frames a second.
 *
 * @details 1600 by 900 with smooth edges; the mouse is taken.
 *
 * @param   None
 * @retval  None
 */
game_open_window:
.game_open_window_Start:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  mov     w0, #FLAG_MSAA_4X_HINT                      // smooth edges
  bl      _SetConfigFlags                             // call function
  mov     w0, #1600                                   // width
  mov     w1, #900                                    // height
  adrp    x2, game_title@PAGE                         // load page of title
  add     x2, x2, game_title@PAGEOFF                  // load address of title
  bl      _InitWindow                                 // call function
  mov     w0, #60                                     // frames a second
  bl      _SetTargetFPS                               // call function
  bl      _DisableCursor                              // call function
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Add mipmaps and anisotropic filtering to one texture, if it is
 *          real.
 *
 * @details A texture without an id is passed over.
 *
 * @param   x0  texture
 * @retval  None
 */
game_crisp_tex:
.game_crisp_tex_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep texture
  ldr     w9, [x19]                                   // load its id
  cbz     w9, .game_crisp_tex_Return                  // branch if there is no picture
  bl      _GenTextureMipmaps                          // call function
  ldr     q0, [x19]                                   // load texture
  str     q0, [sp, #32]                               // copy it
  ldr     w9, [x19, #16]                              // load its last 4 bytes
  str     w9, [sp, #48]                               // copy them
  add     x0, sp, #32                                 // texture
  mov     w1, #FILTER_ANISOTROPIC_16X                 // sharp at a slant
  bl      _SetTextureFilter                           // call function
.game_crisp_tex_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give every texture of a model mipmaps and anisotropic filtering.
 *
 * @details So the textures stay sharp at a distance.
 *
 * @param   x0  model
 * @retval  None
 */
game_crisp:
.game_crisp_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  mov     x29, sp                                     // set the frame
  ldr     x19, [x0, #Model.materials]                 // first material
  ldr     w20, [x0, #Model.materialCount]             // materials left
.game_crisp_Material:
  cmp     w20, #0                                     // any material left
  b.le    .game_crisp_Return                          // branch if not
  ldr     x21, [x19, #Material.maps]                  // first of its maps
  mov     w22, #MAP_COUNT                             // maps left
.game_crisp_Map:
  mov     x0, x21                                     // texture of this map
  bl      game_crisp_tex                              // call function
  add     x21, x21, #MaterialMap.size                 // next map
  subs    w22, w22, #1                                // one fewer
  b.ne    .game_crisp_Map                             // repeat
  add     x19, x19, #Material.size                    // next material
  sub     w20, w20, #1                                // one fewer
  b       .game_crisp_Material                        // repeat
.game_crisp_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Load a prop model and give every material the textured PBR shader.
 *
 * @details raylib writes the model straight into its place in the Game.
 *
 * @param   x0  glTF file, such as "assets/door.glb"
 * @param   x8  address that receives the Model
 * @retval  None
 */
game_prop_model:
.game_prop_model_Load:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x8                                     // keep model
  bl      _LoadModel                                  // call function
  mov     x0, x19                                     // model
  bl      game_crisp                                  // call function
  ldr     x20, [x19, #Model.materials]                // first material
  ldr     w21, [x19, #Model.materialCount]            // materials left
.game_prop_model_Shade:
  cmp     w21, #0                                     // any material left
  b.le    .game_prop_model_Maps                       // branch if not
  bl      _world_textured_shader                      // call function
  stp     x0, x1, [x20, #Material.shader]             // give it the shader
  add     x20, x20, #Material.size                    // next material
  sub     w21, w21, #1                                // one fewer
  b       .game_prop_model_Shade                      // repeat
.game_prop_model_Maps:
  mov     x0, x19                                     // model
  bl      _world_mute_metal                           // call function
  mov     x0, x19                                     // model
  bl      _world_fill_maps                            // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Load the door, gear, exit, drone, rotor and gun models.
 *
 * @details Each fully textured.
 *
 * @param   x0  game
 * @retval  None
 */
game_make_models:
.game_make_models_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  adrp    x0, game_door_glb@PAGE                      // load page of path
  add     x0, x0, game_door_glb@PAGEOFF               // load address of path
  add     x8, x19, #Game.door_model                   // receives the model
  bl      game_prop_model                             // call function
  adrp    x0, game_item_glb@PAGE                      // load page of path
  add     x0, x0, game_item_glb@PAGEOFF               // load address of path
  add     x8, x19, #Game.item_model                   // receives the model
  bl      game_prop_model                             // call function
  adrp    x0, game_exit_glb@PAGE                      // load page of path
  add     x0, x0, game_exit_glb@PAGEOFF               // load address of path
  add     x8, x19, #Game.exit_model                   // receives the model
  bl      game_prop_model                             // call function
  adrp    x0, game_drone_glb@PAGE                     // load page of path
  add     x0, x0, game_drone_glb@PAGEOFF              // load address of path
  add     x8, x19, #Game.drone                        // receives the model
  bl      game_prop_model                             // call function
  adrp    x0, game_rotor_glb@PAGE                     // load page of path
  add     x0, x0, game_rotor_glb@PAGEOFF              // load address of path
  add     x8, x19, #Game.rotor                        // receives the model
  bl      game_prop_model                             // call function
  adrp    x0, game_gun_glb@PAGE                       // load page of path
  add     x0, x0, game_gun_glb@PAGEOFF                // load address of path
  add     x8, x19, #Game.gun                          // receives the model
  bl      game_prop_model                             // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Reset the scores, health and cheat state for a fresh game.
 *
 * @details Health starts at HEALTH_MAX.
 *
 * @param   x0  game
 * @retval  None
 */
game_reset_state:
.game_reset_state_Start:
  str     wzr, [x0, #Game.won]                        // not won
  str     wzr, [x0, #Game.lost]                       // not lost
  mov     w9, #HEALTH_MAX                             // full health
  scvtf   s0, w9                                      // as a float
  str     s0, [x0, #Game.health]                      // store health
  str     wzr, [x0, #Game.score]                      // no points
  str     wzr, [x0, #Game.god]                        // not safe
  str     wzr, [x0, #Game.cheat_len]                  // nothing typed
  str     wzr, [x0, #Game.step_walked]                // no distance walked
  ret                                                 // return to caller

/**
 * @brief   Stand the exit pillar on the level's exit marker, if it has one.
 *
 * @details The pillar's middle is 1.5 m up.
 *
 * @param   x0  game
 * @retval  None
 */
game_place_exit:
.game_place_exit_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  adrp    x0, game_exit_kind@PAGE                     // load page of "exit"
  add     x0, x0, game_exit_kind@PAGEOFF              // load address of "exit"
  mov     w1, #0                                      // the first one
  bl      _level_marker                               // call function
  cmp     x0, #0                                      // is there one
  cset    w9, ne                                      // one if so
  str     w9, [x19, #Game.has_exit]                   // store has_exit
  cbz     x0, .game_place_exit_Return                 // branch if there is none
  ldp     s0, s1, [x0, #Marker.pos]                   // load place x, y
  ldr     s2, [x0, #16]                               // load place z
  fmov    s3, #1.5                                    // height of the middle
  fadd    s1, s1, s3                                  // raise it
  add     x9, x19, #Game.exit_pos                     // address of exit place
  stp     s0, s1, [x9]                                // store x, y
  str     s2, [x9, #8]                                // store z
.game_place_exit_Return:
  add     x9, x19, #Game.exit_pos                     // address of exit place
  ldp     s0, s1, [x9]                                // load x, y
  ldr     s2, [x9, #8]                                // load z
  ldr     w0, [x19, #Game.has_exit]                   // is there a pillar
  bl      _post_set                                   // make it solid, or not
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Put the player, doors, inventory, drones and gun back to the start.
 *
 * @details Reads the level's markers again.
 *
 * @param   x0  game
 * @retval  None
 */
game_reset:
.game_reset_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  add     x0, x19, #Game.player                       // player
  bl      _player_init                                // call function
  add     x0, x19, #Game.doors                        // doors
  add     x1, x19, #Game.door_count                   // door count
  bl      _doors_init                                 // call function
  add     x0, x19, #Game.items                        // pieces
  add     x1, x19, #Game.item_count                   // piece count
  bl      _items_init                                 // call function
  add     x0, x19, #Game.drones                       // drones
  add     x1, x19, #Game.drone_count                  // drone count
  bl      _drones_init                                // call function
  add     x0, x19, #Game.weapon                       // shotgun
  bl      _weapon_init                                // call function
  add     x0, x19, #Game.blasts                       // fire blasts
  bl      _blasts_init                                // call function
  mov     x0, x19                                     // game
  bl      game_place_exit                             // call function
  mov     x0, x19                                     // game
  bl      game_reset_state                            // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Count distance walked and play a footstep each full stride.
 *
 * @details A stride is 1.8 m.
 *
 * @param   x0  game
 * @param   s0  how far the player moved this frame
 * @retval  None
 */
game_footsteps:
.game_footsteps_Start:
  ldr     s1, [x0, #Game.step_walked]                 // load distance
  fadd    s1, s1, s0                                  // add this frame
  str     s1, [x0, #Game.step_walked]                 // store distance
  adrp    x9, game_stride@PAGE                        // load page of stride
  ldr     s2, [x9, game_stride@PAGEOFF]               // load stride
  fcmp    s1, s2                                      // a full stride yet
  b.mi    .game_footsteps_Return                      // branch if not
  str     wzr, [x0, #Game.step_walked]                // start the next stride
  add     x0, x0, #Game.sfx                           // sounds
  add     x0, x0, #Sfx.step                           // footstep
  b       game_play                                   // play it and return
.game_footsteps_Return:
  ret                                                 // return to caller

/**
 * @brief   Hold the player out of walls and doors, and keep them on the floor.
 *
 * @details Walls, then doors, then the edge, then the floor.
 *
 * @param   x0  game
 * @param   s0  where the player stood before this step (s0 to s2)
 * @param   s3  seconds since the last frame
 * @retval  None
 */
game_hold:
.game_hold_Walls:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  stp     s0, s1, [sp, #32]                           // keep was x, y
  stp     s2, s3, [sp, #40]                           // keep was z and dt
  add     x0, x19, #Game.player                       // player position
  adrp    x9, game_radius@PAGE                        // load page of player width
  ldr     s0, [x9, game_radius@PAGEOFF]               // load player width
  bl      _world_collide_body                         // call function
  add     x0, x19, #Game.doors                        // doors
  ldr     w1, [x19, #Game.door_count]                 // door count
  add     x2, x19, #Game.player                       // player position
  adrp    x9, game_radius@PAGE                        // load page of player width
  ldr     s0, [x9, game_radius@PAGEOFF]               // load player width
  bl      _doors_collide                              // call function
  add     x0, x19, #Game.player                       // player position
  adrp    x9, game_radius@PAGE                        // load page of player width
  ldr     s0, [x9, game_radius@PAGEOFF]               // load player width
  bl      _post_push                                  // call function
.game_hold_Floor:
  add     x0, x19, #Game.player                       // player position
  ldp     s0, s1, [sp, #32]                           // was x, y
  ldr     s2, [sp, #40]                               // was z
  adrp    x9, game_eye@PAGE                           // load page of eye height
  ldr     s3, [x9, game_eye@PAGEOFF]                  // load eye height
  bl      _world_hold                                 // call function
  add     x0, x19, #Game.player                       // player position
  adrp    x9, game_eye@PAGE                           // load page of eye height
  ldr     s0, [x9, game_eye@PAGEOFF]                  // load eye height
  ldr     s1, [sp, #44]                               // dt
  bl      _world_settle                               // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Turn and walk the player, then hold them out of walls and doors.
 *
 * @details The doors slide and footsteps sound too.
 *
 * @param   x0  game
 * @param   s0  seconds since the last frame
 * @retval  None
 */
game_move:
.game_move_Walk:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  fmov    s8, s0                                      // keep dt
  ldp     s1, s2, [x19]                               // load player x, y
  stp     s1, s2, [sp, #32]                           // was = x, y
  ldr     s1, [x19, #8]                               // load player z
  str     s1, [sp, #40]                               // was = z
  add     x0, x19, #Game.player                       // player
  fmov    s0, s8                                      // dt
  bl      _player_turn                                // call function
  add     x0, x19, #Game.player                       // player
  fmov    s0, s8                                      // dt
  bl      _player_walk                                // call function
  mov     x0, x19                                     // game
  ldp     s0, s1, [sp, #32]                           // was x, y
  ldr     s2, [sp, #40]                               // was z
  fmov    s3, s8                                      // dt
  bl      game_hold                                   // call function
.game_move_Doors:
  add     x0, x19, #Game.doors                        // doors
  ldr     w1, [x19, #Game.door_count]                 // door count
  fmov    s0, s8                                      // dt
  bl      _doors_update                               // call function
  ldp     s0, s1, [sp, #32]                           // was x, y
  ldr     s2, [sp, #40]                               // was z
  ldp     s3, s4, [x19]                               // player x, y
  ldr     s5, [x19, #8]                               // player z
  bl      _Vector3Distance                            // call function
  mov     x0, x19                                     // game
  bl      game_footsteps                              // call function
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Try the exit: win if the inventory is full, else buzz that it is
 *          shut.
 *
 * @details The exit reaches 2.6 m.
 *
 * @param   x0  game
 * @retval  None
 */
game_try_exit:
.game_try_exit_Near:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  ldr     w9, [x19, #Game.has_exit]                   // is there an exit
  cbz     w9, .game_try_exit_Return                   // branch if not
  ldp     s0, s1, [x19]                               // load player x, y
  ldr     s2, [x19, #8]                               // load player z
  add     x9, x19, #Game.exit_pos                     // exit place
  ldp     s3, s4, [x9]                                // load exit x, y
  ldr     s5, [x9, #8]                                // load exit z
  bl      _Vector3Distance                            // call function
  adrp    x9, game_reach@PAGE                         // load page of exit reach
  ldr     s1, [x9, game_reach@PAGEOFF]                // load exit reach
  fcmp    s0, s1                                      // too far away
  b.gt    .game_try_exit_Return                       // branch if so
.game_try_exit_Full:
  add     x0, x19, #Game.items                        // pieces
  ldr     w1, [x19, #Game.item_count]                 // piece count
  bl      _items_taken                                // call function
  ldr     w9, [x19, #Game.item_count]                 // piece count
  cmp     w0, w9                                      // all gathered
  b.ge    .game_try_exit_Win                          // branch if so
  add     x0, x19, #Game.sfx                          // sounds
  add     x0, x0, #Sfx.locked                         // locked buzz
  bl      game_play                                   // call function
  b       .game_try_exit_Return                       // done
.game_try_exit_Win:
  mov     w9, #1                                      // yes
  str     w9, [x19, #Game.won]                        // the level is won
  add     x0, x19, #Game.sfx                          // sounds
  add     x0, x0, #Sfx.win                            // fanfare
  bl      game_play                                   // call function
.game_try_exit_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   On the E key, toggle a nearby door, or else try the exit.
 *
 * @details One press, one action.
 *
 * @param   x0  game
 * @retval  None
 */
game_use:
.game_use_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     w0, #KEY_E                                  // use key
  bl      _IsKeyPressed                               // call function
  tbz     w0, #0, .game_use_Return                    // branch if not pressed
  add     x0, x19, #Game.doors                        // doors
  ldr     w1, [x19, #Game.door_count]                 // door count
  ldp     s0, s1, [x19]                               // load player x, y
  ldr     s2, [x19, #8]                               // load player z
  bl      _door_toggle_near                           // call function
  cbz     w0, .game_use_Exit                          // branch if no door was near
  add     x0, x19, #Game.sfx                          // sounds
  add     x0, x0, #Sfx.door                           // door slide
  bl      game_play                                   // call function
  b       .game_use_Return                            // done
.game_use_Exit:
  mov     x0, x19                                     // game
  bl      game_try_exit                               // call function
.game_use_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Collect a piece the player is standing on, with a sound.
 *
 * @details At most one piece each frame.
 *
 * @param   x0  game
 * @retval  None
 */
game_pickups:
.game_pickups_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  add     x0, x19, #Game.items                        // pieces
  ldr     w1, [x19, #Game.item_count]                 // piece count
  ldp     s0, s1, [x19]                               // load player x, y
  ldr     s2, [x19, #8]                               // load player z
  bl      _items_collect                              // call function
  cbz     w0, .game_pickups_Return                    // branch if nothing was taken
  add     x0, x19, #Game.sfx                          // sounds, pickup first
  bl      game_play                                   // call function
.game_pickups_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Burst a destroyed drone: a fire blast, a boom and points.
 *
 * @details One drone is worth DRONE_SCORE.
 *
 * @param   x0  game
 * @param   w1  index of the drone that was hit
 * @retval  None
 */
game_kill_drone:
.game_kill_drone_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x9, w1, w9, x19                             // offset of this drone
  add     x9, x9, #Game.drones                        // address of this drone
  ldp     s0, s1, [x9]                                // load its pos x, y
  ldr     s2, [x9, #8]                                // load its pos z
  add     x0, x19, #Game.blasts                       // fire blasts
  bl      _blast_spawn                                // call function
  add     x0, x19, #Game.sfx                          // sounds
  add     x0, x0, #Sfx.explosion                      // boom
  bl      game_play                                   // call function
  ldr     w9, [x19, #Game.score]                      // load score
  add     w9, w9, #DRONE_SCORE                        // add the points
  str     w9, [x19, #Game.score]                      // store score
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   On a left click, fire the shotgun and burst a drone in the cone.
 *
 * @details Only when the gun is ready.
 *
 * @param   x0  game
 * @retval  None
 */
game_fire:
.game_fire_Ready:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     w0, #MOUSE_BUTTON_LEFT                      // left button
  bl      _IsMouseButtonPressed                       // call function
  tbz     w0, #0, .game_fire_Return                   // branch if not clicked
  add     x0, x19, #Game.weapon                       // shotgun
  bl      _weapon_ready                               // call function
  cbz     w0, .game_fire_Return                       // branch if still cooling
.game_fire_Shot:
  add     x0, x19, #Game.weapon                       // shotgun
  bl      _weapon_shoot                               // call function
  add     x0, x19, #Game.sfx                          // sounds
  add     x0, x0, #Sfx.shotgun                        // blast
  bl      game_play                                   // call function
  add     x0, x19, #Game.player                       // player
  bl      _player_forward                             // the aim
  fmov    s3, s0                                      // aim x
  fmov    s4, s1                                      // aim y
  fmov    s5, s2                                      // aim z
  add     x0, x19, #Game.drones                       // drones
  ldr     w1, [x19, #Game.drone_count]                // drone count
  add     x2, x19, #Game.doors                        // doors
  ldr     w3, [x19, #Game.door_count]                 // door count
  ldp     s0, s1, [x19]                               // shot starts at x, y
  ldr     s2, [x19, #8]                               // and z
  bl      _drones_shoot                               // call function
  tbnz    w0, #31, .game_fire_Return                  // branch if it missed
  mov     w1, w0                                      // drone hit
  mov     x0, x19                                     // game
  bl      game_kill_drone                             // call function
.game_fire_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Drain health while a drone touches the player; zero health loses.
 *
 * @details God mode takes no harm.
 *
 * @param   x0  game
 * @param   s0  seconds since the last frame
 * @retval  None
 */
game_hurt:
.game_hurt_Touch:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  fmov    s8, s0                                      // keep dt
  ldr     w9, [x19, #Game.god]                        // is the player safe
  cbnz    w9, .game_hurt_Return                       // branch if so
  add     x0, x19, #Game.drones                       // drones
  ldr     w1, [x19, #Game.drone_count]                // drone count
  ldp     s0, s1, [x19]                               // load player x, y
  ldr     s2, [x19, #8]                               // load player z
  bl      _drones_touch                               // call function
  tbnz    w0, #31, .game_hurt_Return                  // branch if none touches
.game_hurt_Drain:
  fmov    s0, #22.0                                   // health lost each second
  ldr     s1, [x19, #Game.health]                     // load health
  fmsub   s1, s0, s8, s1                              // drain rate * dt
  str     s1, [x19, #Game.health]                     // store health
  fcmp    s1, #0.0                                    // anything left
  b.gt    .game_hurt_Return                           // branch if so
  str     wzr, [x19, #Game.health]                    // none left
  mov     w9, #1                                      // yes
  str     w9, [x19, #Game.lost]                       // the game is lost
.game_hurt_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Watch for G, O, D typed in order to switch on god mode.
 *
 * @details Waits for the next letter of the word.
 *
 * @param   x0  game
 * @retval  None
 */
game_cheat:
.game_cheat_Key:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  ldrsw   x9, [x19, #Game.cheat_len]                  // letters typed so far
  adrp    x10, game_god_keys@PAGE                     // load page of the word
  add     x10, x10, game_god_keys@PAGEOFF             // load address of the word
  ldr     w0, [x10, x9, lsl #2]                       // next letter
  bl      _IsKeyPressed                               // call function
  tbz     w0, #0, .game_cheat_Return                  // branch if not pressed
  ldr     w9, [x19, #Game.cheat_len]                  // letters typed so far
  add     w9, w9, #1                                  // one more
  str     w9, [x19, #Game.cheat_len]                  // store it
  cmp     w9, #3                                      // the whole word
  b.lt    .game_cheat_Return                          // branch if not
  mov     w9, #1                                      // yes
  str     w9, [x19, #Game.god]                        // the player is safe
  str     wzr, [x19, #Game.cheat_len]                 // start over
.game_cheat_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Tick the gun, fly the drones, age the blasts, then hurt and fire.
 *
 * @details In that order.
 *
 * @param   x0  game
 * @param   s0  seconds since the last frame
 * @retval  None
 */
game_combat:
.game_combat_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  fmov    s8, s0                                      // keep dt
  add     x0, x19, #Game.weapon                       // shotgun
  bl      _weapon_tick                                // call function
  add     x0, x19, #Game.drones                       // drones
  ldr     w1, [x19, #Game.drone_count]                // drone count
  add     x2, x19, #Game.doors                        // doors
  ldr     w3, [x19, #Game.door_count]                 // door count
  ldp     s0, s1, [x19]                               // player x, y
  ldr     s2, [x19, #8]                               // player z
  fmov    s3, s8                                      // dt
  bl      _drones_update                              // call function
  add     x0, x19, #Game.blasts                       // fire blasts
  fmov    s0, s8                                      // dt
  bl      _blasts_update                              // call function
  mov     x0, x19                                     // game
  fmov    s0, s8                                      // dt
  bl      game_hurt                                   // call function
  mov     x0, x19                                     // game
  bl      game_fire                                   // call function
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Advance the game one frame while it is still being played.
 *
 * @details The cheat is watched even after the end.
 *
 * @param   x0  game
 * @param   s0  seconds since the last frame
 * @retval  None
 */
game_update:
.game_update_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  fmov    s8, s0                                      // keep dt
  bl      game_cheat                                  // call function
  ldr     w9, [x19, #Game.won]                        // is it won
  ldr     w10, [x19, #Game.lost]                      // is it lost
  orr     w9, w9, w10                                 // either one
  cbnz    w9, .game_update_Return                     // branch if the game is over
  mov     x0, x19                                     // game
  fmov    s0, s8                                      // dt
  bl      game_move                                   // call function
  mov     x0, x19                                     // game
  bl      game_use                                    // call function
  mov     x0, x19                                     // game
  bl      game_pickups                                // call function
  mov     x0, x19                                     // game
  fmov    s0, s8                                      // dt
  bl      game_combat                                 // call function
.game_update_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw one door as a sliding slab, turned to lie in its wall.
 *
 * @details A door that slides along Z is turned a quarter.
 *
 * @param   x0  game
 * @param   x1  door
 * @retval  None
 */
game_draw_door:
.game_draw_door_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     x20, x1                                     // keep door
  mov     x0, x20                                     // door
  bl      _door_slab_pos                              // call function
  ldr     w9, [x20, #Door.along_x]                    // load slide axis
  adrp    x10, game_quarter@PAGE                      // load page of 90
  ldr     s3, [x10, game_quarter@PAGEOFF]             // load a quarter turn
  fmov    s4, wzr                                     // no turn
  cmp     w9, #0                                      // does it slide along x
  fcsel   s3, s4, s3, ne                              // pick the angle
  add     x0, x19, #Game.door_model                   // door model
  mov     w1, #WHITE                                  // untinted
  bl      game_model_ex                               // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw every door.
 *
 * @details One after another.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw_doors:
.game_draw_doors_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     w20, #0                                     // door number
.game_draw_doors_Loop:
  ldr     w9, [x19, #Game.door_count]                 // door count
  cmp     w20, w9                                     // all drawn
  b.ge    .game_draw_doors_Return                     // branch if so
  mov     w9, #Door.size                              // bytes of a door
  smaddl  x1, w20, w9, x19                            // offset of this door
  add     x1, x1, #Game.doors                         // address of this door
  mov     x0, x19                                     // game
  bl      game_draw_door                              // call function
  add     w20, w20, #1                                // next door
  b       .game_draw_doors_Loop                       // repeat
.game_draw_doors_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw one uncollected piece as the slowly spinning brass gear.
 *
 * @details It turns 60 degrees each second.
 *
 * @param   x0  game
 * @param   x1  piece
 * @retval  None
 */
game_draw_item:
.game_draw_item_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     x20, x1                                     // keep piece
  bl      _GetTime                                    // call function
  fcvt    s3, d0                                      // seconds as a float
  adrp    x9, game_item_spin@PAGE                     // load page of turn rate
  ldr     s4, [x9, game_item_spin@PAGEOFF]            // load 60 degrees a second
  fmul    s3, s3, s4                                  // angle
  ldp     s0, s1, [x20]                               // load pos x, y
  ldr     s2, [x20, #8]                               // load pos z
  add     x0, x19, #Game.item_model                   // gear model
  mov     w1, #WHITE                                  // untinted
  bl      game_model_ex                               // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw every piece that has not yet been collected.
 *
 * @details Collected ones are passed over.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw_items:
.game_draw_items_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     w20, #0                                     // piece number
.game_draw_items_Loop:
  ldr     w9, [x19, #Game.item_count]                 // piece count
  cmp     w20, w9                                     // all drawn
  b.ge    .game_draw_items_Return                     // branch if so
  add     x1, x19, w20, sxtw #4                       // offset of this piece
  add     x1, x1, #Game.items                         // address of this piece
  ldr     w9, [x1, #Item.taken]                       // is it collected
  cbnz    w9, .game_draw_items_Next                   // branch if so
  mov     x0, x19                                     // game
  bl      game_draw_item                              // call function
.game_draw_items_Next:
  add     w20, w20, #1                                // next piece
  b       .game_draw_items_Loop                       // repeat
.game_draw_items_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the exit pillar: green once the inventory is full, else red.
 *
 * @details Nothing without an exit.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw_exit:
.game_draw_exit_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  ldr     w9, [x19, #Game.has_exit]                   // is there an exit
  cbz     w9, .game_draw_exit_Return                  // branch if not
  add     x0, x19, #Game.items                        // pieces
  ldr     w1, [x19, #Game.item_count]                 // piece count
  bl      _items_taken                                // call function
  ldr     w9, [x19, #Game.item_count]                 // piece count
  cmp     w0, w9                                      // is the inventory full
  ldr     w1, =0xFF96FF3C                             // green 60, 255, 150
  ldr     w10, =0xFF3C46FF                            // red 255, 70, 60
  csel    w1, w1, w10, ge                             // pick the color
  add     x9, x19, #Game.exit_pos                     // exit place
  ldp     s0, s1, [x9]                                // load x, y
  ldr     s2, [x9, #8]                                // load z
  fmov    s3, wzr                                     // not turned
  add     x0, x19, #Game.exit_model                   // pillar model
  bl      game_model_ex                               // call function
.game_draw_exit_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw one spinning rotor on one of a drone's four motors.
 *
 * @details Neighboring rotors turn opposite ways.
 *
 * @param   x0  game
 * @param   x1  drone
 * @param   s0  side along X, +1 or -1
 * @param   s1  side along Z, +1 or -1
 * @retval  None
 */
game_draw_rotor:
.game_draw_rotor_Start:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  ldr     s3, [x1, #Drone.spin]                       // load rotor angle
  fmul    s3, s3, s0                                  // turn by side x
  fmul    s3, s3, s1                                  // and side z
  adrp    x9, game_motor_off@PAGE                     // load page of motor offset
  ldr     s4, [x9, game_motor_off@PAGEOFF]            // load motor offset
  adrp    x9, game_rotor_y@PAGE                       // load page of rotor height
  ldr     s5, [x9, game_rotor_y@PAGEOFF]              // load rotor height
  fmov    s7, s1                                      // keep side z
  ldr     s6, [x1, #Drone.pos]                        // load drone x
  fmadd   s0, s0, s4, s6                              // rotor x
  ldr     s1, [x1, #4]                                // load drone y
  fadd    s1, s1, s5                                  // rotor y
  ldr     s6, [x1, #8]                                // load drone z
  fmadd   s2, s7, s4, s6                              // rotor z
  add     x0, x0, #Game.rotor                         // rotor model
  mov     w1, #WHITE                                  // untinted
  bl      game_model_ex                               // call function
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw one drone: its quadcopter body and a rotor on each motor.
 *
 * @details Bit 0 of the motor number picks the X side, bit 1 the Z side.
 *
 * @param   x0  game
 * @param   x1  drone
 * @retval  None
 */
game_draw_drone:
.game_draw_drone_Body:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     x20, x1                                     // keep drone
  ldp     s0, s1, [x20]                               // load pos x, y
  ldr     s2, [x20, #8]                               // load pos z
  fmov    s3, wzr                                     // not turned
  add     x0, x19, #Game.drone                        // body model
  mov     w1, #WHITE                                  // untinted
  bl      game_model_ex                               // call function
  mov     w21, #0                                     // motor number
.game_draw_drone_Rotor:
  fmov    s2, #1.0                                    // one side
  fmov    s3, #-1.0                                   // the other
  tst     w21, #1                                     // which x side
  fcsel   s0, s2, s3, ne                              // sx
  tst     w21, #2                                     // which z side
  fcsel   s1, s2, s3, ne                              // sz
  mov     x0, x19                                     // game
  mov     x1, x20                                     // drone
  bl      game_draw_rotor                             // call function
  add     w21, w21, #1                                // next motor
  cmp     w21, #4                                     // all four done
  b.lt    .game_draw_drone_Rotor                      // repeat
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw every living drone.
 *
 * @details Destroyed ones are passed over.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw_drones:
.game_draw_drones_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     w20, #0                                     // drone number
.game_draw_drones_Loop:
  ldr     w9, [x19, #Game.drone_count]                // drone count
  cmp     w20, w9                                     // all drawn
  b.ge    .game_draw_drones_Return                    // branch if so
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x1, w20, w9, x19                            // offset of this drone
  add     x1, x1, #Game.drones                        // address of this drone
  ldr     w9, [x1, #Drone.alive]                      // is it flying
  cbz     w9, .game_draw_drones_Next                  // branch if not
  mov     x0, x19                                     // game
  bl      game_draw_drone                             // call function
.game_draw_drones_Next:
  add     w20, w20, #1                                // next drone
  b       .game_draw_drones_Loop                      // repeat
.game_draw_drones_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the drones and their fire blasts in the 3D world.
 *
 * @details Blasts come after the drones.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw_combat:
.game_draw_combat_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  bl      game_draw_drones                            // call function
  add     x0, x19, #Game.blasts                       // fire blasts
  bl      _blasts_draw                                // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Clear only the depth, then draw the shotgun over the finished
 *          scene.
 *
 * @details The gun never clips into walls, and its own near parts still hide
 *          its far parts.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw_viewmodel:
.game_draw_viewmodel_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  bl      _rlDrawRenderBatchActive                    // call function
  mov     w0, #0                                      // no red
  mov     w1, #0                                      // no green
  mov     w2, #0                                      // no blue
  mov     w3, #0                                      // no alpha
  bl      _rlColorMask                                // call function
  bl      _rlClearScreenBuffers                       // only the depth is cleared
  mov     w0, #1                                      // red again
  mov     w1, #1                                      // green again
  mov     w2, #1                                      // blue again
  mov     w3, #1                                      // alpha again
  bl      _rlColorMask                                // call function
  mov     x0, x19                                     // game
  bl      game_draw_gun                               // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the whole 3D scene: level, doors, pieces, exit and the action.
 *
 * @details Stack: copies of the camera at 32 and 80.
 *
 * @param   x0  game
 * @param   x1  camera
 * @retval  None
 */
game_draw_world:
.game_draw_world_Level:
  stp     x29, x30, [sp, #-144]!                      // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     x20, x1                                     // keep camera
  add     x0, sp, #32                                 // room for a camera copy
  mov     x1, x20                                     // camera
  mov     x2, #Camera3D.size                          // bytes to copy
  bl      _memcpy                                     // call function
  add     x0, sp, #32                                 // camera
  bl      _BeginMode3D                                // call function
  add     x0, sp, #80                                 // room for a camera copy
  mov     x1, x20                                     // camera
  mov     x2, #Camera3D.size                          // bytes to copy
  bl      _memcpy                                     // call function
  add     x0, sp, #80                                 // camera
  bl      _world_draw                                 // call function
.game_draw_world_Props:
  mov     x0, x19                                     // game
  bl      game_draw_doors                             // call function
  mov     x0, x19                                     // game
  bl      game_draw_items                             // call function
  mov     x0, x19                                     // game
  bl      game_draw_exit                              // call function
  mov     x0, x19                                     // game
  bl      game_draw_combat                            // call function
  ldr     w9, [x19, #Game.won]                        // is it won
  ldr     w10, [x19, #Game.lost]                      // is it lost
  orr     w9, w9, w10                                 // either one
  cbnz    w9, .game_draw_world_End                    // branch if the game is over
  mov     x0, x19                                     // game
  bl      game_draw_viewmodel                         // call function
.game_draw_world_End:
  bl      _EndMode3D                                  // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #144                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw a big message across the middle of the screen.
 *
 * @details 80 pixels high, centered.
 *
 * @param   x0  text
 * @param   w1  color
 * @retval  None
 */
game_hud_big:
.game_hud_big_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep text
  mov     w20, w1                                     // keep color
  mov     w1, #80                                     // letter height
  bl      _MeasureText                                // call function
  mov     w21, w0                                     // keep width
  bl      _GetScreenWidth                             // call function
  sub     w0, w0, w21                                 // room left over
  mov     w9, #2                                      // halve it
  sdiv    w21, w0, w9                                 // x of the text
  bl      _GetScreenHeight                            // call function
  mov     w9, #2                                      // halve it
  sdiv    w2, w0, w9                                  // middle of the screen
  sub     w2, w2, #40                                 // half the letters up
  mov     x0, x19                                     // text
  mov     w1, w21                                     // x
  mov     w3, #80                                     // letter height
  mov     w4, w20                                     // color
  bl      _DrawText                                   // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the big win message across the middle of the screen.
 *
 * @details In green.
 *
 * @param   None
 * @retval  None
 */
game_hud_win:
.game_hud_win_Start:
  adrp    x0, game_win_text@PAGE                      // load page of text
  add     x0, x0, game_win_text@PAGEOFF               // load address of text
  ldr     w1, =0xFF8AFF2E                             // green 46, 255, 138
  b       game_hud_big                                // draw it and return

/**
 * @brief   Draw the inventory count and the controls hint.
 *
 * @details TextFormat takes its numbers on the stack.
 *
 * @param   x0  game
 * @retval  None
 */
game_hud_play:
.game_hud_play_Count:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  add     x0, x19, #Game.items                        // pieces
  ldr     w1, [x19, #Game.item_count]                 // piece count
  bl      _items_taken                                // call function
  mov     w20, w0                                     // pieces held
  add     x0, x19, #Game.drones                       // drones
  ldr     w1, [x19, #Game.drone_count]                // drone count
  bl      _drones_alive                               // call function
  mov     w21, w0                                     // drones left
.game_hud_play_Text:
  sub     sp, sp, #32                                 // room for three arguments
  str     x20, [sp]                                   // pieces held
  ldr     w9, [x19, #Game.item_count]                 // piece count
  str     x9, [sp, #8]                                // pass it
  str     x21, [sp, #16]                              // drones left
  adrp    x0, game_count_text@PAGE                    // load page of format
  add     x0, x0, game_count_text@PAGEOFF             // load address of format
  bl      _TextFormat                                 // call function
  add     sp, sp, #32                                 // free the room
  mov     w1, #20                                     // x
  mov     w2, #20                                     // y
  mov     w3, #24                                     // letter height
  ldr     w4, =RAYWHITE                               // color
  bl      _DrawText                                   // call function
  adrp    x0, game_help_text@PAGE                     // load page of hint
  add     x0, x0, game_help_text@PAGEOFF              // load address of hint
  mov     w1, #20                                     // x
  mov     w2, #54                                     // y
  mov     w3, #18                                     // letter height
  ldr     w4, =GRAY                                   // color
  bl      _DrawText                                   // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the health bar, the score and the god-mode tag.
 *
 * @details The bar is 2 pixels for each point of health.
 *
 * @param   x0  game
 * @retval  None
 */
game_hud_status:
.game_hud_status_Bar:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     w0, #20                                     // x
  mov     w1, #86                                     // y
  mov     w2, #204                                    // width
  mov     w3, #20                                     // height
  ldr     w4, =0xFF282828                             // dark gray
  bl      _DrawRectangle                              // call function
  ldr     s0, [x19, #Game.health]                     // load health
  fadd    s0, s0, s0                                  // 2 pixels a point
  fcvtzs  w2, s0                                      // width of the bar
  mov     w0, #22                                     // x
  mov     w1, #88                                     // y
  mov     w3, #16                                     // height
  ldr     w4, =0xFF3C46DC                             // red 220, 70, 60
  bl      _DrawRectangle                              // call function
.game_hud_status_Score:
  sub     sp, sp, #16                                 // room for one argument
  ldr     w9, [x19, #Game.score]                      // load score
  str     x9, [sp]                                    // pass it
  adrp    x0, game_score_text@PAGE                    // load page of format
  add     x0, x0, game_score_text@PAGEOFF             // load address of format
  bl      _TextFormat                                 // call function
  add     sp, sp, #16                                 // free the room
  mov     w1, #240                                    // x
  mov     w2, #84                                     // y
  mov     w3, #22                                     // letter height
  ldr     w4, =RAYWHITE                               // color
  bl      _DrawText                                   // call function
  ldr     w9, [x19, #Game.god]                        // is god mode on
  cbz     w9, .game_hud_status_Return                 // branch if not
  adrp    x0, game_god_text@PAGE                      // load page of "GOD"
  add     x0, x0, game_god_text@PAGEOFF               // load address of "GOD"
  mov     w1, #404                                    // x
  mov     w2, #84                                     // y
  mov     w3, #22                                     // letter height
  ldr     w4, =0xFF3CDCFF                             // gold 255, 220, 60
  bl      _DrawText                                   // call function
.game_hud_status_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the big game-over message across the middle of the screen.
 *
 * @details In red.
 *
 * @param   None
 * @retval  None
 */
game_hud_lost:
.game_hud_lost_Start:
  adrp    x0, game_lost_text@PAGE                     // load page of text
  add     x0, x0, game_lost_text@PAGEOFF              // load address of text
  ldr     w1, =0xFF3C46DC                             // red 220, 70, 60
  b       game_hud_big                                // draw it and return

/**
 * @brief   Draw whichever big message or the playing HUD the state calls for.
 *
 * @details Won, lost, or still playing.
 *
 * @param   x0  game
 * @retval  None
 */
game_hud_end:
.game_hud_end_Won:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  ldr     w9, [x19, #Game.won]                        // is it won
  cbz     w9, .game_hud_end_Lost                      // branch if not
  bl      game_hud_win                                // call function
.game_hud_end_Lost:
  ldr     w9, [x19, #Game.lost]                       // is it lost
  cbz     w9, .game_hud_end_Play                      // branch if not
  bl      game_hud_lost                               // call function
.game_hud_end_Play:
  ldr     w9, [x19, #Game.won]                        // is it won
  ldr     w10, [x19, #Game.lost]                      // is it lost
  orr     w9, w9, w10                                 // either one
  cbnz    w9, .game_hud_end_Return                    // branch if the game is over
  mov     x0, x19                                     // game
  bl      game_hud_play                               // call function
.game_hud_end_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw a clean crosshair at the center of the screen.
 *
 * @details Four short lines and a dot.
 *
 * @param   None
 * @retval  None
 */
game_crosshair:
.game_crosshair_Center:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  bl      _GetScreenWidth                             // call function
  mov     w9, #2                                      // halve it
  sdiv    w19, w0, w9                                 // cx
  bl      _GetScreenHeight                            // call function
  mov     w9, #2                                      // halve it
  sdiv    w20, w0, w9                                 // cy
  ldr     w21, =0xE6F0F0F0                            // soft white
.game_crosshair_Lines:
  sub     w0, w19, #13                                // left line start
  mov     w1, w20                                     // y
  sub     w2, w19, #5                                 // left line end
  mov     w3, w20                                     // y
  mov     w4, w21                                     // color
  bl      _DrawLine                                   // call function
  add     w0, w19, #5                                 // right line start
  mov     w1, w20                                     // y
  add     w2, w19, #13                                // right line end
  mov     w3, w20                                     // y
  mov     w4, w21                                     // color
  bl      _DrawLine                                   // call function
  mov     w0, w19                                     // x
  sub     w1, w20, #13                                // top line start
  mov     w2, w19                                     // x
  sub     w3, w20, #5                                 // top line end
  mov     w4, w21                                     // color
  bl      _DrawLine                                   // call function
  mov     w0, w19                                     // x
  add     w1, w20, #5                                 // bottom line start
  mov     w2, w19                                     // x
  add     w3, w20, #13                                // bottom line end
  mov     w4, w21                                     // color
  bl      _DrawLine                                   // call function
.game_crosshair_Dot:
  scvtf   s0, w19                                     // cx as a float
  scvtf   s1, w20                                     // cy as a float
  fmov    s2, #2.0                                    // radius
  mov     w0, w21                                     // color
  bl      _DrawCircleV                                // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Orient and place the gun model from the camera's forward axis.
 *
 * @details Fills the model's transform. Stack: f at 16, p at 28, r at 40,
 *          u at 52.
 *
 * @param   x0  gun model
 * @param   s0  camera's forward axis (s0 to s2)
 * @param   s3  where to hang the gun (s3 to s5)
 * @retval  None
 */
game_gun_place:
.game_gun_place_Axes:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  str     x19, [sp, #64]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep gun
  stp     s0, s1, [sp, #16]                           // keep f x, y
  stp     s2, s3, [sp, #24]                           // keep f z, p x
  stp     s4, s5, [sp, #32]                           // keep p y, z
  fmov    s3, wzr                                     // up x = 0
  fmov    s4, #1.0                                    // up y = 1
  fmov    s5, wzr                                     // up z = 0
  bl      _Vector3CrossProduct                        // f x up
  bl      _Vector3Normalize                           // r
  stp     s0, s1, [sp, #40]                           // keep r x, y
  str     s2, [sp, #48]                               // keep r z
  ldp     s3, s4, [sp, #16]                           // f x, y
  ldr     s5, [sp, #24]                               // f z
  bl      _Vector3CrossProduct                        // u = r x f
  stp     s0, s1, [sp, #52]                           // keep u x, y
  str     s2, [sp, #60]                               // keep u z
.game_gun_place_Matrix:
  adrp    x9, game_gun_scale@PAGE                     // load page of gun size
  ldr     s16, [x9, game_gun_scale@PAGEOFF]           // load gun size
  ldr     s0, [sp, #40]                               // r.x
  ldr     s1, [sp, #52]                               // u.x
  ldr     s2, [sp, #16]                               // f.x
  ldr     s3, [sp, #28]                               // p.x
  fmul    s0, s0, s16                                 // r.x * s
  fmul    s1, s1, s16                                 // u.x * s
  fneg    s2, s2                                      // -f.x
  fmul    s2, s2, s16                                 // -f.x * s
  stp     s0, s1, [x19]                               // m0, m4
  stp     s2, s3, [x19, #8]                           // m8, m12
  ldr     s0, [sp, #44]                               // r.y
  ldr     s1, [sp, #56]                               // u.y
  ldr     s2, [sp, #20]                               // f.y
  ldr     s3, [sp, #32]                               // p.y
  fmul    s0, s0, s16                                 // r.y * s
  fmul    s1, s1, s16                                 // u.y * s
  fneg    s2, s2                                      // -f.y
  fmul    s2, s2, s16                                 // -f.y * s
  stp     s0, s1, [x19, #16]                          // m1, m5
  stp     s2, s3, [x19, #24]                          // m9, m13
  ldr     s0, [sp, #48]                               // r.z
  ldr     s1, [sp, #60]                               // u.z
  ldr     s2, [sp, #24]                               // f.z
  ldr     s3, [sp, #36]                               // p.z
  fmul    s0, s0, s16                                 // r.z * s
  fmul    s1, s1, s16                                 // u.z * s
  fneg    s2, s2                                      // -f.z
  fmul    s2, s2, s16                                 // -f.z * s
  stp     s0, s1, [x19, #32]                          // m2, m6
  stp     s2, s3, [x19, #40]                          // m10, m14
  stp     xzr, xzr, [x19, #48]                        // bottom row is 0 0 0
  fmov    s0, #1.0                                    // and 1
  str     s0, [x19, #60]                              // m15
  ldr     x19, [sp, #64]                              // restore register
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Work out where to hang the gun: forward, right and down from the
 *          eye.
 *
 * @details Stack: camera at 40, f at 88, r at 100, u at 112, p at 124.
 *
 * @param   x0  game
 * @param   s0  camera's forward axis (s0 to s2)
 * @retval  s0  world-space point to place the gun at (s0 to s2)
 */
game_gun_pos:
.game_gun_pos_Camera:
  stp     x29, x30, [sp, #-144]!                      // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  stp     s0, s1, [sp, #88]                           // keep f x, y
  str     s2, [sp, #96]                               // keep f z
  add     x0, x19, #Game.player                       // player
  add     x8, sp, #40                                 // receives the camera
  bl      _player_camera                              // call function
.game_gun_pos_Axes:
  ldp     s0, s1, [sp, #88]                           // f x, y
  ldr     s2, [sp, #96]                               // f z
  fmov    s3, wzr                                     // up x = 0
  fmov    s4, #1.0                                    // up y = 1
  fmov    s5, wzr                                     // up z = 0
  bl      _Vector3CrossProduct                        // f x up
  bl      _Vector3Normalize                           // r
  stp     s0, s1, [sp, #100]                          // keep r x, y
  str     s2, [sp, #108]                              // keep r z
  ldp     s3, s4, [sp, #88]                           // f x, y
  ldr     s5, [sp, #96]                               // f z
  bl      _Vector3CrossProduct                        // u = r x f
  stp     s0, s1, [sp, #112]                          // keep u x, y
  str     s2, [sp, #120]                              // keep u z
.game_gun_pos_Reach:
  ldr     s0, [x19, #Game.weapon]                     // load cooldown
  adrp    x9, game_gun_kick@PAGE                      // load page of kick
  ldr     s1, [x9, game_gun_kick@PAGEOFF]             // load kick
  adrp    x9, game_gun_reach@PAGE                     // load page of reach
  ldr     s3, [x9, game_gun_reach@PAGEOFF]            // load reach
  fmsub   s3, s0, s1, s3                              // reach, less the kick
  ldp     s0, s1, [sp, #88]                           // f x, y
  ldr     s2, [sp, #96]                               // f z
  bl      _Vector3Scale                               // f * reach
  fmov    s3, s0                                      // x
  fmov    s4, s1                                      // y
  fmov    s5, s2                                      // z
  ldp     s0, s1, [sp, #40]                           // eye x, y
  ldr     s2, [sp, #48]                               // eye z
  bl      _Vector3Add                                 // eye + forward
  stp     s0, s1, [sp, #124]                          // keep p x, y
  str     s2, [sp, #132]                              // keep p z
  ldp     s0, s1, [sp, #100]                          // r x, y
  ldr     s2, [sp, #108]                              // r z
  adrp    x9, game_gun_right@PAGE                     // load page of side step
  ldr     s3, [x9, game_gun_right@PAGEOFF]            // load side step
  bl      _Vector3Scale                               // r * 0.16
  fmov    s3, s0                                      // x
  fmov    s4, s1                                      // y
  fmov    s5, s2                                      // z
  ldp     s0, s1, [sp, #124]                          // p x, y
  ldr     s2, [sp, #132]                              // p z
  bl      _Vector3Add                                 // to the right
  stp     s0, s1, [sp, #124]                          // keep p x, y
  str     s2, [sp, #132]                              // keep p z
  ldp     s0, s1, [sp, #112]                          // u x, y
  ldr     s2, [sp, #120]                              // u z
  adrp    x9, game_gun_down@PAGE                      // load page of drop
  ldr     s3, [x9, game_gun_down@PAGEOFF]             // load drop
  bl      _Vector3Scale                               // u * -0.22
  fmov    s3, s0                                      // x
  fmov    s4, s1                                      // y
  fmov    s5, s2                                      // z
  ldp     s0, s1, [sp, #124]                          // p x, y
  ldr     s2, [sp, #132]                              // p z
  bl      _Vector3Add                                 // and down
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #144                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Flash a bright ball at the muzzle for one frame after firing.
 *
 * @details The core first: the see-through glow drawn after it blends over it.
 *
 * @param   s0  end of the barrel (s0 to s2)
 * @retval  None
 */
game_gun_flash:
.game_gun_flash_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  stp     s0, s1, [sp, #16]                           // keep tip x, y
  str     s2, [sp, #24]                               // keep tip z
  adrp    x9, game_flash_core@PAGE                    // load page of core size
  ldr     s3, [x9, game_flash_core@PAGEOFF]           // load core size
  ldr     w0, =0xFFC8F5FF                             // pale 255, 245, 200
  bl      _DrawSphere                                 // call function
  ldp     s0, s1, [sp, #16]                           // tip x, y
  ldr     s2, [sp, #24]                               // tip z
  adrp    x9, game_flash_glow@PAGE                    // load page of glow size
  ldr     s3, [x9, game_flash_glow@PAGEOFF]           // load glow size
  ldr     w0, =0x963CB4FF                             // glow 255, 180, 60, 150
  bl      _DrawSphere                                 // call function
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the first-person shotgun, hung off the camera and kicking
 *          back.
 *
 * @details Stack: f at 32, p at 44, model copy at 64.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw_gun:
.game_draw_gun_Place:
  stp     x29, x30, [sp, #-208]!                      // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  add     x0, x19, #Game.player                       // player
  bl      _player_forward                             // call function
  stp     s0, s1, [sp, #32]                           // keep f x, y
  str     s2, [sp, #40]                               // keep f z
  mov     x0, x19                                     // game
  bl      game_gun_pos                                // call function
  stp     s0, s1, [sp, #44]                           // keep p x, y
  str     s2, [sp, #52]                               // keep p z
  fmov    s3, s0                                      // p x
  fmov    s4, s1                                      // p y
  fmov    s5, s2                                      // p z
  ldp     s0, s1, [sp, #32]                           // f x, y
  ldr     s2, [sp, #40]                               // f z
  add     x0, x19, #Game.gun                          // gun model
  bl      game_gun_place                              // call function
.game_draw_gun_Draw:
  mov     w0, #2                                      // the gun's own steady light
  bl      _world_set_baked                            // call function
  add     x0, sp, #64                                 // room for the model copy
  add     x1, x19, #Game.gun                          // gun model
  mov     x2, #Model.size                             // bytes to copy
  bl      _memcpy                                     // call function
  add     x0, sp, #64                                 // model
  fmov    s0, wzr                                     // at x = 0
  fmov    s1, wzr                                     // at y = 0
  fmov    s2, wzr                                     // at z = 0
  fmov    s3, #1.0                                    // full size
  mov     w1, #WHITE                                  // untinted
  bl      _DrawModel                                  // call function
  mov     w0, #0                                      // back to the lamps
  bl      _world_set_baked                            // call function
  ldr     s0, [x19, #2596]                            // load muzzle flash time
  fcmp    s0, #0.0                                    // is it flashing
  b.le    .game_draw_gun_Return                       // branch if not
  ldp     s0, s1, [sp, #32]                           // f x, y
  ldr     s2, [sp, #40]                               // f z
  adrp    x9, game_barrel@PAGE                        // load page of barrel length
  ldr     s3, [x9, game_barrel@PAGEOFF]               // load barrel length
  bl      _Vector3Scale                               // along the barrel
  fmov    s3, s0                                      // x
  fmov    s4, s1                                      // y
  fmov    s5, s2                                      // z
  ldp     s0, s1, [sp, #44]                           // p x, y
  ldr     s2, [sp, #52]                               // p z
  bl      _Vector3Add                                 // the muzzle
  bl      game_gun_flash                              // call function
.game_draw_gun_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #208                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the screen overlay: status, then the crosshair while playing.
 *
 * @details The message or counts come last.
 *
 * @param   x0  game
 * @retval  None
 */
game_hud:
.game_hud_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  bl      game_hud_status                             // call function
  ldr     w9, [x19, #Game.won]                        // is it won
  ldr     w10, [x19, #Game.lost]                      // is it lost
  orr     w9, w9, w10                                 // either one
  cbnz    w9, .game_hud_Message                       // branch if the game is over
  bl      game_crosshair                              // call function
.game_hud_Message:
  mov     x0, x19                                     // game
  bl      game_hud_end                                // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw one whole frame: the 3D scene, then the screen text.
 *
 * @details Behind everything is Blender's world color.
 *
 * @param   x0  game
 * @retval  None
 */
game_draw:
.game_draw_Start:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  add     x0, x19, #Game.player                       // player
  add     x8, sp, #32                                 // receives the camera
  bl      _player_camera                              // call function
  bl      _BeginDrawing                               // call function
  bl      _world_sky                                  // call function
  bl      _ClearBackground                            // call function
  mov     x0, x19                                     // game
  add     x1, sp, #32                                 // camera
  bl      game_draw_world                             // call function
  mov     x0, x19                                     // game
  bl      game_hud                                    // call function
  bl      _EndDrawing                                 // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give the seconds since the last frame, held to FRAME_MAX at most.
 *
 * @details The second frame would otherwise count the whole loading time.
 *
 * @param   None
 * @retval  s0  step to advance the game by
 */
game_dt:
.game_dt_Start:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  bl      _GetFrameTime                               // call function
  adrp    x9, game_frame_max@PAGE                     // load page of longest step
  ldr     s1, [x9, game_frame_max@PAGEOFF]            // load longest step
  fcmp    s0, s1                                      // longer than that
  fcsel   s0, s1, s0, gt                              // hold it
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Run one frame: advance the game, then draw it.
 *
 * @details Update first.
 *
 * @param   x0  game
 * @retval  None
 */
game_frame:
.game_frame_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  bl      game_dt                                     // call function
  mov     x0, x19                                     // game
  bl      game_update                                 // call function
  mov     x0, x19                                     // game
  bl      game_draw                                   // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Open the window, load the level, the sounds and the props, and
 *          reset.
 *
 * @details The window must be open before anything is loaded.
 *
 * @param   x0  game
 * @param   x1  level .glb to play
 * @retval  None
 */
.global _game_start                                   // other files use it
_game_start:
.game_start_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  mov     x20, x1                                     // keep level
  bl      game_open_window                            // call function
  mov     x0, x20                                     // level
  bl      _world_load                                 // call function
  add     x0, x19, #Game.sfx                          // sounds
  bl      _sfx_load                                   // call function
  mov     x0, x19                                     // game
  bl      game_make_models                            // call function
  mov     x0, x19                                     // game
  bl      game_reset                                  // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Run frames until the window is closed.
 *
 * @details Esc closes it.
 *
 * @param   x0  game
 * @retval  None
 */
.global _game_run                                     // other files use it
_game_run:
.game_run_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
.game_run_Loop:
  bl      _WindowShouldClose                          // call function
  tbnz    w0, #0, .game_run_Return                    // branch if closing
  mov     x0, x19                                     // game
  bl      game_frame                                  // call function
  b       .game_run_Loop                              // repeat
.game_run_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Unload every prop model the game loaded.
 *
 * @details The six models lie 136 bytes apart.
 *
 * @param   x0  game
 * @retval  None
 */
game_drop_models:
.game_drop_models_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  add     x19, x0, #Game.door_model                   // first model
  mov     w20, #6                                     // models left
.game_drop_models_Loop:
  mov     x0, x19                                     // model
  bl      _UnloadModel                                // call function
  add     x19, x19, #Model.size                       // next model
  subs    w20, w20, #1                                // one fewer
  b.ne    .game_drop_models_Loop                      // repeat
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Unload everything and close the window.
 *
 * @details In the reverse order of loading.
 *
 * @param   x0  game
 * @retval  None
 */
.global _game_stop                                    // other files use it
_game_stop:
.game_stop_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep game
  bl      game_drop_models                            // call function
  add     x0, x19, #Game.sfx                          // sounds
  bl      _sfx_unload                                 // call function
  bl      _world_unload                               // call function
  bl      _CloseWindow                                // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
game_quarter:
  .float  90.0                                        // a quarter turn, in degrees
game_item_spin:
  .float  60.0                                        // gear degrees each second
game_god_keys:
  .long   71, 79, 68                                  // the keys G, O, D
game_stride:
  .float  1.8                                         // meters between footsteps
game_reach:
  .float  2.6                                         // reach of the exit
game_radius:
  .float  0.35                                        // how wide the player is
game_eye:
  .float  1.7                                         // eye height
game_motor_off:
  .float  0.4375                                      // motor from drone center
game_rotor_y:
  .float  0.1640625                                   // rotor above drone center
game_gun_scale:
  .float  0.85                                        // size of the gun model
game_gun_reach:
  .float  0.42                                        // gun ahead of the eye
game_gun_kick:
  .float  0.06                                        // recoil for each second of cooldown
game_gun_right:
  .float  0.16                                        // gun right of the eye
game_gun_down:
  .float  -0.22                                       // gun below the eye
game_barrel:
  .float  0.74                                        // muzzle ahead of the gun
game_flash_core:
  .float  0.05                                        // radius of the flash core
game_flash_glow:
  .float  0.09                                        // radius of the flash glow
game_frame_max:
  .float  0.05                                        // longest step one frame takes

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
game_title:
  .asciz  "kA"                                        // window title
game_door_glb:
  .asciz  "assets/door.glb"                           // door leaf
game_item_glb:
  .asciz  "assets/item.glb"                           // inventory piece
game_exit_glb:
  .asciz  "assets/exit.glb"                           // exit pillar
game_drone_glb:
  .asciz  "assets/drone.glb"                          // drone body
game_rotor_glb:
  .asciz  "assets/rotor.glb"                          // drone rotor
game_gun_glb:
  .asciz  "assets/gun.glb"                            // shotgun
game_exit_kind:
  .asciz  "exit"                                      // marker kind
game_win_text:
  .asciz  "YOU WIN"                                   // end message
game_lost_text:
  .asciz  "GAME OVER"                                 // end message
game_count_text:
  .asciz  "Pieces: %d / %d   Drones: %d"              // status line
game_help_text:
  .ascii  "Mouse aim, WASD move, "                    // hint, first half
  .asciz  "click to shoot, E for doors/exit"          // end
game_score_text:
  .asciz  "Score: %d"                                 // score line
game_god_text:
  .asciz  "GOD"                                       // cheat tag
