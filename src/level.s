/**
 * FILE: level.s
 *
 * DESCRIPTION:
 * Reads the two extra chunks of a level .glb: KELV holds the spawn markers as
 * text lines, KEIM holds the lightmap as a PNG.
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
 * @brief   Add one marker from a text line, if the line is complete.
 *
 * @details The line holds kind, x, y, z, yaw, and a light's r, g, b. The
 *          variable arguments of sscanf go on the stack.
 *
 * @param   x0  line
 * @retval  None
 */
level_line:
.level_line_Slot:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  sub     sp, sp, #64                                 // room for eight arguments
  adrp    x9, g_marker_count@PAGE                     // load page of marker count
  ldr     w10, [x9, g_marker_count@PAGEOFF]           // load marker count
  cmp     w10, #MARKER_MAX                            // is the list full
  b.ge    .level_line_Return                          // branch if so
  adrp    x11, g_markers@PAGE                         // load page of markers
  add     x11, x11, g_markers@PAGEOFF                 // load address of markers
  mov     w12, #Marker.size                           // bytes of a marker
  smaddl  x11, w10, w12, x11                          // address of the next marker
.level_line_Scan:
  str     x11, [sp]                                   // &kind
  add     x12, x11, #Marker.pos                       // &pos.x
  str     x12, [sp, #8]                               // pass it
  add     x12, x11, #12                               // &pos.y
  str     x12, [sp, #16]                              // pass it
  add     x12, x11, #16                               // &pos.z
  str     x12, [sp, #24]                              // pass it
  add     x12, x11, #Marker.yaw                       // &yaw
  str     x12, [sp, #32]                              // pass it
  add     x12, x11, #Marker.color                     // &color.x
  str     x12, [sp, #40]                              // pass it
  add     x12, x11, #28                               // &color.y
  str     x12, [sp, #48]                              // pass it
  add     x12, x11, #32                               // &color.z
  str     x12, [sp, #56]                              // pass it
  adrp    x1, level_format@PAGE                       // load page of format
  add     x1, x1, level_format@PAGEOFF                // load address of format
  bl      _sscanf                                     // call function
  cmp     w0, #5                                      // was the line complete
  b.lt    .level_line_Return                          // branch if not
  adrp    x9, g_marker_count@PAGE                     // load page of marker count
  ldr     w10, [x9, g_marker_count@PAGEOFF]           // load marker count
  add     w10, w10, #1                                // one more marker
  str     w10, [x9, g_marker_count@PAGEOFF]           // store marker count
.level_line_Return:
  add     sp, sp, #64                                 // free the room
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Read every line of the marker chunk.
 *
 * @details Works on a copy that ends in a zero byte.
 *
 * @param   x0  chunk bytes
 * @param   w1  how many bytes there are
 * @retval  None
 */
level_markers:
.level_markers_Copy:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep data
  mov     w20, w1                                     // keep size
  add     w0, w20, #1                                 // one more for the zero
  bl      _MemAlloc                                   // call function
  mov     x21, x0                                     // keep text
  mov     x1, x19                                     // data
  sxtw    x2, w20                                     // size
  bl      _memcpy                                     // call function
  mov     x0, x21                                     // first call takes the text
.level_markers_Line:
  adrp    x1, level_newline@PAGE                      // load page of newline
  add     x1, x1, level_newline@PAGEOFF               // load address of newline
  bl      _strtok                                     // call function
  cbz     x0, .level_markers_Return                   // branch if no line is left
  bl      level_line                                  // call function
  mov     x0, #0                                      // later calls go on
  b       .level_markers_Line                         // repeat
.level_markers_Return:
  mov     x0, x21                                     // text
  bl      _MemFree                                    // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Turn the lightmap chunk into a texture.
 *
 * @details Stack: image at 16, its copy at 48, texture copy at 80.
 *
 * @param   x0  PNG bytes
 * @param   w1  how many bytes there are
 * @retval  None
 */
level_image:
.level_image_Decode:
  stp     x29, x30, [sp, #-112]!                      // save frame and return address
  mov     x29, sp                                     // set the frame
  mov     w2, w1                                      // size
  mov     x1, x0                                      // data
  adrp    x0, level_png@PAGE                          // load page of ".png"
  add     x0, x0, level_png@PAGEOFF                   // load address of ".png"
  add     x8, sp, #16                                 // receives the image
  bl      _LoadImageFromMemory                        // call function
.level_image_Upload:
  ldp     q0, q1, [sp, #16]                           // load image
  str     q0, [sp, #48]                               // copy first 16 bytes
  str     d1, [sp, #64]                               // copy last 8 bytes
  add     x0, sp, #48                                 // image
  adrp    x8, g_lightmap@PAGE                         // load page of lightmap
  add     x8, x8, g_lightmap@PAGEOFF                  // receives the texture
  bl      _LoadTextureFromImage                       // call function
  adrp    x9, g_lightmap@PAGE                         // load page of lightmap
  add     x9, x9, g_lightmap@PAGEOFF                  // load address of lightmap
  ldr     q0, [x9]                                    // load first 16 bytes
  str     q0, [sp, #80]                               // copy them
  ldr     w10, [x9, #16]                              // load last 4 bytes
  str     w10, [sp, #96]                              // copy them
  add     x0, sp, #80                                 // texture
  mov     w1, #FILTER_BILINEAR                        // smooth
  bl      _SetTextureFilter                           // call function
  add     x0, sp, #16                                 // image
  bl      _UnloadImage                                // call function
  ldp     x29, x30, [sp], #112                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Handle one chunk of the file, skipping the ones raylib reads.
 *
 * @details Only KELV and KEIM are ours.
 *
 * @param   x0  the chunk's four-letter name
 * @param   x1  chunk bytes
 * @param   w2  how many bytes there are
 * @retval  None
 */
level_chunk:
.level_chunk_Markers:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep type
  mov     x20, x1                                     // keep data
  mov     w21, w2                                     // keep size
  adrp    x1, level_kelv@PAGE                         // load page of "KELV"
  add     x1, x1, level_kelv@PAGEOFF                  // load address of "KELV"
  mov     x2, #4                                      // four letters
  bl      _memcmp                                     // call function
  cbnz    w0, .level_chunk_Lightmap                   // branch if not the markers
  mov     x0, x20                                     // data
  mov     w1, w21                                     // size
  bl      level_markers                               // call function
.level_chunk_Lightmap:
  mov     x0, x19                                     // type
  adrp    x1, level_keim@PAGE                         // load page of "KEIM"
  add     x1, x1, level_keim@PAGEOFF                  // load address of "KEIM"
  mov     x2, #4                                      // four letters
  bl      _memcmp                                     // call function
  cbnz    w0, .level_chunk_Return                     // branch if not the lightmap
  mov     x0, x20                                     // data
  mov     w1, w21                                     // size
  bl      level_image                                 // call function
.level_chunk_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Walk the chunks that follow the 12-byte .glb header.
 *
 * @details Each chunk is a length, a name and that many bytes.
 *
 * @param   x0  the whole file
 * @param   w1  how many bytes it holds
 * @retval  None
 */
level_walk:
.level_walk_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep file
  mov     w20, w1                                     // keep size
  mov     w21, #12                                    // first chunk follows the header
.level_walk_Loop:
  add     w9, w21, #8                                 // end of the chunk's header
  cmp     w9, w20                                     // is there one more
  b.gt    .level_walk_Return                          // branch if not
  ldr     w22, [x19, w21, sxtw]                       // load its length
  tbnz    w22, #31, .level_walk_Return                // branch if it is negative
  sub     w9, w20, w21                                // bytes from here
  sub     w9, w9, #8                                  // bytes after the header
  cmp     w22, w9                                     // does it run past the end
  b.gt    .level_walk_Return                          // branch if so
  add     x1, x19, w21, sxtw                          // address of the chunk
  add     x0, x1, #4                                  // its name
  add     x1, x1, #8                                  // its bytes
  mov     w2, w22                                     // its length
  bl      level_chunk                                 // call function
  add     w21, w21, w22                               // past the bytes
  add     w21, w21, #8                                // past the header
  b       .level_walk_Loop                            // repeat
.level_walk_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Read the markers and the lightmap out of a level file.
 *
 * @details A missing file leaves no markers.
 *
 * @param   x0  path of the .glb that level.py wrote
 * @retval  None
 */
.global _level_load                                   // other files use it
_level_load:
.level_load_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  str     wzr, [sp, #32]                              // size = 0
  add     x1, sp, #32                                 // address of size
  bl      _LoadFileData                               // call function
  adrp    x9, g_marker_count@PAGE                     // load page of marker count
  str     wzr, [x9, g_marker_count@PAGEOFF]           // forget old markers
  cbz     x0, .level_load_Return                      // branch if there is no file
  mov     x19, x0                                     // keep file
  ldr     w1, [sp, #32]                               // size
  bl      level_walk                                  // call function
  mov     x0, x19                                     // file
  bl      _UnloadFileData                             // call function
.level_load_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Unload the lightmap.
 *
 * @details raylib gets a copy of the texture.
 *
 * @param   None
 * @retval  None
 */
.global _level_unload                                 // other files use it
_level_unload:
.level_unload_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  adrp    x9, g_lightmap@PAGE                         // load page of lightmap
  add     x9, x9, g_lightmap@PAGEOFF                  // load address of lightmap
  ldr     q0, [x9]                                    // load first 16 bytes
  str     q0, [sp, #16]                               // copy them
  ldr     w10, [x9, #16]                              // load last 4 bytes
  str     w10, [sp, #32]                              // copy them
  add     x0, sp, #16                                 // texture
  bl      _UnloadTexture                              // call function
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Find a marker of one kind.
 *
 * @details n counts only the markers of that kind.
 *
 * @param   x0  kind to look for, such as "drone"
 * @param   w1  which one of that kind, from zero
 * @retval  x0  the marker, or NULL if there are not that many
 */
.global _level_marker                                 // other files use it
_level_marker:
.level_marker_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep kind
  mov     w20, w1                                     // matches still to pass
  adrp    x21, g_markers@PAGE                         // load page of markers
  add     x21, x21, g_markers@PAGEOFF                 // address of the first marker
  mov     w22, #0                                     // marker number
.level_marker_Loop:
  adrp    x9, g_marker_count@PAGE                     // load page of marker count
  ldr     w9, [x9, g_marker_count@PAGEOFF]            // load marker count
  cmp     w22, w9                                     // all markers seen
  b.ge    .level_marker_None                          // branch if so
  mov     x0, x21                                     // this marker's kind
  mov     x1, x19                                     // wanted kind
  bl      _strcmp                                     // call function
  cbnz    w0, .level_marker_Next                      // branch if another kind
  cbz     w20, .level_marker_Found                    // branch if it is the one
  sub     w20, w20, #1                                // one fewer to pass
.level_marker_Next:
  add     x21, x21, #Marker.size                      // next marker
  add     w22, w22, #1                                // next number
  b       .level_marker_Loop                          // repeat
.level_marker_Found:
  mov     x0, x21                                     // return this marker
  b       .level_marker_Return                        // done
.level_marker_None:
  mov     x0, #0                                      // return NULL
.level_marker_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give the baked lightmap.
 *
 * @details Its id is zero if the level has none.
 *
 * @param   x8  address that receives the Texture2D
 * @retval  None
 */
.global _level_lightmap                               // other files use it
_level_lightmap:
.level_lightmap_Start:
  adrp    x9, g_lightmap@PAGE                         // load page of lightmap
  add     x9, x9, g_lightmap@PAGEOFF                  // load address of lightmap
  ldr     q0, [x9]                                    // load first 16 bytes
  str     q0, [x8]                                    // give them
  ldr     w10, [x9, #16]                              // load last 4 bytes
  str     w10, [x8, #16]                              // give them
  ret                                                 // return to caller

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
level_format:
  .asciz  "%7s %f %f %f %f %f %f %f"                  // one marker line
level_newline:
  .asciz  "\n"                                        // between lines
level_png:
  .asciz  ".png"                                      // lightmap file type
level_kelv:
  .asciz  "KELV"                                      // marker chunk
level_keim:
  .asciz  "KEIM"                                      // lightmap chunk

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.zerofill __DATA,__bss,g_markers,4608,3               // MARKER_MAX markers
.zerofill __DATA,__bss,g_marker_count,4,2             // markers in use
.zerofill __DATA,__bss,g_lightmap,20,3                // lightmap of this level
