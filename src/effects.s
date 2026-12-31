/**
 * FILE: effects.s
 *
 * DESCRIPTION:
 * The fire blasts left when a drone is destroyed: a short pool of expanding,
 * fading spheres the game spawns, ticks and draws.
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
 * @brief   Draw one blast as an outer orange and inner yellow fire sphere.
 *
 * @details It grows from 0.35 m by 1 m and fades as its life runs out.
 *
 * @param   x0  blast to draw
 * @retval  None
 */
blast_draw:
.blast_draw_Size:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  stp     d8, d9, [sp, #32]                           // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep blast
  ldr     s0, [x19, #Blast.life]                      // load life left
  adrp    x9, blast_life@PAGE                         // load page of full life
  ldr     s1, [x9, blast_life@PAGEOFF]                // load full life
  fdiv    s0, s0, s1                                  // share of life left
  fmov    s1, #1.0                                    // load one
  fsub    s8, s1, s0                                  // p: 0 at birth, 1 at the end
  adrp    x9, blast_radius@PAGE                       // load page of first radius
  ldr     s0, [x9, blast_radius@PAGEOFF]              // load first radius
  fadd    s9, s0, s8                                  // r = 0.35 + p * 1.0
.blast_draw_Core:
  fmov    s0, #1.0                                    // load one
  fsub    s0, s0, s8                                  // how solid it still is
  ldr     w0, =0xFF78E6FF                             // yellow 255, 230, 120
  bl      _Fade                                       // call function
  adrp    x9, blast_core@PAGE                         // load page of core share
  ldr     s3, [x9, blast_core@PAGEOFF]                // load core share
  fmul    s3, s9, s3                                  // radius of the core
  ldp     s0, s1, [x19]                               // load pos x, y
  ldr     s2, [x19, #8]                               // load pos z
  bl      _DrawSphere                                 // call function
.blast_draw_Shell:
  fmov    s0, #1.0                                    // load one
  fsub    s0, s0, s8                                  // how solid it still is
  ldr     w0, =0xFF1E8CFF                             // orange 255, 140, 30
  bl      _Fade                                       // call function
  fmov    s3, s9                                      // radius of the shell
  ldp     s0, s1, [x19]                               // load pos x, y
  ldr     s2, [x19, #8]                               // load pos z
  bl      _DrawSphere                                 // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     d8, d9, [sp, #32]                           // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Clear the whole blast pool so every slot is free.
 *
 * @details A slot without life left is free.
 *
 * @param   x0  pool, BLAST_MAX long
 * @retval  None
 */
.global _blasts_init                                  // other files use it
_blasts_init:
.blasts_init_Start:
  mov     w9, #BLAST_MAX                              // slots left
.blasts_init_Loop:
  str     wzr, [x0, #Blast.life]                      // free the slot
  add     x0, x0, #Blast.size                         // next slot
  subs    w9, w9, #1                                  // one fewer
  b.ne    .blasts_init_Loop                           // repeat
  ret                                                 // return to caller

/**
 * @brief   Light a new blast at a point, reusing a free slot if there is one.
 *
 * @details With every slot burning, nothing happens.
 *
 * @param   x0  blast pool
 * @param   s0  where the blast should burn (s0 to s2)
 * @retval  None
 */
.global _blast_spawn                                  // other files use it
_blast_spawn:
.blast_spawn_Start:
  mov     w9, #BLAST_MAX                              // slots left
.blast_spawn_Loop:
  ldr     s3, [x0, #Blast.life]                       // load life left
  fcmp    s3, #0.0                                    // is it burning
  b.gt    .blast_spawn_Next                           // branch if so
  stp     s0, s1, [x0]                                // store pos x, y
  str     s2, [x0, #8]                                // store pos z
  adrp    x9, blast_life@PAGE                         // load page of full life
  ldr     s3, [x9, blast_life@PAGEOFF]                // load full life
  str     s3, [x0, #Blast.life]                       // light it
  ret                                                 // return to caller
.blast_spawn_Next:
  add     x0, x0, #Blast.size                         // next slot
  subs    w9, w9, #1                                  // one fewer
  b.ne    .blast_spawn_Loop                           // repeat
  ret                                                 // return to caller

/**
 * @brief   Age every burning blast toward going out.
 *
 * @details Free slots are left alone.
 *
 * @param   x0  blast pool
 * @param   s0  seconds since the last frame
 * @retval  None
 */
.global _blasts_update                                // other files use it
_blasts_update:
.blasts_update_Start:
  mov     w9, #BLAST_MAX                              // slots left
.blasts_update_Loop:
  ldr     s1, [x0, #Blast.life]                       // load life left
  fcmp    s1, #0.0                                    // is it burning
  b.le    .blasts_update_Next                         // branch if not
  fsub    s1, s1, s0                                  // age it
  str     s1, [x0, #Blast.life]                       // store life left
.blasts_update_Next:
  add     x0, x0, #Blast.size                         // next slot
  subs    w9, w9, #1                                  // one fewer
  b.ne    .blasts_update_Loop                         // repeat
  ret                                                 // return to caller

/**
 * @brief   Draw every burning blast as expanding, fading fire spheres.
 *
 * @details Calls blast_draw for each slot with life left.
 *
 * @param   x0  blast pool
 * @retval  None
 */
.global _blasts_draw                                  // other files use it
_blasts_draw:
.blasts_draw_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first slot
  mov     w20, #BLAST_MAX                             // slots left
.blasts_draw_Loop:
  ldr     s0, [x19, #Blast.life]                      // load life left
  fcmp    s0, #0.0                                    // is it burning
  b.le    .blasts_draw_Next                           // branch if not
  mov     x0, x19                                     // blast
  bl      blast_draw                                  // call function
.blasts_draw_Next:
  add     x19, x19, #Blast.size                       // next slot
  subs    w20, w20, #1                                // one fewer
  b.ne    .blasts_draw_Loop                           // repeat
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
blast_life:
  .float  0.55                                        // seconds one blast lasts
blast_radius:
  .float  0.35                                        // radius at birth, in meters
blast_core:
  .float  0.6                                         // core radius as a share of the shell
