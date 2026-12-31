/**
 * FILE: item.s
 *
 * DESCRIPTION:
 * The inventory pieces scattered through the rooms: the player must gather
 * every one before the exit will open.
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
 * @brief   Collect one piece if it is uncollected and close enough.
 *
 * @details Close enough is 1.4 m.
 *
 * @param   x0  piece to try
 * @param   s0  player position (s0 to s2)
 * @retval  w0  one if this piece was just collected
 */
item_grab:
.item_grab_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep piece
  ldr     w9, [x19, #Item.taken]                      // load taken
  cbnz    w9, .item_grab_No                           // branch if already collected
  fmov    s3, s0                                      // player x
  fmov    s4, s1                                      // player y
  fmov    s5, s2                                      // player z
  ldp     s0, s1, [x19]                               // load pos x, y
  ldr     s2, [x19, #8]                               // load pos z
  bl      _Vector3Distance                            // call function
  adrp    x9, item_range@PAGE                         // load page of reach
  ldr     s1, [x9, item_range@PAGEOFF]                // load reach
  fcmp    s0, s1                                      // too far away
  b.gt    .item_grab_No                               // branch if so
  mov     w0, #1                                      // collected
  str     w0, [x19, #Item.taken]                      // mark it
  b       .item_grab_Return                           // done
.item_grab_No:
  mov     w0, #0                                      // nothing collected
.item_grab_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Fill in the level's inventory pieces and report how many.
 *
 * @details One piece for every item marker, at most ITEM_MAX.
 *
 * @param   x0  pieces to fill
 * @param   x1  receives the number of pieces placed
 * @retval  None
 */
.global _items_init                                   // other files use it
_items_init:
.items_init_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep pieces
  mov     x20, x1                                     // keep count address
  mov     w21, #0                                     // pieces placed
.items_init_Loop:
  cmp     w21, #ITEM_MAX                              // is the array full
  b.ge    .items_init_Return                          // branch if so
  adrp    x0, item_kind@PAGE                          // load page of "item"
  add     x0, x0, item_kind@PAGEOFF                   // load address of "item"
  mov     w1, w21                                     // which one
  bl      _level_marker                               // call function
  cbz     x0, .items_init_Return                      // branch if there are no more
  add     x9, x19, w21, sxtw #4                       // address of this piece
  ldr     x10, [x0, #Marker.pos]                      // load position x, y
  str     x10, [x9, #Item.pos]                        // store pos x, y
  ldr     w10, [x0, #16]                              // load position z
  str     w10, [x9, #8]                               // store pos z
  str     wzr, [x9, #Item.taken]                      // not collected yet
  add     w21, w21, #1                                // next piece
  b       .items_init_Loop                            // repeat
.items_init_Return:
  str     w21, [x20]                                  // report the count
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Collect the nearest uncollected piece the player is standing on.
 *
 * @details Takes at most one piece each call.
 *
 * @param   x0  pieces
 * @param   w1  how many pieces there are
 * @param   s0  player position (s0 to s2)
 * @retval  w0  one if a piece was collected
 */
.global _items_collect                                // other files use it
_items_collect:
.items_collect_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first piece
  mov     w20, w1                                     // pieces left
  stp     s0, s1, [sp, #32]                           // keep player x, y
  str     s2, [sp, #40]                               // keep player z
.items_collect_Loop:
  cmp     w20, #0                                     // any piece left
  b.le    .items_collect_None                         // branch if not
  mov     x0, x19                                     // piece
  ldp     s0, s1, [sp, #32]                           // player x, y
  ldr     s2, [sp, #40]                               // player z
  bl      item_grab                                   // call function
  cbnz    w0, .items_collect_Return                   // branch if one was taken
  add     x19, x19, #Item.size                        // next piece
  sub     w20, w20, #1                                // one fewer
  b       .items_collect_Loop                         // repeat
.items_collect_None:
  mov     w0, #0                                      // nothing collected
.items_collect_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Count how many pieces have been collected.
 *
 * @details Adds up the taken flags.
 *
 * @param   x0  pieces
 * @param   w1  how many pieces there are
 * @retval  w0  number collected so far
 */
.global _items_taken                                  // other files use it
_items_taken:
.items_taken_Start:
  mov     w9, #0                                      // count
.items_taken_Loop:
  cmp     w1, #0                                      // any piece left
  b.le    .items_taken_Return                         // branch if not
  ldr     w10, [x0, #Item.taken]                      // load taken
  add     w9, w9, w10                                 // count it
  add     x0, x0, #Item.size                          // next piece
  sub     w1, w1, #1                                  // one fewer
  b       .items_taken_Loop                           // repeat
.items_taken_Return:
  mov     w0, w9                                      // return the count
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
item_range:
  .float  1.4                                         // how near picks a piece up, in meters

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
item_kind:
  .asciz  "item"                                      // marker kind
