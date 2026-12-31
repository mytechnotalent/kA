/**
 * FILE: box.s
 *
 * DESCRIPTION:
 * A flat, axis-aligned box on the floor, and the one job it does: push a
 * walking circle back out of itself. A Box is four floats (min_x, min_z,
 * max_x, max_z) and travels in s0 to s3.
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
 * @brief   Move the point to the nearer edge of the grown box.
 *
 * @details Only X or only Z changes, whichever way out is shorter.
 *
 * @param   x0  point to move
 * @param   s0  low X edge
 * @param   s1  high X edge
 * @param   s2  low Z edge
 * @param   s3  high Z edge
 * @retval  None
 */
box_resolve:
.box_resolve_Measure:
  ldr     s4, [x0]                                    // load x
  ldr     s5, [x0, #8]                                // load z
  fsub    s6, s4, s0                                  // distance to low x edge
  fsub    s7, s1, s4                                  // distance to high x edge
  fminnm  s16, s6, s7                                 // shortest way out along x
  fsub    s17, s5, s2                                 // distance to low z edge
  fsub    s18, s3, s5                                 // distance to high z edge
  fminnm  s19, s17, s18                               // shortest way out along z
  fcmp    s16, s19                                    // is x shorter
  b.pl    .box_resolve_Along_Z                        // branch if not
.box_resolve_Along_X:
  fcmp    s6, s7                                      // is the low edge nearer
  fcsel   s4, s0, s1, mi                              // pick the nearer edge
  str     s4, [x0]                                    // store x
  ret                                                 // return to caller
.box_resolve_Along_Z:
  fcmp    s17, s18                                    // is the low edge nearer
  fcsel   s5, s2, s3, mi                              // pick the nearer edge
  str     s5, [x0, #8]                                // store z
  ret                                                 // return to caller

/**
 * @brief   Narrow the part of a line that lies between two edges on one axis.
 *
 * @details Works with fractions of the line, 0 at its start and 1 at its end.
 *
 * @param   s0  where the line begins on this axis
 * @param   s1  how far the line goes on this axis
 * @param   s2  low edge
 * @param   s3  high edge
 * @param   x0  fraction where it gets inside; may rise
 * @param   x1  fraction where it gets out again; may fall
 * @retval  w0  one while some of the line is still inside
 */
box_clip:
.box_clip_Cross:
  fsub    s4, s2, s0                                  // low edge from start
  fdiv    s4, s4, s1                                  // fraction at the low edge
  fsub    s5, s3, s0                                  // high edge from start
  fdiv    s5, s5, s1                                  // fraction at the high edge
.box_clip_Narrow:
  fminnm  s6, s4, s5                                  // where it enters
  ldr     s7, [x0]                                    // load enter
  fmaxnm  s7, s7, s6                                  // later of the two
  str     s7, [x0]                                    // store enter
  fmaxnm  s6, s4, s5                                  // where it leaves
  ldr     s16, [x1]                                   // load leave
  fminnm  s16, s16, s6                                // earlier of the two
  str     s16, [x1]                                   // store leave
  fcmp    s7, s16                                     // is anything left inside
  cset    w0, ls                                      // one if enter <= leave
  ret                                                 // return to caller

/**
 * @brief   Test whether a straight line on the floor passes through the box.
 *
 * @details Only the X and Z of the two ends count.
 *
 * @param   s0  box (s0 to s3)
 * @param   s4  one end of the line (s4 to s6)
 * @param   sp  other end of the line (three floats on the stack)
 * @retval  w0  one if the line goes through the box
 */
.global _box_crosses                                  // other files use it
_box_crosses:
.box_crosses_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  stp     s2, s3, [sp, #16]                           // keep max x, max z
  str     s1, [sp, #24]                               // keep min z
  str     s3, [sp, #28]                               // keep max z
  str     s6, [sp, #32]                               // keep from z
  fmov    s7, #1.0                                    // load one
  str     wzr, [sp, #36]                              // enter = 0
  str     s7, [sp, #40]                               // leave = 1
.box_crosses_Clip_X:
  ldr     s1, [sp, #48]                               // load to x
  fsub    s1, s1, s4                                  // step along x
  fmov    s3, s2                                      // high edge = max x
  fmov    s2, s0                                      // low edge = min x
  fmov    s0, s4                                      // start = from x
  add     x0, sp, #36                                 // address of enter
  add     x1, sp, #40                                 // address of leave
  bl      box_clip                                    // call function
  cbz     w0, .box_crosses_Return                     // branch if it misses
.box_crosses_Clip_Z:
  ldr     s0, [sp, #32]                               // start = from z
  ldr     s1, [sp, #56]                               // load to z
  fsub    s1, s1, s0                                  // step along z
  ldr     s2, [sp, #24]                               // low edge = min z
  ldr     s3, [sp, #28]                               // high edge = max z
  add     x0, sp, #36                                 // address of enter
  add     x1, sp, #40                                 // address of leave
  bl      box_clip                                    // call function
.box_crosses_Return:
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Stand the one solid post of the level, or take it away.
 *
 * @details A post is 0.5 m square on the floor.
 *
 * @param   s0  its center (s0 to s2)
 * @param   w0  one if the level has a post
 * @retval  None
 */
.global _post_set                                     // other files use it
_post_set:
.post_set_Start:
  fmov    s3, #0.25                                   // half the post's width
  fsub    s4, s0, s3                                  // min x
  fsub    s5, s2, s3                                  // min z
  fadd    s6, s0, s3                                  // max x
  fadd    s7, s2, s3                                  // max z
  adrp    x9, g_post@PAGE                             // load page of the post
  add     x9, x9, g_post@PAGEOFF                      // load address of the post
  stp     s4, s5, [x9]                                // store min x, min z
  stp     s6, s7, [x9, #8]                            // store max x, max z
  str     w0, [x9, #16]                               // store the switch
  ret                                                 // return to caller

/**
 * @brief   Push a circle out of the post, if the level has one.
 *
 * @details The post is the exit pillar.
 *
 * @param   x0  circle center
 * @param   s0  how far the circle reaches
 * @retval  None
 */
.global _post_push                                    // other files use it
_post_push:
.post_push_Start:
  adrp    x9, g_post@PAGE                             // load page of the post
  add     x9, x9, g_post@PAGEOFF                      // load address of the post
  ldr     w10, [x9, #16]                              // load the switch
  cbz     w10, .post_push_Return                      // branch if there is none
  fmov    s4, s0                                      // radius
  ldp     s0, s1, [x9]                                // load min x, min z
  ldp     s2, s3, [x9, #8]                            // load max x, max z
  b       _box_push                                   // continue there
.post_push_Return:
  ret                                                 // return to caller

/**
 * @brief   Push a circle out of the box, the short way, if it is inside.
 *
 * @details The circle's height is left alone.
 *
 * @param   s0  box (s0 to s3)
 * @param   x0  circle center
 * @param   s4  how far the circle reaches
 * @retval  None
 */
.global _box_push                                     // other files use it
_box_push:
.box_push_Grow:
  fsub    s5, s0, s4                                  // lx = min x - radius
  fadd    s6, s2, s4                                  // hx = max x + radius
  fsub    s7, s1, s4                                  // lz = min z - radius
  fadd    s16, s3, s4                                 // hz = max z + radius
.box_push_Outside:
  ldr     s17, [x0]                                   // load x
  ldr     s18, [x0, #8]                               // load z
  fcmp    s17, s5                                     // left of the box
  b.ls    .box_push_Return                            // branch if outside
  fcmp    s17, s6                                     // right of the box
  b.ge    .box_push_Return                            // branch if outside
  fcmp    s18, s7                                     // before the box
  b.ls    .box_push_Return                            // branch if outside
  fcmp    s18, s16                                    // behind the box
  b.ge    .box_push_Return                            // branch if outside
.box_push_Resolve:
  fmov    s0, s5                                      // low x
  fmov    s1, s6                                      // high x
  fmov    s2, s7                                      // low z
  fmov    s3, s16                                     // high z
  b       box_resolve                                 // continue there
.box_push_Return:
  ret                                                 // return to caller

/**
 * Zero-filled storage.
 * The post's box and its switch.
 */
.zerofill __DATA,__bss,g_post,20,2                    // box of the post, then on
