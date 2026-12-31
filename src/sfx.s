/**
 * FILE: sfx.s
 *
 * DESCRIPTION:
 * The game's sound effects, loaded from the .wav files that build_sounds.py
 * generates, and the audio device they play on.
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
 * @brief   Start the audio device and load every sound effect.
 *
 * @details raylib writes each Sound straight into its place.
 *
 * @param   x0  set of sounds to fill
 * @retval  None
 */
.global _sfx_load                                     // other files use it
_sfx_load:
.sfx_load_Device:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep sounds
  bl      _InitAudioDevice                            // call function
.sfx_load_Sounds:
  adrp    x0, sfx_pickup@PAGE                         // load page of path
  add     x0, x0, sfx_pickup@PAGEOFF                  // load address of path
  add     x8, x19, #Sfx.pickup                        // receives the sound
  bl      _LoadSound                                  // call function
  adrp    x0, sfx_door@PAGE                           // load page of path
  add     x0, x0, sfx_door@PAGEOFF                    // load address of path
  add     x8, x19, #Sfx.door                          // receives the sound
  bl      _LoadSound                                  // call function
  adrp    x0, sfx_locked@PAGE                         // load page of path
  add     x0, x0, sfx_locked@PAGEOFF                  // load address of path
  add     x8, x19, #Sfx.locked                        // receives the sound
  bl      _LoadSound                                  // call function
  adrp    x0, sfx_step@PAGE                           // load page of path
  add     x0, x0, sfx_step@PAGEOFF                    // load address of path
  add     x8, x19, #Sfx.step                          // receives the sound
  bl      _LoadSound                                  // call function
  adrp    x0, sfx_win@PAGE                            // load page of path
  add     x0, x0, sfx_win@PAGEOFF                     // load address of path
  add     x8, x19, #Sfx.win                           // receives the sound
  bl      _LoadSound                                  // call function
  adrp    x0, sfx_shotgun@PAGE                        // load page of path
  add     x0, x0, sfx_shotgun@PAGEOFF                 // load address of path
  add     x8, x19, #Sfx.shotgun                       // receives the sound
  bl      _LoadSound                                  // call function
  adrp    x0, sfx_explosion@PAGE                      // load page of path
  add     x0, x0, sfx_explosion@PAGEOFF               // load address of path
  add     x8, x19, #Sfx.explosion                     // receives the sound
  bl      _LoadSound                                  // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Unload every sound effect and close the audio device.
 *
 * @details The seven sounds lie 40 bytes apart.
 *
 * @param   x0  set of sounds to free
 * @retval  None
 */
.global _sfx_unload                                   // other files use it
_sfx_unload:
.sfx_unload_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // address of the first sound
  mov     w20, #7                                     // sounds left
.sfx_unload_Loop:
  mov     x0, x19                                     // sound
  bl      _UnloadSound                                // call function
  add     x19, x19, #40                               // next sound
  subs    w20, w20, #1                                // one fewer
  b.ne    .sfx_unload_Loop                            // repeat
  bl      _CloseAudioDevice                           // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
sfx_pickup:
  .asciz  "assets/sounds/pickup.wav"                  // piece collected
sfx_door:
  .asciz  "assets/sounds/door.wav"                    // door slides
sfx_locked:
  .asciz  "assets/sounds/locked.wav"                  // exit still shut
sfx_step:
  .asciz  "assets/sounds/step.wav"                    // footstep
sfx_win:
  .asciz  "assets/sounds/win.wav"                     // level won
sfx_shotgun:
  .asciz  "assets/sounds/shotgun.wav"                 // shot
sfx_explosion:
  .asciz  "assets/sounds/explosion.wav"               // drone bursts
