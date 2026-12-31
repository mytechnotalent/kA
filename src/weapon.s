/**
 * FILE: weapon.s
 *
 * DESCRIPTION:
 * The player's shotgun: its fire rate and the brief muzzle flash, kept as
 * plain timers that the game ticks down each frame.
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
 * @brief   Count one timer down toward zero without going past it.
 *
 * @details Changes s0 and flags only.
 *
 * @param   s0  timer to lower
 * @param   s1  seconds to subtract
 * @retval  s0  lowered timer, never below zero
 */
weapon_lower:
.weapon_lower_Start:
  fsub    s0, s0, s1                                  // lower the timer
  fmov    s2, wzr                                     // zero
  fcmp    s0, #0.0                                    // did it pass zero
  fcsel   s0, s2, s0, mi                              // hold it at zero
  ret                                                 // return to caller

/**
 * @brief   Set the shotgun ready to fire, with no flash showing.
 *
 * @details Clears both timers.
 *
 * @param   x0  shotgun
 * @retval  None
 */
.global _weapon_init                                  // other files use it
_weapon_init:
.weapon_init_Start:
  str     wzr, [x0, #Weapon.cooldown]                 // ready to fire
  str     wzr, [x0, #Weapon.muzzle]                   // no flash
  ret                                                 // return to caller

/**
 * @brief   Count both timers down toward zero.
 *
 * @details Calls weapon_lower for each.
 *
 * @param   x0  shotgun
 * @param   s0  seconds since the last frame
 * @retval  None
 */
.global _weapon_tick                                  // other files use it
_weapon_tick:
.weapon_tick_Start:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  fmov    s1, s0                                      // seconds to subtract
  ldr     s0, [x0, #Weapon.cooldown]                  // load cooldown
  bl      weapon_lower                                // call function
  str     s0, [x0, #Weapon.cooldown]                  // store cooldown
  ldr     s0, [x0, #Weapon.muzzle]                    // load flash time
  bl      weapon_lower                                // call function
  str     s0, [x0, #Weapon.muzzle]                    // store flash time
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Ask whether the shotgun has cooled down enough to fire.
 *
 * @details Ready once the cooldown is zero.
 *
 * @param   x0  shotgun
 * @retval  w0  one if it can fire, else zero
 */
.global _weapon_ready                                 // other files use it
_weapon_ready:
.weapon_ready_Start:
  ldr     s0, [x0, #Weapon.cooldown]                  // load cooldown
  fcmp    s0, #0.0                                    // has it run out
  cset    w0, ls                                      // one if so
  ret                                                 // return to caller

/**
 * @brief   Fire the shotgun: start the cooldown and the muzzle flash.
 *
 * @details 0.55 s between shots, 0.06 s of flash.
 *
 * @param   x0  shotgun
 * @retval  None
 */
.global _weapon_shoot                                 // other files use it
_weapon_shoot:
.weapon_shoot_Start:
  adrp    x9, weapon_times@PAGE                       // load page of times
  add     x9, x9, weapon_times@PAGEOFF                // load address of times
  ldr     x10, [x9]                                   // load cooldown and flash
  str     x10, [x0, #Weapon.cooldown]                 // start both
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 3                                            // align to 8-byte boundary
weapon_times:
  .float  0.55, 0.06                                  // seconds between shots, seconds of flash
