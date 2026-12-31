/**
 * FILE: main.s
 *
 * DESCRIPTION:
 * The final game's start: open the game, run frames until the window closes,
 * then clean up. Gather every inventory piece, open the doors with E, and
 * reach the exit to win.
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
 * @brief   Program entry point: play a level.
 *
 * @details The second word typed, if given, is the level .glb to play. The
 *          Game structure lives on the stack.
 *
 * @param   w0  how many words were typed
 * @param   x1  the words
 * @retval  w0  zero when the program ends well
 */
.global _main                                         // the system calls it
_main:
.main_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  sub     sp, sp, #Game.size                          // reserve the game
.main_Level:
  adrp    x20, main_level@PAGE                        // load page of default level
  add     x20, x20, main_level@PAGEOFF                // load address of default level
  cmp     w0, #1                                      // was a level named
  b.le    .main_Run                                   // branch if not
  ldr     x20, [x1, #8]                               // load the second word
.main_Run:
  mov     x0, sp                                      // game
  mov     x1, x20                                     // level
  bl      _game_start                                 // call function
  bl      _icon_show                                  // call function
  mov     x0, sp                                      // game
  bl      _game_run                                   // call function
  mov     x0, sp                                      // game
  bl      _game_stop                                  // call function
.main_Return:
  mov     w0, #0                                      // return zero
  add     sp, sp, #Game.size                          // free the game
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
main_level:
  .asciz  "assets/cube_level.glb"                     // level played by default
