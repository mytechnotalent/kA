/**
 * FILE: player.s
 *
 * DESCRIPTION:
 * The player: where they stand, the way they face, how they walk and turn,
 * and the first-person camera built from them.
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
 * @brief   Move the player a distance along a flat direction.
 *
 * @details Only X and Z change.
 *
 * @param   x0  player
 * @param   s0  flat direction (s0 to s2)
 * @param   s3  how far to move, in meters
 * @retval  None
 */
player_step:
.player_step_Start:
  ldr     s4, [x0, #Player.position]                  // load x
  fmadd   s4, s0, s3, s4                              // move along x
  str     s4, [x0, #Player.position]                  // store x
  ldr     s4, [x0, #8]                                // load z
  fmadd   s4, s2, s3, s4                              // move along z
  str     s4, [x0, #8]                                // store z
  ret                                                 // return to caller

/**
 * @brief   Hold the up-and-down look within the limit the player can crane to.
 *
 * @details The limit is 1.3 radians either way.
 *
 * @param   x0  player
 * @retval  None
 */
player_clamp:
.player_clamp_Start:
  adrp    x9, player_pitch@PAGE                       // load page of limit
  ldr     s1, [x9, player_pitch@PAGEOFF]              // load limit
  ldr     s0, [x0, #Player.pitch]                     // load look angle
  fcmp    s0, s1                                      // too far up
  fcsel   s0, s1, s0, gt                              // hold it
  fneg    s1, s1                                      // lower limit
  fcmp    s0, s1                                      // too far down
  fcsel   s0, s1, s0, mi                              // hold it
  str     s0, [x0, #Player.pitch]                     // store look angle
  ret                                                 // return to caller

/**
 * @brief   Set the player on the level's player marker, facing its way.
 *
 * @details Without a marker the player stands at the origin.
 *
 * @param   x0  player to set
 * @retval  None
 */
.global _player_init                                  // other files use it
_player_init:
.player_init_Find:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep player
  adrp    x0, player_kind@PAGE                        // load page of "player"
  add     x0, x0, player_kind@PAGEOFF                 // load address of "player"
  mov     w1, #0                                      // the first one
  bl      _level_marker                               // call function
  fmov    s0, wzr                                     // at.x = 0
  fmov    s1, wzr                                     // at.y = 0
  fmov    s2, wzr                                     // at.z = 0
  fmov    s3, wzr                                     // yaw = 0
  cbz     x0, .player_init_Place                      // branch if there is no marker
  ldp     s0, s1, [x0, #Marker.pos]                   // load at x, y
  ldr     s2, [x0, #16]                               // load at z
  ldr     s3, [x0, #Marker.yaw]                       // load facing
.player_init_Place:
  adrp    x9, player_eye@PAGE                         // load page of eye height
  ldr     s4, [x9, player_eye@PAGEOFF]                // load eye height
  fadd    s1, s1, s4                                  // eyes above the floor
  stp     s0, s1, [x19]                               // store x, y
  str     s2, [x19, #8]                               // store z
  str     s3, [x19, #Player.yaw]                      // store facing
  str     wzr, [x19, #Player.pitch]                   // look level
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Get the way the player faces, including the up or down look.
 *
 * @details A vector of length one.
 *
 * @param   x0  player
 * @retval  s0  way the player aims (s0 to s2)
 */
.global _player_forward                               // other files use it
_player_forward:
.player_forward_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  stp     d8, d9, [sp, #32]                           // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep player
  ldr     s0, [x19, #Player.pitch]                    // load look angle
  bl      _cosf                                       // call function
  fmov    s8, s0                                      // cp
  ldr     s0, [x19, #Player.yaw]                      // load facing
  bl      _sinf                                       // call function
  fmul    s9, s0, s8                                  // x = sin(yaw) * cp
  ldr     s0, [x19, #Player.yaw]                      // load facing
  bl      _cosf                                       // call function
  fneg    s0, s0                                      // away from the camera is -z
  fmul    s8, s0, s8                                  // z = -cos(yaw) * cp
  ldr     s0, [x19, #Player.pitch]                    // load look angle
  bl      _sinf                                       // call function
  fmov    s1, s0                                      // y = sin(pitch)
  fmov    s0, s9                                      // x
  fmov    s2, s8                                      // z
  ldr     x19, [sp, #16]                              // restore register
  ldp     d8, d9, [sp, #32]                           // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Get the way to the player's right, flat on the floor.
 *
 * @details A vector of length one.
 *
 * @param   x0  player
 * @retval  s0  way to the right (s0 to s2)
 */
.global _player_right                                 // other files use it
_player_right:
.player_right_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #32]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep player
  ldr     s0, [x19, #Player.yaw]                      // load facing
  bl      _cosf                                       // call function
  fmov    s8, s0                                      // x = cos(yaw)
  ldr     s0, [x19, #Player.yaw]                      // load facing
  bl      _sinf                                       // call function
  fmov    s2, s0                                      // z = sin(yaw)
  fmov    s1, wzr                                     // y = 0
  fmov    s0, s8                                      // x
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #32]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Aim the player with the mouse, or the arrow keys.
 *
 * @details s8 holds how far the arrows turn this frame.
 *
 * @param   x0  player
 * @param   s0  seconds since the last frame
 * @retval  None
 */
.global _player_turn                                  // other files use it
_player_turn:
.player_turn_Mouse:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #32]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep player
  fadd    s8, s0, s0                                  // turn = 2.0 * dt
  bl      _GetMouseDelta                              // call function
  adrp    x9, player_mouse@PAGE                       // load page of mouse rate
  ldr     s2, [x9, player_mouse@PAGEOFF]              // load mouse rate
  ldr     s3, [x19, #Player.yaw]                      // load facing
  fmadd   s3, s0, s2, s3                              // turn by the mouse
  str     s3, [x19, #Player.yaw]                      // store facing
  bl      _GetMouseDelta                              // call function
  adrp    x9, player_mouse@PAGE                       // load page of mouse rate
  ldr     s2, [x9, player_mouse@PAGEOFF]              // load mouse rate
  ldr     s3, [x19, #Player.pitch]                    // load look angle
  fmsub   s3, s1, s2, s3                              // mouse up looks up
  str     s3, [x19, #Player.pitch]                    // store look angle
.player_turn_Left:
  mov     w0, #KEY_LEFT                               // left arrow
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_turn_Right                  // branch if not held
  ldr     s0, [x19, #Player.yaw]                      // load facing
  fsub    s0, s0, s8                                  // turn left
  str     s0, [x19, #Player.yaw]                      // store facing
.player_turn_Right:
  mov     w0, #KEY_RIGHT                              // right arrow
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_turn_Up                     // branch if not held
  ldr     s0, [x19, #Player.yaw]                      // load facing
  fadd    s0, s0, s8                                  // turn right
  str     s0, [x19, #Player.yaw]                      // store facing
.player_turn_Up:
  mov     w0, #KEY_UP                                 // up arrow
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_turn_Down                   // branch if not held
  ldr     s0, [x19, #Player.pitch]                    // load look angle
  fadd    s0, s0, s8                                  // look up
  str     s0, [x19, #Player.pitch]                    // store look angle
.player_turn_Down:
  mov     w0, #KEY_DOWN                               // down arrow
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_turn_Limit                  // branch if not held
  ldr     s0, [x19, #Player.pitch]                    // load look angle
  fsub    s0, s0, s8                                  // look down
  str     s0, [x19, #Player.pitch]                    // store look angle
.player_turn_Limit:
  mov     x0, x19                                     // player
  bl      player_clamp                                // call function
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #32]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Walk the player with the W, A, S and D keys.
 *
 * @details Stack: flat at 32, right at 44. s8 holds the step.
 *
 * @param   x0  player
 * @param   s0  seconds since the last frame
 * @retval  None
 */
.global _player_walk                                  // other files use it
_player_walk:
.player_walk_Ways:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep player
  fmov    s1, #4.0                                    // walking speed
  fmul    s8, s0, s1                                  // step this frame
  ldr     s0, [x19, #Player.yaw]                      // load facing
  bl      _sinf                                       // call function
  str     s0, [sp, #32]                               // flat.x = sin(yaw)
  str     wzr, [sp, #36]                              // flat.y = 0
  ldr     s0, [x19, #Player.yaw]                      // load facing
  bl      _cosf                                       // call function
  fneg    s0, s0                                      // ahead is -z
  str     s0, [sp, #40]                               // flat.z = -cos(yaw)
  mov     x0, x19                                     // player
  bl      _player_right                               // call function
  stp     s0, s1, [sp, #44]                           // keep right x, y
  str     s2, [sp, #52]                               // keep right z
.player_walk_W:
  mov     w0, #KEY_W                                  // forward
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_walk_S                      // branch if not held
  ldp     s0, s1, [sp, #32]                           // flat x, y
  ldr     s2, [sp, #40]                               // flat z
  fmov    s3, s8                                      // step
  mov     x0, x19                                     // player
  bl      player_step                                 // call function
.player_walk_S:
  mov     w0, #KEY_S                                  // backward
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_walk_D                      // branch if not held
  ldp     s0, s1, [sp, #32]                           // flat x, y
  ldr     s2, [sp, #40]                               // flat z
  fneg    s3, s8                                      // step back
  mov     x0, x19                                     // player
  bl      player_step                                 // call function
.player_walk_D:
  mov     w0, #KEY_D                                  // right
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_walk_A                      // branch if not held
  ldp     s0, s1, [sp, #44]                           // right x, y
  ldr     s2, [sp, #52]                               // right z
  fmov    s3, s8                                      // step
  mov     x0, x19                                     // player
  bl      player_step                                 // call function
.player_walk_A:
  mov     w0, #KEY_A                                  // left
  bl      _IsKeyDown                                  // call function
  tbz     w0, #0, .player_walk_Return                 // branch if not held
  ldp     s0, s1, [sp, #44]                           // right x, y
  ldr     s2, [sp, #52]                               // right z
  fneg    s3, s8                                      // step left
  mov     x0, x19                                     // player
  bl      player_step                                 // call function
.player_walk_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Build the first-person camera that sees through the player.
 *
 * @details 70 degrees of view, Y is up.
 *
 * @param   x0  player
 * @param   x8  address that receives the Camera3D
 * @retval  None
 */
.global _player_camera                                // other files use it
_player_camera:
.player_camera_Look:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep player
  mov     x20, x8                                     // keep camera
  bl      _player_forward                             // call function
.player_camera_Fill:
  ldp     s3, s4, [x19]                               // load position x, y
  ldr     s5, [x19, #8]                               // load position z
  stp     s3, s4, [x20, #Camera3D.position]           // camera position x, y
  str     s5, [x20, #8]                               // camera position z
  fmov    s6, s0                                      // keep look x
  fmov    s7, s1                                      // keep look y
  fmov    s16, s2                                     // keep look z
  fmov    s0, s3                                      // position x
  fmov    s1, s4                                      // position y
  fmov    s2, s5                                      // position z
  fmov    s3, s6                                      // look x
  fmov    s4, s7                                      // look y
  fmov    s5, s16                                     // look z
  bl      _Vector3Add                                 // position + look
  stp     s0, s1, [x20, #Camera3D.target]             // store target x, y
  str     s2, [x20, #20]                              // store target z
  str     wzr, [x20, #Camera3D.up]                    // up x = 0
  fmov    s3, #1.0                                    // load one
  str     s3, [x20, #28]                              // up y = 1
  str     wzr, [x20, #32]                             // up z = 0
  adrp    x9, player_fov@PAGE                         // load page of view angle
  ldr     s3, [x9, player_fov@PAGEOFF]                // load view angle
  str     s3, [x20, #Camera3D.fovy]                   // store view angle
  str     wzr, [x20, #Camera3D.projection]            // perspective
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
player_eye:
  .float  1.7                                         // eye height, in meters
player_mouse:
  .float  0.0025                                      // radians for each pixel of mouse
player_pitch:
  .float  1.3                                         // how far up or down to look
player_fov:
  .float  70.0                                        // degrees of view

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
player_kind:
  .asciz  "player"                                    // marker kind
