/**
 * FILE: drone.s
 *
 * DESCRIPTION:
 * The hunter drones: small flying robots that slowly chase the player, hurt
 * on contact, and burst when the shotgun catches them.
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
 * @brief   Move a drone out until it is a gap away from a point.
 *
 * @details Only X and Z change.
 *
 * @param   x0  drone
 * @param   s0  the point (s0 to s2)
 * @param   s3  the gap to keep, in meters
 * @retval  None
 */
drone_shove:
.drone_shove_Start:
  ldr     s4, [x0]                                    // load pos x
  ldr     s5, [x0, #8]                                // load pos z
  fsub    s4, s4, s0                                  // x from the point
  fsub    s5, s5, s2                                  // z from the point
  fmul    s6, s5, s5                                  // z squared
  fmadd   s6, s4, s4, s6                              // plus x squared
  fsqrt   s6, s6                                      // distance
  fcmp    s6, s3                                      // far enough already
  b.ge    .drone_shove_Return                         // branch if so
  adrp    x9, drone_still@PAGE                        // load page of tiny distance
  ldr     s7, [x9, drone_still@PAGEOFF]               // load tiny distance
  fcmp    s6, s7                                      // on the very same spot
  b.pl    .drone_shove_Out                            // branch if not
  ldr     s4, [x0]                                    // load pos x
  fadd    s4, s4, s3                                  // step aside along x
  str     s4, [x0]                                    // store pos x
  ret                                                 // return to caller
.drone_shove_Out:
  fdiv    s4, s4, s6                                  // unit x
  fmadd   s4, s4, s3, s0                              // a gap out along x
  fdiv    s5, s5, s6                                  // unit z
  fmadd   s5, s5, s3, s2                              // a gap out along z
  str     s4, [x0]                                    // store pos x
  str     s5, [x0, #8]                                // store pos z
.drone_shove_Return:
  ret                                                 // return to caller

/**
 * @brief   Keep one drone out of the others, the player, the post, the walls
 *          and the doors.
 *
 * @details Walls go last, so nothing can shove a drone into one.
 *
 * @param   x0  drones
 * @param   w1  how many drones there are
 * @param   w2  the drone to settle
 * @param   x3  doors
 * @param   w4  how many doors there are
 * @param   s0  player position (s0 to s2)
 * @retval  None
 */
drone_settle:
.drone_settle_Start:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  str     x23, [sp, #48]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // drones
  mov     w20, w1                                     // count
  mov     x21, x3                                     // doors
  mov     w22, w4                                     // door count
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x23, w2, w9, x0                             // the drone to settle
  stp     s0, s1, [sp, #64]                           // keep player x, y
  str     s2, [sp, #72]                               // keep player z
.drone_settle_Loop:
  cmp     w20, #0                                     // any drone left
  b.le    .drone_settle_Player                        // branch if not
  cmp     x19, x23                                    // is it this one
  b.eq    .drone_settle_Next                          // branch if so
  ldr     w9, [x19, #Drone.alive]                     // load alive
  cbz     w9, .drone_settle_Next                      // branch if it is gone
  mov     x0, x23                                     // this drone
  ldp     s0, s1, [x19]                               // the other's x, y
  ldr     s2, [x19, #8]                               // the other's z
  adrp    x9, drone_apart@PAGE                        // load page of the gap
  ldr     s3, [x9, drone_apart@PAGEOFF]               // two drone radii
  bl      drone_shove                                 // call function
.drone_settle_Next:
  add     x19, x19, #Drone.size                       // next drone
  sub     w20, w20, #1                                // one fewer
  b       .drone_settle_Loop                          // repeat
.drone_settle_Player:
  mov     x0, x23                                     // this drone
  ldp     s0, s1, [sp, #64]                           // player x, y
  ldr     s2, [sp, #72]                               // player z
  adrp    x9, drone_berth@PAGE                        // load page of the gap
  ldr     s3, [x9, drone_berth@PAGEOFF]               // drone and player radii
  bl      drone_shove                                 // call function
.drone_settle_Solids:
  mov     x0, x23                                     // place of the drone
  adrp    x9, drone_reach@PAGE                        // load page of radius
  ldr     s0, [x9, drone_reach@PAGEOFF]               // load radius
  bl      _post_push                                  // call function
  mov     x0, x23                                     // place
  adrp    x9, drone_reach@PAGE                        // load page of radius
  ldr     s0, [x9, drone_reach@PAGEOFF]               // load radius
  bl      _world_collide                              // call function
  mov     x0, x21                                     // doors
  mov     w1, w22                                     // door count
  mov     x2, x23                                     // place
  adrp    x9, drone_reach@PAGE                        // load page of radius
  ldr     s0, [x9, drone_reach@PAGEOFF]               // load radius
  bl      _doors_collide                              // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldr     x23, [sp, #48]                              // restore register
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Test whether a short step along a way is free of walls.
 *
 * @details Pushes a copy of the place ahead and sees whether it moved.
 *
 * @param   s0  where the drone is (s0 to s2)
 * @param   s3  the way it wants to go (s3 to s5)
 * @retval  w0  one if nothing would push it back
 */
drone_clear:
.drone_clear_Ahead:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  stp     s0, s1, [sp, #16]                           // keep pos x, y
  str     s2, [sp, #24]                               // keep pos z
  fmov    s0, s3                                      // way x
  fmov    s1, s4                                      // way y
  fmov    s2, s5                                      // way z
  bl      _Vector3Normalize                           // call function
  adrp    x9, drone_probe@PAGE                        // load page of probe length
  ldr     s3, [x9, drone_probe@PAGEOFF]               // load probe length
  bl      _Vector3Scale                               // call function
  fmov    s3, s0                                      // step x
  fmov    s4, s1                                      // step y
  fmov    s5, s2                                      // step z
  ldp     s0, s1, [sp, #16]                           // pos x, y
  ldr     s2, [sp, #24]                               // pos z
  bl      _Vector3Add                                 // call function
  stp     s0, s1, [sp, #32]                           // keep ahead x, y
  str     s2, [sp, #40]                               // keep ahead z
  stp     s0, s1, [sp, #48]                           // held = ahead x, y
  str     s2, [sp, #56]                               // held = ahead z
.drone_clear_Push:
  add     x0, sp, #48                                 // address of held
  adrp    x9, drone_reach@PAGE                        // load page of radius
  ldr     s0, [x9, drone_reach@PAGEOFF]               // load radius
  bl      _world_collide                              // call function
  ldp     s0, s1, [sp, #48]                           // held x, y
  ldr     s2, [sp, #56]                               // held z
  ldp     s3, s4, [sp, #32]                           // ahead x, y
  ldr     s5, [sp, #40]                               // ahead z
  bl      _Vector3Distance                            // call function
  adrp    x9, drone_still@PAGE                        // load page of 0.001
  ldr     s1, [x9, drone_still@PAGEOFF]               // load 0.001
  fcmp    s0, s1                                      // did it stay put
  cset    w0, mi                                      // one if so
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Pick the way to fly: at the player, or sideways while that way is
 *          still blocked.
 *
 * @details The drone's dodge time runs down while it slides.
 *
 * @param   x0  drone
 * @param   s0  player position (s0 to s2)
 * @param   s3  seconds since the last frame
 * @retval  s0  unit direction on the floor, or zero to hover (s0 to s2)
 */
drone_heading:
.drone_heading_Aim:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep drone
  fmov    s8, s3                                      // keep dt
  ldr     s4, [x19, #Drone.pos]                       // load pos x
  fsub    s0, s0, s4                                  // to.x
  ldr     s4, [x19, #8]                               // load pos z
  fsub    s2, s2, s4                                  // to.z
  str     s0, [sp, #32]                               // keep to x
  str     wzr, [sp, #36]                              // to.y = 0
  str     s2, [sp, #40]                               // keep to z
.drone_heading_Dodge:
  ldr     s4, [x19, #Drone.dodge]                     // load slide time left
  fcmp    s4, #0.0                                    // is it sliding
  b.le    .drone_heading_Chase                        // branch if not
  ldp     s0, s1, [x19]                               // load pos x, y
  ldr     s2, [x19, #8]                               // load pos z
  ldp     s3, s4, [sp, #32]                           // to x, y
  ldr     s5, [sp, #40]                               // to z
  bl      drone_clear                                 // call function
  cbnz    w0, .drone_heading_Chase                    // branch if the way is clear again
  ldr     s0, [x19, #Drone.dodge]                     // load slide time left
  fsub    s0, s0, s8                                  // run it down
  str     s0, [x19, #Drone.dodge]                     // store it
  ldp     s0, s1, [x19, #Drone.slide]                 // load slide x, y
  ldr     s2, [x19, #28]                              // load slide z
  b       .drone_heading_Return                       // fly sideways
.drone_heading_Chase:
  ldp     s0, s1, [sp, #32]                           // to x, y
  ldr     s2, [sp, #40]                               // to z
  bl      _Vector3Length                              // call function
  fmov    s1, #1.5                                    // standoff distance
  fcmp    s0, s1                                      // is the player farther
  b.gt    .drone_heading_Toward                       // branch if so
  fmov    s0, wzr                                     // hover x
  fmov    s1, wzr                                     // hover y
  fmov    s2, wzr                                     // hover z
  b       .drone_heading_Return                       // done
.drone_heading_Toward:
  ldp     s0, s1, [sp, #32]                           // to x, y
  ldr     s2, [sp, #40]                               // to z
  bl      _Vector3Normalize                           // call function
.drone_heading_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Fly one drone one step and set its hovering height.
 *
 * @details The height bobs 0.0625 m with the rotor angle.
 *
 * @param   x0  drone
 * @param   s0  player position (s0 to s2)
 * @param   s3  seconds since the last frame
 * @retval  None
 */
drone_chase:
.drone_chase_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep drone
  fmov    s8, s3                                      // keep dt
  bl      drone_heading                               // call function
.drone_chase_Move:
  adrp    x9, drone_speed@PAGE                        // load page of speed
  ldr     s3, [x9, drone_speed@PAGEOFF]               // load speed
  fmul    s0, s0, s3                                  // way.x * speed
  ldr     s4, [x19, #Drone.pos]                       // load pos x
  fmadd   s4, s0, s8, s4                              // move by it * dt
  str     s4, [x19, #Drone.pos]                       // store pos x
  fmul    s2, s2, s3                                  // way.z * speed
  ldr     s4, [x19, #8]                               // load pos z
  fmadd   s4, s2, s8, s4                              // move by it * dt
  str     s4, [x19, #8]                               // store pos z
.drone_chase_Bob:
  ldr     s0, [x19, #Drone.spin]                      // load rotor angle
  adrp    x9, drone_deg@PAGE                          // load page of DEG2RAD
  ldr     s1, [x9, drone_deg@PAGEOFF]                 // load DEG2RAD
  fmul    s0, s0, s1                                  // to radians
  fmov    s1, #0.125                                  // one eighth
  fmul    s0, s0, s1                                  // slow the bob
  bl      _sinf                                       // call function
  adrp    x9, drone_bob@PAGE                          // load page of bob height
  ldr     s1, [x9, drone_bob@PAGEOFF]                 // load bob height
  ldr     s2, [x19, #Drone.home_y]                    // load hover height
  fmadd   s0, s1, s0, s2                              // bob around it
  str     s0, [x19, #4]                               // store pos y
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   If something pushed the drone straight back, start sliding round
 *          it, toward whichever side the player is on.
 *
 * @details Stack: push at 32, step at 44, side at 56.
 *
 * @param   x0  drone, already pushed clear
 * @param   s0  the step it tried to fly (s0 to s2)
 * @param   s3  where that step would have taken it (s3 to s5)
 * @retval  None
 */
drone_notice:
.drone_notice_Push:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  str     d8, [sp, #24]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep drone
  stp     s0, s1, [sp, #44]                           // keep step x, y
  str     s2, [sp, #52]                               // keep step z
  ldp     s0, s1, [x19]                               // load pos x, y
  ldr     s2, [x19, #8]                               // load pos z
  bl      _Vector3Subtract                            // pos - wanted
  stp     s0, s1, [sp, #32]                           // keep push x, y
  str     s2, [sp, #40]                               // keep push z
.drone_notice_Facing:
  bl      _Vector3Normalize                           // call function
  stp     s0, s1, [sp, #56]                           // keep unit push x, y
  str     s2, [sp, #64]                               // keep unit push z
  ldp     s0, s1, [sp, #44]                           // step x, y
  ldr     s2, [sp, #52]                               // step z
  bl      _Vector3Normalize                           // call function
  fmov    s3, s0                                      // unit step x
  fmov    s4, s1                                      // unit step y
  fmov    s5, s2                                      // unit step z
  ldp     s0, s1, [sp, #56]                           // unit push x, y
  ldr     s2, [sp, #64]                               // unit push z
  bl      _Vector3DotProduct                          // call function
  adrp    x9, drone_head_on@PAGE                      // load page of -0.97
  ldr     s1, [x9, drone_head_on@PAGEOFF]             // load -0.97
  fcmp    s0, s1                                      // was it pushed straight back
  b.gt    .drone_notice_Return                        // branch if not
.drone_notice_Slide:
  ldr     s0, [sp, #40]                               // push z
  fneg    s0, s0                                      // side.x = -push.z
  fmov    s1, wzr                                     // side.y = 0
  ldr     s2, [sp, #32]                               // side.z = push.x
  bl      _Vector3Normalize                           // call function
  stp     s0, s1, [sp, #56]                           // keep side x, y
  str     s2, [sp, #64]                               // keep side z
  ldp     s3, s4, [sp, #44]                           // step x, y
  ldr     s5, [sp, #52]                               // step z
  bl      _Vector3DotProduct                          // call function
  fmov    s3, #1.0                                    // keep the side
  fmov    s4, #-1.0                                   // or flip it
  fcmp    s0, #0.0                                    // does the side lead back
  fcsel   s3, s4, s3, mi                              // flip if so
  ldp     s0, s1, [sp, #56]                           // side x, y
  ldr     s2, [sp, #64]                               // side z
  bl      _Vector3Scale                               // call function
  stp     s0, s1, [x19, #Drone.slide]                 // store slide x, y
  str     s2, [x19, #28]                              // store slide z
  fmov    s0, #3.0                                    // seconds of sliding
  str     s0, [x19, #Drone.dodge]                     // start the slide
.drone_notice_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldr     d8, [sp, #24]                               // restore register
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Fly one drone, keep it out of walls and shut doors, spin its
 *          rotors.
 *
 * @details Stack: was at 48, wanted at 60, player at 72.
 *
 * @param   x0  drone
 * @param   x1  doors
 * @param   w2  how many doors there are
 * @param   s0  player position (s0 to s2)
 * @param   s3  seconds since the last frame
 * @retval  None
 */
drone_fly:
.drone_fly_Start:
  stp     x29, x30, [sp, #-96]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  str     d8, [sp, #40]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep drone
  mov     x20, x1                                     // keep doors
  mov     w21, w2                                     // keep door count
  fmov    s8, s3                                      // keep dt
  ldp     s4, s5, [x19]                               // load pos x, y
  stp     s4, s5, [sp, #48]                           // was = pos x, y
  ldr     s4, [x19, #8]                               // load pos z
  str     s4, [sp, #56]                               // was = pos z
  bl      drone_chase                                 // call function
  ldp     s4, s5, [x19]                               // load pos x, y
  stp     s4, s5, [sp, #60]                           // wanted = pos x, y
  ldr     s4, [x19, #8]                               // load pos z
  str     s4, [sp, #68]                               // wanted = pos z
.drone_fly_Hold:
  mov     x0, x19                                     // position is the drone's start
  adrp    x9, drone_reach@PAGE                        // load page of radius
  ldr     s0, [x9, drone_reach@PAGEOFF]               // load radius
  bl      _world_collide                              // call function
  mov     x0, x20                                     // doors
  mov     w1, w21                                     // door count
  mov     x2, x19                                     // position
  adrp    x9, drone_reach@PAGE                        // load page of radius
  ldr     s0, [x9, drone_reach@PAGEOFF]               // load radius
  bl      _doors_collide                              // call function
.drone_fly_Notice:
  ldp     s0, s1, [sp, #60]                           // wanted x, y
  ldr     s2, [sp, #68]                               // wanted z
  ldp     s3, s4, [sp, #48]                           // was x, y
  ldr     s5, [sp, #56]                               // was z
  bl      _Vector3Subtract                            // the step = wanted - was
  ldp     s3, s4, [sp, #60]                           // wanted x, y
  ldr     s5, [sp, #68]                               // wanted z
  mov     x0, x19                                     // drone
  bl      drone_notice                                // call function
  adrp    x9, drone_rate@PAGE                         // load page of rotor speed
  ldr     s0, [x9, drone_rate@PAGEOFF]                // load rotor speed
  ldr     s1, [x19, #Drone.spin]                      // load rotor angle
  fmadd   s1, s0, s8, s1                              // turn it by rate * dt
  str     s1, [x19, #Drone.spin]                      // store rotor angle
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldr     d8, [sp, #40]                               // restore register
  ldp     x29, x30, [sp], #96                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Test whether a drone sits inside the shotgun's aim cone and reach.
 *
 * @details Reach is 16 m and the cone is a dot above 0.95.
 *
 * @param   x0  drone
 * @param   s0  where the shot starts (s0 to s2)
 * @param   s3  unit aim direction (s3 to s5)
 * @retval  w0  one if it is in range and in the cone
 */
drone_in_cone:
.drone_in_cone_Range:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  stp     s3, s4, [sp, #16]                           // keep aim x, y
  str     s5, [sp, #24]                               // keep aim z
  fmov    s3, s0                                      // from x
  fmov    s4, s1                                      // from y
  fmov    s5, s2                                      // from z
  ldp     s0, s1, [x0]                                // load pos x, y
  ldr     s2, [x0, #8]                                // load pos z
  bl      _Vector3Subtract                            // to = pos - from
  stp     s0, s1, [sp, #32]                           // keep to x, y
  str     s2, [sp, #40]                               // keep to z
  bl      _Vector3Length                              // call function
  fmov    s1, #16.0                                   // reach of the shotgun
  fcmp    s0, s1                                      // too far
  b.gt    .drone_in_cone_Miss                         // branch if so
  adrp    x9, drone_still@PAGE                        // load page of 0.001
  ldr     s1, [x9, drone_still@PAGEOFF]               // load 0.001
  fcmp    s0, s1                                      // too close to aim at
  b.mi    .drone_in_cone_Miss                         // branch if so
.drone_in_cone_Angle:
  fmov    s3, #1.0                                    // load one
  fdiv    s3, s3, s0                                  // 1 / distance
  ldp     s0, s1, [sp, #32]                           // to x, y
  ldr     s2, [sp, #40]                               // to z
  bl      _Vector3Scale                               // unit way to the drone
  ldp     s3, s4, [sp, #16]                           // aim x, y
  ldr     s5, [sp, #24]                               // aim z
  bl      _Vector3DotProduct                          // call function
  adrp    x9, drone_cone@PAGE                         // load page of 0.95
  ldr     s1, [x9, drone_cone@PAGEOFF]                // load 0.95
  fcmp    s0, s1                                      // inside the cone
  cset    w0, gt                                      // one if so
  b       .drone_in_cone_Return                       // done
.drone_in_cone_Miss:
  mov     w0, #0                                      // out of reach
.drone_in_cone_Return:
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Test whether a shot can hit a drone: alive, in the cone, not
 *          hidden.
 *
 * @details A wall or a shut door hides it.
 *
 * @param   x0  drone
 * @param   x1  doors
 * @param   w2  how many doors there are
 * @param   s0  where the shot starts (s0 to s2)
 * @param   s3  unit aim direction (s3 to s5)
 * @retval  w0  one if the shot can reach it
 */
drone_in_sight:
.drone_in_sight_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep drone
  mov     x20, x1                                     // keep doors
  mov     w21, w2                                     // keep door count
  stp     s0, s1, [sp, #48]                           // keep from x, y
  str     s2, [sp, #56]                               // keep from z
  ldr     w9, [x19, #Drone.alive]                     // load alive
  cbz     w9, .drone_in_sight_Miss                    // branch if it is gone
  bl      drone_in_cone                               // call function
  cbz     w0, .drone_in_sight_Miss                    // branch if outside the cone
.drone_in_sight_Wall:
  ldp     s0, s1, [sp, #48]                           // from x, y
  ldr     s2, [sp, #56]                               // from z
  ldp     s3, s4, [x19]                               // to the drone x, y
  ldr     s5, [x19, #8]                               // to the drone z
  bl      _world_blocks                               // call function
  cbnz    w0, .drone_in_sight_Miss                    // branch if a wall hides it
.drone_in_sight_Door:
  mov     x0, x20                                     // doors
  mov     w1, w21                                     // door count
  ldp     s0, s1, [sp, #48]                           // from x, y
  ldr     s2, [sp, #56]                               // from z
  ldp     s3, s4, [x19]                               // to the drone x, y
  ldr     s5, [x19, #8]                               // to the drone z
  bl      _doors_block                                // call function
  eor     w0, w0, #1                                  // one if no door hides it
  b       .drone_in_sight_Return                      // done
.drone_in_sight_Miss:
  mov     w0, #0                                      // cannot be hit
.drone_in_sight_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Make a living drone hovering over its marker.
 *
 * @details Every other field starts at zero.
 *
 * @param   x0  drone marker
 * @param   x1  drone to fill
 * @retval  None
 */
drone_from:
.drone_from_Start:
  stp     xzr, xzr, [x1]                              // clear bytes 0 to 15
  stp     xzr, xzr, [x1, #16]                         // clear bytes 16 to 31
  str     xzr, [x1, #32]                              // clear bytes 32 to 39
  ldr     x9, [x0, #Marker.pos]                       // load position x, y
  str     x9, [x1, #Drone.pos]                        // store pos x, y
  ldr     w9, [x0, #16]                               // load position z
  str     w9, [x1, #8]                                // store pos z
  mov     w9, #1                                      // it flies
  str     w9, [x1, #Drone.alive]                      // store alive
  ldr     w9, [x1, #4]                                // load pos y
  str     w9, [x1, #Drone.home_y]                     // hover there
  ret                                                 // return to caller

/**
 * @brief   Place a drone on every drone marker and report how many.
 *
 * @details At most DRONE_MAX.
 *
 * @param   x0  drones to fill
 * @param   x1  receives the number of drones placed
 * @retval  None
 */
.global _drones_init                                  // other files use it
_drones_init:
.drones_init_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep drones
  mov     x20, x1                                     // keep count address
  mov     w21, #0                                     // drones placed
.drones_init_Loop:
  cmp     w21, #DRONE_MAX                             // is the array full
  b.ge    .drones_init_Return                         // branch if so
  adrp    x0, drone_kind@PAGE                         // load page of "drone"
  add     x0, x0, drone_kind@PAGEOFF                  // load address of "drone"
  mov     w1, w21                                     // which one
  bl      _level_marker                               // call function
  cbz     x0, .drones_init_Return                     // branch if there are no more
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x1, w21, w9, x19                            // address of this drone
  bl      drone_from                                  // call function
  add     w21, w21, #1                                // next drone
  b       .drones_init_Loop                           // repeat
.drones_init_Return:
  str     w21, [x20]                                  // report the count
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Fly every living drone a step toward the player and spin its
 *          rotors.
 *
 * @details Destroyed drones stay where they are.
 *
 * @param   x0  drones
 * @param   w1  how many drones there are
 * @param   x2  doors
 * @param   w3  how many doors there are
 * @param   s0  player position (s0 to s2)
 * @param   s3  seconds since the last frame
 * @retval  None
 */
.global _drones_update                                // other files use it
_drones_update:
.drones_update_Start:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  stp     x23, x24, [sp, #64]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first drone
  mov     w20, w1                                     // drones left
  mov     w24, w1                                     // drones in all
  mov     x21, x2                                     // keep doors
  mov     w22, w3                                     // keep door count
  stp     s0, s1, [sp, #48]                           // keep player x, y
  stp     s2, s3, [sp, #56]                           // keep player z and dt
.drones_update_Loop:
  cmp     w20, #0                                     // any drone left
  b.le    .drones_update_Settle                       // branch if not
  ldr     w9, [x19, #Drone.alive]                     // load alive
  cbz     w9, .drones_update_Next                     // branch if it is gone
  mov     x0, x19                                     // drone
  mov     x1, x21                                     // doors
  mov     w2, w22                                     // door count
  ldp     s0, s1, [sp, #48]                           // player x, y
  ldp     s2, s3, [sp, #56]                           // player z and dt
  bl      drone_fly                                   // call function
.drones_update_Next:
  add     x19, x19, #Drone.size                       // next drone
  sub     w20, w20, #1                                // one fewer
  b       .drones_update_Loop                         // repeat
.drones_update_Settle:
  mov     w9, #Drone.size                             // bytes of a drone
  sub     w23, w23, w23                               // drone number zero
  sxtw    x10, w24                                    // drones in all
  msub    x19, x10, x9, x19                           // back to the first drone
.drones_update_Each:
  cmp     w23, w24                                    // all drones seen
  b.ge    .drones_update_Return                       // branch if so
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x9, w23, w9, x19                            // this drone
  ldr     w10, [x9, #Drone.alive]                     // load alive
  cbz     w10, .drones_update_Skip                    // branch if it is gone
  mov     x0, x19                                     // drones
  mov     w1, w24                                     // count
  mov     w2, w23                                     // drone number
  mov     x3, x21                                     // doors
  mov     w4, w22                                     // door count
  ldp     s0, s1, [sp, #48]                           // player x, y
  ldr     s2, [sp, #56]                               // player z
  bl      drone_settle                                // call function
.drones_update_Skip:
  add     w23, w23, #1                                // next drone
  b       .drones_update_Each                         // repeat
.drones_update_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x23, x24, [sp, #64]                         // restore registers
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Find a living drone close enough to touch the player.
 *
 * @details Touching is nearer than 1.75 m.
 *
 * @param   x0  drones
 * @param   w1  how many drones there are
 * @param   s0  player position (s0 to s2)
 * @retval  w0  index of a touching drone, or -1
 */
.global _drones_touch                                 // other files use it
_drones_touch:
.drones_touch_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first drone
  mov     w20, w1                                     // count
  mov     w21, #0                                     // drone number
  stp     s0, s1, [sp, #48]                           // keep player x, y
  str     s2, [sp, #56]                               // keep player z
.drones_touch_Loop:
  cmp     w21, w20                                    // all drones seen
  b.ge    .drones_touch_None                          // branch if so
  ldr     w9, [x19, #Drone.alive]                     // load alive
  cbz     w9, .drones_touch_Next                      // branch if it is gone
  ldp     s0, s1, [x19]                               // load pos x, y
  ldr     s2, [x19, #8]                               // load pos z
  ldp     s3, s4, [sp, #48]                           // player x, y
  ldr     s5, [sp, #56]                               // player z
  bl      _Vector3Distance                            // call function
  fmov    s1, #1.75                                   // touching distance
  fcmp    s0, s1                                      // near enough
  b.pl    .drones_touch_Next                          // branch if not
  mov     w0, w21                                     // this one touches
  b       .drones_touch_Return                        // done
.drones_touch_Next:
  add     x19, x19, #Drone.size                       // next drone
  add     w21, w21, #1                                // next number
  b       .drones_touch_Loop                          // repeat
.drones_touch_None:
  mov     w0, #-1                                     // none touches
.drones_touch_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Destroy the nearest living drone in the aim cone that no wall or
 *          shut door hides.
 *
 * @details Stack: from at 80, aim at 92.
 *
 * @param   x0  drones
 * @param   w1  how many drones there are
 * @param   x2  doors
 * @param   w3  how many doors there are
 * @param   s0  where the shot starts (s0 to s2)
 * @param   s3  unit aim direction (s3 to s5)
 * @retval  w0  index of the drone destroyed, or -1
 */
.global _drones_shoot                                 // other files use it
_drones_shoot:
.drones_shoot_Start:
  stp     x29, x30, [sp, #-112]!                      // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  stp     x23, x24, [sp, #48]                         // save registers
  str     d8, [sp, #64]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // drones
  mov     w20, w1                                     // count
  mov     x21, x2                                     // doors
  mov     w22, w3                                     // door count
  mov     w23, #-1                                    // best = none
  mov     w24, #0                                     // drone number
  stp     s0, s1, [sp, #80]                           // keep from x, y
  stp     s2, s3, [sp, #88]                           // keep from z, aim x
  stp     s4, s5, [sp, #96]                           // keep aim y, z
.drones_shoot_Loop:
  cmp     w24, w20                                    // all drones seen
  b.ge    .drones_shoot_Kill                          // branch if so
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x0, w24, w9, x19                            // address of this drone
  mov     x1, x21                                     // doors
  mov     w2, w22                                     // door count
  ldp     s0, s1, [sp, #80]                           // from x, y
  ldp     s2, s3, [sp, #88]                           // from z, aim x
  ldp     s4, s5, [sp, #96]                           // aim y, z
  bl      drone_in_sight                              // call function
  cbz     w0, .drones_shoot_Next                      // branch if it cannot be hit
  tbnz    w23, #31, .drones_shoot_Take                // branch if it is the first
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x9, w24, w9, x19                            // this drone
  ldp     s0, s1, [sp, #80]                           // from x, y
  ldr     s2, [sp, #88]                               // from z
  ldp     s3, s4, [x9]                                // its pos x, y
  ldr     s5, [x9, #8]                                // its pos z
  bl      _Vector3Distance                            // call function
  fmov    s8, s0                                      // distance to this one
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x9, w23, w9, x19                            // best drone
  ldp     s0, s1, [sp, #80]                           // from x, y
  ldr     s2, [sp, #88]                               // from z
  ldp     s3, s4, [x9]                                // its pos x, y
  ldr     s5, [x9, #8]                                // its pos z
  bl      _Vector3Distance                            // call function
  fcmp    s8, s0                                      // is this one nearer
  b.pl    .drones_shoot_Next                          // branch if not
.drones_shoot_Take:
  mov     w23, w24                                    // new best
.drones_shoot_Next:
  add     w24, w24, #1                                // next drone
  b       .drones_shoot_Loop                          // repeat
.drones_shoot_Kill:
  tbnz    w23, #31, .drones_shoot_Return              // branch if nothing was hit
  mov     w9, #Drone.size                             // bytes of a drone
  smaddl  x9, w23, w9, x19                            // best drone
  str     wzr, [x9, #Drone.alive]                     // destroy it
.drones_shoot_Return:
  mov     w0, w23                                     // return the index
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x23, x24, [sp, #48]                         // restore registers
  ldr     d8, [sp, #64]                               // restore register
  ldp     x29, x30, [sp], #112                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Count how many drones are still flying.
 *
 * @details Adds up the alive flags.
 *
 * @param   x0  drones
 * @param   w1  how many drones there are
 * @retval  w0  number still alive
 */
.global _drones_alive                                 // other files use it
_drones_alive:
.drones_alive_Start:
  mov     w9, #0                                      // count
.drones_alive_Loop:
  cmp     w1, #0                                      // any drone left
  b.le    .drones_alive_Return                        // branch if not
  ldr     w10, [x0, #Drone.alive]                     // load alive
  add     w9, w9, w10                                 // count it
  add     x0, x0, #Drone.size                         // next drone
  sub     w1, w1, #1                                  // one fewer
  b       .drones_alive_Loop                          // repeat
.drones_alive_Return:
  mov     w0, w9                                      // return the count
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
drone_bob:
  .float  0.0625                                      // height of the hover bob
drone_probe:
  .float  0.3                                         // how far a sliding drone looks ahead
drone_reach:
  .float  0.8                                         // how wide a drone is, from center
drone_apart:
  .float  1.6                                         // nearest two drones may come
drone_berth:
  .float  1.15                                        // drone radius plus player radius
drone_still:
  .float  0.001                                       // too small a distance to count
drone_speed:
  .float  1.3                                         // meters each second
drone_deg:
  .float  0.0174532925199432957692                    // degrees to radians
drone_head_on:
  .float  -0.97                                       // a push this direct means blocked
drone_cone:
  .float  0.95                                        // smallest aim dot that hits
drone_rate:
  .float  1440.0                                      // rotor degrees each second

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
drone_kind:
  .asciz  "drone"                                     // marker kind
