/**
 * FILE: door.s
 *
 * DESCRIPTION:
 * The sliding doors in the doorways: toggled with E, animated open and shut,
 * and solid to the player while they are closed.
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
 * @brief   Give the floor box a shut door fills in its doorway.
 *
 * @details 2.5 m along the wall and 0.5 m through it.
 *
 * @param   x0  door
 * @retval  s0  box (min x, min z, max x, max z in s0 to s3)
 */
door_box:
.door_box_Half:
  ldr     w9, [x0, #Door.along_x]                     // load slide axis
  fmov    s4, #1.25                                   // half the door's width
  fmov    s5, #0.25                                   // half its thickness
  cmp     w9, #0                                      // does it slide along z
  fcsel   s6, s4, s5, ne                              // half size on x
  fcsel   s7, s5, s4, ne                              // half size on z
.door_box_Edges:
  ldr     s16, [x0, #Door.center]                     // load center x
  ldr     s17, [x0, #8]                               // load center z
  fsub    s0, s16, s6                                 // min x
  fsub    s1, s17, s7                                 // min z
  fadd    s2, s16, s6                                 // max x
  fadd    s3, s17, s7                                 // max z
  ret                                                 // return to caller

/**
 * @brief   Give the floor box a door's slab still fills in its doorway.
 *
 * @details The box shrinks as the slab slides into the wall.
 *
 * @param   x0  door
 * @retval  w0  one if any of the slab is still in the way
 * @retval  s0  box (min x, min z, max x, max z in s0 to s3)
 */
door_solid:
.door_solid_Start:
  ldr     s0, [x0, #Door.open]                        // load how far it is open
  adrp    x9, door_hidden@PAGE                        // load page of the limit
  ldr     s1, [x9, door_hidden@PAGEOFF]               // load 0.9
  fcmp    s0, s1                                      // is it out of the way
  b.ge    .door_solid_Gone                            // branch if it is
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep door
  bl      door_box                                    // call function
  ldr     s4, [x19, #Door.open]                       // load how far it is open
  fmov    s5, #2.5                                    // door width
  fmadd   s6, s4, s5, s0                              // min x slid along
  fmadd   s7, s4, s5, s1                              // min z slid along
  ldr     w9, [x19, #Door.along_x]                    // load slide axis
  cmp     w9, #0                                      // does it slide along z
  fcsel   s0, s6, s0, ne                              // slid on x
  fcsel   s1, s1, s7, ne                              // slid on z
  mov     w0, #1                                      // still in the way
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller
.door_solid_Gone:
  mov     w0, #0                                      // nothing left
  ret                                                 // return to caller

/**
 * @brief   Note one door as the nearest so far, if it is closer.
 *
 * @details Measures from the middle of the doorway.
 *
 * @param   x0  doors
 * @param   w1  door to weigh
 * @param   s0  player position (s0 to s2)
 * @param   x2  index of the nearest so far; may be set
 * @param   x3  distance of the nearest so far; may be set
 * @retval  None
 */
door_weigh:
.door_weigh_Measure:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  fmov    s3, s0                                      // player x
  fmov    s4, s1                                      // player y
  fmov    s5, s2                                      // player z
  mov     w9, #Door.size                              // bytes of a door
  smaddl  x9, w1, w9, x0                              // address of this door
  ldp     s0, s1, [x9]                                // load center x, y
  ldr     s2, [x9, #8]                                // load center z
  bl      _Vector3Distance                            // call function
  ldr     s1, [x3]                                    // load best distance
  fcmp    s0, s1                                      // is this one closer
  b.pl    .door_weigh_Return                          // branch if not
  str     s0, [x3]                                    // store best distance
  str     w1, [x2]                                    // store best door
.door_weigh_Return:
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Find the door nearest the player within reach.
 *
 * @details Reach is 2.6 m.
 *
 * @param   x0  doors
 * @param   w1  how many doors there are
 * @param   s0  player position (s0 to s2)
 * @retval  w0  index of the nearest door, or -1
 */
door_nearest:
.door_nearest_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep doors
  mov     w20, w1                                     // keep count
  mov     w21, #0                                     // door number
  stp     s0, s1, [sp, #48]                           // keep player x, y
  str     s2, [sp, #56]                               // keep player z
  mov     w9, #-1                                     // nearest = none
  str     w9, [sp, #40]                               // store it
  adrp    x9, door_range@PAGE                         // load page of reach
  ldr     s3, [x9, door_range@PAGEOFF]                // load reach
  str     s3, [sp, #44]                               // best distance = reach
.door_nearest_Loop:
  cmp     w21, w20                                    // all doors weighed
  b.ge    .door_nearest_Return                        // branch if so
  ldp     s0, s1, [sp, #48]                           // player x, y
  ldr     s2, [sp, #56]                               // player z
  mov     x0, x19                                     // doors
  mov     w1, w21                                     // door number
  add     x2, sp, #40                                 // address of best
  add     x3, sp, #44                                 // address of best distance
  bl      door_weigh                                  // call function
  add     w21, w21, #1                                // next door
  b       .door_nearest_Loop                          // repeat
.door_nearest_Return:
  ldr     w0, [sp, #40]                               // return the nearest
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Slide one door a step toward its target.
 *
 * @details Closes a part of the gap each frame, so it eases in.
 *
 * @param   x0  door to move
 * @param   s0  seconds since the last frame
 * @retval  None
 */
door_step:
.door_step_Start:
  ldr     w9, [x0, #Door.target]                      // load target
  scvtf   s1, w9                                      // goal as a float
  ldr     s2, [x0, #Door.open]                        // load how far it is open
  fsub    s1, s1, s2                                  // gap to the goal
  fmov    s3, #4.0                                    // closing rate
  fmul    s0, s0, s3                                  // dt * 4
  fmov    s3, #1.0                                    // at most the whole gap
  fminnm  s0, s3, s0                                  // part of the gap to close
  fmadd   s2, s1, s0, s2                              // open further by that part
  str     s2, [x0, #Door.open]                        // store how far it is open
  ret                                                 // return to caller

/**
 * @brief   Make a shut door from its marker.
 *
 * @details A quarter turn of the marker makes the door slide along Z.
 *
 * @param   x0  door marker
 * @param   x1  door to fill
 * @retval  None
 */
door_from:
.door_from_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep marker
  mov     x20, x1                                     // keep door
  ldr     s0, [x19, #Marker.yaw]                      // load facing
  bl      _cosf                                       // call function
  fabs    s0, s0                                      // size of the cosine
  adrp    x9, door_turned@PAGE                        // load page of 0.7
  ldr     s1, [x9, door_turned@PAGEOFF]               // load 0.7
  fcmp    s0, s1                                      // is the marker not turned
  cset    w9, gt                                      // one if it slides along x
  str     w9, [x20, #Door.along_x]                    // store slide axis
  ldr     x10, [x19, #Marker.pos]                     // load position x, y
  str     x10, [x20, #Door.center]                    // store center x, y
  ldr     w10, [x19, #16]                             // load position z
  str     w10, [x20, #8]                              // store center z
  str     wzr, [x20, #Door.open]                      // shut
  str     wzr, [x20, #Door.target]                    // staying shut
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Fill in the level's doors and report how many there are.
 *
 * @details One door for every door marker, at most DOOR_MAX.
 *
 * @param   x0  doors to fill
 * @param   x1  receives the number of doors placed
 * @retval  None
 */
.global _doors_init                                   // other files use it
_doors_init:
.doors_init_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep doors
  mov     x20, x1                                     // keep count address
  mov     w21, #0                                     // doors placed
.doors_init_Loop:
  cmp     w21, #DOOR_MAX                              // is the array full
  b.ge    .doors_init_Return                          // branch if so
  adrp    x0, door_kind@PAGE                          // load page of "door"
  add     x0, x0, door_kind@PAGEOFF                   // load address of "door"
  mov     w1, w21                                     // which one
  bl      _level_marker                               // call function
  cbz     x0, .doors_init_Return                      // branch if there are no more
  mov     w9, #Door.size                              // bytes of a door
  smaddl  x1, w21, w9, x19                            // address of this door
  bl      door_from                                   // call function
  add     w21, w21, #1                                // next door
  b       .doors_init_Loop                            // repeat
.doors_init_Return:
  str     w21, [x20]                                  // report the count
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Toggle the door nearest the player, if one is in reach.
 *
 * @details An open door starts to shut and a shut one to open.
 *
 * @param   x0  doors
 * @param   w1  how many doors there are
 * @param   s0  player position (s0 to s2)
 * @retval  w0  one if a door was toggled, else zero
 */
.global _door_toggle_near                             // other files use it
_door_toggle_near:
.door_toggle_near_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep doors
  bl      door_nearest                                // call function
  tbnz    w0, #31, .door_toggle_near_None             // branch if none is near
  mov     w9, #Door.size                              // bytes of a door
  smaddl  x9, w0, w9, x19                             // address of that door
  ldr     w10, [x9, #Door.target]                     // load target
  cmp     w10, #0                                     // was it shutting
  cset    w10, eq                                     // then open, else shut
  str     w10, [x9, #Door.target]                     // store target
  mov     w0, #1                                      // a door was toggled
  b       .door_toggle_near_Return                    // done
.door_toggle_near_None:
  mov     w0, #0                                      // nothing toggled
.door_toggle_near_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Slide every door a little toward its open or shut target.
 *
 * @details Calls door_step for each.
 *
 * @param   x0  doors
 * @param   w1  how many doors there are
 * @param   s0  seconds since the last frame
 * @retval  None
 */
.global _doors_update                                 // other files use it
_doors_update:
.doors_update_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     d8, [sp, #32]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first door
  mov     w20, w1                                     // doors left
  fmov    s8, s0                                      // keep dt
.doors_update_Loop:
  cmp     w20, #0                                     // any door left
  b.le    .doors_update_Return                        // branch if not
  mov     x0, x19                                     // door
  fmov    s0, s8                                      // dt
  bl      door_step                                   // call function
  add     x19, x19, #Door.size                        // next door
  sub     w20, w20, #1                                // one fewer
  b       .doors_update_Loop                          // repeat
.doors_update_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     d8, [sp, #32]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Push a walker out of every slab still in its doorway.
 *
 * @details A slab stays solid until it has slid into the wall.
 *
 * @param   x0  doors
 * @param   w1  how many doors there are
 * @param   x2  player position; X and Z may change
 * @param   s0  how wide the player is, in meters
 * @retval  None
 */
.global _doors_collide                                // other files use it
_doors_collide:
.doors_collide_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  str     d8, [sp, #48]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first door
  mov     w20, w1                                     // doors left
  mov     x21, x2                                     // keep position
  fmov    s8, s0                                      // keep radius
.doors_collide_Loop:
  cmp     w20, #0                                     // any door left
  b.le    .doors_collide_Return                       // branch if not
  mov     x0, x19                                     // door
  bl      door_solid                                  // call function
  cbz     w0, .doors_collide_Next                     // branch if the way is clear
  mov     x0, x21                                     // position
  fmov    s4, s8                                      // radius
  bl      _box_push                                   // call function
.doors_collide_Next:
  add     x19, x19, #Door.size                        // next door
  sub     w20, w20, #1                                // one fewer
  b       .doors_collide_Loop                         // repeat
.doors_collide_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldr     d8, [sp, #48]                               // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Test whether a shut door stands between two points.
 *
 * @details Only the floor plan counts, not the height.
 *
 * @param   x0  doors
 * @param   w1  how many doors there are
 * @param   s0  one point (s0 to s2)
 * @param   s3  the other point (s3 to s5)
 * @retval  w0  one if a shut door is in the way, else zero
 */
.global _doors_block                                  // other files use it
_doors_block:
.doors_block_Start:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first door
  mov     w20, w1                                     // doors left
  stp     s0, s1, [sp, #32]                           // keep from x, y
  stp     s2, s3, [sp, #40]                           // keep from z, to x
  stp     s4, s5, [sp, #48]                           // keep to y, z
.doors_block_Loop:
  cmp     w20, #0                                     // any door left
  b.le    .doors_block_Clear                          // branch if not
  mov     x0, x19                                     // door
  bl      door_solid                                  // call function
  cbz     w0, .doors_block_Next                       // branch if the way is clear
  ldp     s4, s5, [sp, #32]                           // from x, y
  ldr     s6, [sp, #40]                               // from z
  sub     sp, sp, #16                                 // room for the second point
  ldr     s16, [sp, #60]                              // to x
  str     s16, [sp]                                   // pass to x
  ldp     s16, s17, [sp, #64]                         // to y, z
  stp     s16, s17, [sp, #4]                          // pass to y, z
  bl      _box_crosses                                // call function
  add     sp, sp, #16                                 // free the room
  cbnz    w0, .doors_block_Return                     // branch if the door is in the way
.doors_block_Next:
  add     x19, x19, #Door.size                        // next door
  sub     w20, w20, #1                                // one fewer
  b       .doors_block_Loop                           // repeat
.doors_block_Clear:
  mov     w0, #0                                      // nothing in the way
.doors_block_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give the center of a door's slab, slid by how far it is open.
 *
 * @details The slab's center is 1.5 m above the floor.
 *
 * @param   x0  door
 * @retval  s0  slab center (s0 to s2)
 */
.global _door_slab_pos                                // other files use it
_door_slab_pos:
.door_slab_pos_Start:
  ldr     s3, [x0, #Door.open]                        // load how far it is open
  fmov    s4, #2.5                                    // door width
  fmul    s3, s3, s4                                  // how far it has slid
  ldr     w9, [x0, #Door.along_x]                     // load slide axis
  fmov    s5, wzr                                     // zero
  cmp     w9, #0                                      // does it slide along z
  fcsel   s4, s3, s5, ne                              // slide along x
  fcsel   s5, s5, s3, ne                              // slide along z
  ldp     s0, s1, [x0]                                // load center x, y
  ldr     s2, [x0, #8]                                // load center z
  fadd    s0, s0, s4                                  // add the x slide
  fmov    s6, #1.5                                    // height of the slab's middle
  fadd    s1, s1, s6                                  // raise it
  fadd    s2, s2, s5                                  // add the z slide
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
door_range:
  .float  2.6                                         // reach of the E key, in meters
door_hidden:
  .float  0.9                                         // open this far, the slab is gone
door_turned:
  .float  0.7                                         // cosine that splits the two axes

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
door_kind:
  .asciz  "door"                                      // marker kind
