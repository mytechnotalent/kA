/**
 * FILE: world.s
 *
 * DESCRIPTION:
 * The static level: the Blender model dressed in CC0 PBR textures, the one
 * textured shader that lights the level and every prop, and the solid
 * surfaces that hold the player and drones.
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
 * @brief   Gather the level's lamps into shader arrays.
 *
 * @details One lamp for every light marker, at most LIGHT_MAX.
 *
 * @param   x0  filled with three floats for each lamp's place
 * @param   x1  filled with each lamp's color
 * @retval  w0  how many lamps there are
 */
world_lamps:
.world_lamps_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // next place
  mov     x20, x1                                     // next color
  mov     w21, #0                                     // lamps found
.world_lamps_Loop:
  cmp     w21, #LIGHT_MAX                             // is the shader full
  b.ge    .world_lamps_Return                         // branch if so
  adrp    x0, world_light_kind@PAGE                   // load page of "light"
  add     x0, x0, world_light_kind@PAGEOFF            // load address of "light"
  mov     w1, w21                                     // which one
  bl      _level_marker                               // call function
  cbz     x0, .world_lamps_Return                     // branch if there are no more
  ldp     s0, s1, [x0, #Marker.pos]                   // load place x, y
  ldr     s2, [x0, #16]                               // load place z
  stp     s0, s1, [x19]                               // store x, y
  str     s2, [x19, #8]                               // store z
  ldp     s0, s1, [x0, #Marker.color]                 // load color r, g
  ldr     s2, [x0, #32]                               // load color b
  stp     s0, s1, [x20]                               // store r, g
  str     s2, [x20, #8]                               // store b
  add     x19, x19, #12                               // next place
  add     x20, x20, #12                               // next color
  add     w21, w21, #1                                // next lamp
  b       .world_lamps_Loop                           // repeat
.world_lamps_Return:
  mov     w0, w21                                     // return the count
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give a shader the level's lamps.
 *
 * @details Stack: count at 16, places at 32, colors at 224.
 *
 * @param   x0  shader (x0 and x1)
 * @retval  None
 */
world_light:
.world_light_Gather:
  stp     x29, x30, [sp, #-448]!                      // save frame and return address
  stp     x19, x20, [sp, #416]                        // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep shader id
  mov     x20, x1                                     // keep shader slots
  add     x0, sp, #32                                 // places and colors
  mov     w1, #0                                      // fill with zero
  mov     x2, #384                                    // both arrays
  bl      _memset                                     // call function
  add     x0, sp, #32                                 // places
  add     x1, sp, #224                                // colors
  bl      world_lamps                                 // call function
  str     w0, [sp, #16]                               // keep count
.world_light_Places:
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_light_pos@PAGE                    // load page of name
  add     x2, x2, world_light_pos@PAGEOFF             // load address of name
  bl      _GetShaderLocation                          // call function
  mov     w2, w0                                      // slot
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  add     x3, sp, #32                                 // places
  mov     w4, #UNIFORM_VEC3                           // three floats each
  mov     w5, #LIGHT_MAX                              // all slots
  bl      _SetShaderValueV                            // call function
.world_light_Colors:
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_light_color@PAGE                  // load page of name
  add     x2, x2, world_light_color@PAGEOFF           // load address of name
  bl      _GetShaderLocation                          // call function
  mov     w2, w0                                      // slot
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  add     x3, sp, #224                                // colors
  mov     w4, #UNIFORM_VEC3                           // three floats each
  mov     w5, #LIGHT_MAX                              // all slots
  bl      _SetShaderValueV                            // call function
.world_light_Count:
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_light_count@PAGE                  // load page of name
  add     x2, x2, world_light_count@PAGEOFF           // load address of name
  bl      _GetShaderLocation                          // call function
  mov     w2, w0                                      // slot
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  add     x3, sp, #16                                 // count
  mov     w4, #UNIFORM_INT                            // an int
  bl      _SetShaderValue                             // call function
  ldp     x19, x20, [sp, #416]                        // restore registers
  ldp     x29, x30, [sp], #448                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Load the level shader and bind its color, metal, normal and light
 *          maps.
 *
 * @details raylib sets the shader slots it knows; these are ours.
 *
 * @param   None
 * @retval  None
 */
world_load_level_shader:
.world_load_level_shader_Load:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  adrp    x0, world_vs@PAGE                           // load page of vertex path
  add     x0, x0, world_vs@PAGEOFF                    // load address of vertex path
  adrp    x1, world_fs@PAGE                           // load page of fragment path
  add     x1, x1, world_fs@PAGEOFF                    // load address of fragment path
  bl      _LoadShader                                 // call function
  adrp    x9, g_level_shader@PAGE                     // load page of shader
  add     x9, x9, g_level_shader@PAGEOFF              // load address of shader
  stp     x0, x1, [x9]                                // keep the shader
  mov     x19, x0                                     // shader id
  mov     x20, x1                                     // shader slots
.world_load_level_shader_Maps:
  adrp    x2, world_texture0@PAGE                     // load page of name
  add     x2, x2, world_texture0@PAGEOFF              // load address of name
  bl      _GetShaderLocation                          // call function
  str     w0, [x20, #60]                              // locs[albedo]
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_texture2@PAGE                     // load page of name
  add     x2, x2, world_texture2@PAGEOFF              // load address of name
  bl      _GetShaderLocation                          // call function
  str     w0, [x20, #68]                              // locs[normal]
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_texture3@PAGE                     // load page of name
  add     x2, x2, world_texture3@PAGEOFF              // load address of name
  bl      _GetShaderLocation                          // call function
  str     w0, [x20, #72]                              // locs[roughness]
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_lightmap@PAGE                     // load page of name
  add     x2, x2, world_lightmap@PAGEOFF              // load address of name
  bl      _GetShaderLocation                          // call function
  str     w0, [x20, #80]                              // locs[emission]
.world_load_level_shader_Slots:
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_view_pos@PAGE                     // load page of name
  add     x2, x2, world_view_pos@PAGEOFF              // load address of name
  bl      _GetShaderLocation                          // call function
  adrp    x9, g_level_view@PAGE                       // load page of view slot
  str     w0, [x9, g_level_view@PAGEOFF]              // keep view slot
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  adrp    x2, world_baked@PAGE                        // load page of name
  add     x2, x2, world_baked@PAGEOFF                 // load address of name
  bl      _GetShaderLocation                          // call function
  adrp    x9, g_level_baked@PAGE                      // load page of baked slot
  str     w0, [x9, g_level_baked@PAGEOFF]             // keep baked slot
  mov     x0, x19                                     // shader id
  mov     x1, x20                                     // shader slots
  bl      world_light                                 // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give every level texture mipmaps and anisotropic filtering.
 *
 * @details Maps without a picture are passed over.
 *
 * @param   None
 * @retval  None
 */
world_crisp:
.world_crisp_Start:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     w19, #0                                     // material number
.world_crisp_Material:
  adrp    x20, g_level@PAGE                           // load page of level
  add     x20, x20, g_level@PAGEOFF                   // load address of level
  ldr     w9, [x20, #Model.materialCount]             // load material count
  cmp     w19, w9                                     // all materials done
  b.ge    .world_crisp_Return                         // branch if so
  ldr     x9, [x20, #Model.materials]                 // load materials
  mov     w10, #Material.size                         // bytes of a material
  smaddl  x9, w19, w10, x9                            // this material
  ldr     x21, [x9, #Material.maps]                   // first of its maps
  mov     w22, #MAP_COUNT                             // maps left
.world_crisp_Map:
  ldr     w9, [x21, #MaterialMap.texture]             // load texture id
  cbz     w9, .world_crisp_Next                       // branch if there is no picture
  mov     x0, x21                                     // texture
  bl      _GenTextureMipmaps                          // call function
  ldr     q0, [x21]                                   // load texture
  str     q0, [sp, #48]                               // copy it
  ldr     w9, [x21, #16]                              // load its last 4 bytes
  str     w9, [sp, #64]                               // copy them
  add     x0, sp, #48                                 // texture
  mov     w1, #FILTER_ANISOTROPIC_16X                 // sharp at a slant
  bl      _SetTextureFilter                           // call function
.world_crisp_Next:
  add     x21, x21, #MaterialMap.size                 // next map
  subs    w22, w22, #1                                // one fewer
  b.ne    .world_crisp_Map                            // repeat
  add     w19, w19, #1                                // next material
  b       .world_crisp_Material                       // repeat
.world_crisp_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Make a 1 by 1 picture of one color.
 *
 * @details Stack: image at 16, its copy at 48.
 *
 * @param   w0  color
 * @param   x8  address that receives the Texture2D
 * @retval  None
 */
world_dot:
.world_dot_Start:
  stp     x29, x30, [sp, #-96]!                       // save frame and return address
  str     x19, [sp, #80]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x8                                     // keep output
  mov     w2, w0                                      // color
  mov     w0, #1                                      // one wide
  mov     w1, #1                                      // one high
  add     x8, sp, #16                                 // receives the image
  bl      _GenImageColor                              // call function
  ldp     q0, q1, [sp, #16]                           // load image
  str     q0, [sp, #48]                               // copy first 16 bytes
  str     d1, [sp, #64]                               // copy last 8 bytes
  add     x0, sp, #48                                 // image
  mov     x8, x19                                     // receives the texture
  bl      _LoadTextureFromImage                       // call function
  add     x0, sp, #16                                 // image
  bl      _UnloadImage                                // call function
  ldr     x19, [sp, #80]                              // restore register
  ldp     x29, x30, [sp], #96                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Make the black 1 by 1 picture that stands for "not a metal".
 *
 * @details Every non-metal material shares it.
 *
 * @param   None
 * @retval  None
 */
world_load_black:
.world_load_black_Start:
  ldr     w0, =BLACK                                  // black
  adrp    x8, g_black@PAGE                            // load page of black picture
  add     x8, x8, g_black@PAGEOFF                     // receives the texture
  b       world_dot                                   // make it and return

/**
 * @brief   Where a material has a number but no picture, make the picture.
 *
 * @details The number becomes the gray of a 1 by 1 picture.
 *
 * @param   x0  metalness or roughness map
 * @retval  None
 */
world_fill_value:
.world_fill_value_Start:
  ldr     w9, [x0, #MaterialMap.texture]              // load texture id
  cbnz    w9, .world_fill_value_Return                // branch if it has a picture
  ldr     s0, [x0, #MaterialMap.value]                // load number
  adrp    x9, world_byte@PAGE                         // load page of 255
  ldr     s1, [x9, world_byte@PAGEOFF]                // load 255.0
  fmul    s0, s0, s1                                  // scale to a byte
  fcvtzs  w9, s0                                      // drop the fraction
  and     w9, w9, #0xFF                               // keep one byte
  orr     w10, w9, w9, lsl #8                         // red and green
  orr     w10, w10, w9, lsl #16                       // and blue
  mov     x8, x0                                      // the map's texture receives it
  orr     w0, w10, #0xFF000000                        // gray, fully solid
  b       world_dot                                   // make it and return
.world_fill_value_Return:
  ret                                                 // return to caller

/**
 * @brief   Give every material the maps the shader reads, so plain Blender
 *          colors look right next to textured ones.
 *
 * @details A missing normal map becomes flat; numbers become pictures.
 *
 * @param   x0  model
 * @retval  None
 */
.global _world_fill_maps                              // other files use it
_world_fill_maps:
.world_fill_maps_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  mov     x29, sp                                     // set the frame
  ldr     x19, [x0, #Model.materials]                 // first material
  ldr     w20, [x0, #Model.materialCount]             // materials left
.world_fill_maps_Loop:
  cmp     w20, #0                                     // any material left
  b.le    .world_fill_maps_Return                     // branch if not
  ldr     x21, [x19, #Material.maps]                  // load its maps
  ldr     w9, [x21, #56]                              // id of the normal map
  cbnz    w9, .world_fill_maps_Values                 // branch if it has one
  ldr     w0, =0xFFFF8080                             // flat normal 128, 128, 255
  add     x8, x21, #56                                // the normal map's texture
  bl      world_dot                                   // call function
.world_fill_maps_Values:
  add     x0, x21, #MaterialMap.size                  // metalness map
  bl      world_fill_value                            // call function
  add     x0, x21, #84                                // roughness map
  bl      world_fill_value                            // call function
  add     x19, x19, #Material.size                    // next material
  sub     w20, w20, #1                                // one fewer
  b       .world_fill_maps_Loop                       // repeat
.world_fill_maps_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give every non-metal material of a model a black metalness picture.
 *
 * @details Call it after world_load, and after the model's mipmaps are made.
 *
 * @param   x0  model
 * @retval  None
 */
.global _world_mute_metal                             // other files use it
_world_mute_metal:
.world_mute_metal_Start:
  ldr     x9, [x0, #Model.materials]                  // first material
  ldr     w10, [x0, #Model.materialCount]             // materials left
  adrp    x11, g_black@PAGE                           // load page of black picture
  add     x11, x11, g_black@PAGEOFF                   // load address of black picture
.world_mute_metal_Loop:
  cmp     w10, #0                                     // any material left
  b.le    .world_mute_metal_Return                    // branch if not
  ldr     x12, [x9, #Material.maps]                   // load its maps
  ldr     s0, [x12, #52]                              // metalness number
  fcmp    s0, #0.0                                    // is it no metal at all
  b.ne    .world_mute_metal_Next                      // branch if it is some metal
  ldr     q0, [x11]                                   // load black picture
  stur    q0, [x12, #28]                              // give it to the metalness map
  ldr     w13, [x11, #16]                             // load its last 4 bytes
  str     w13, [x12, #44]                             // store them
.world_mute_metal_Next:
  add     x9, x9, #Material.size                      // next material
  sub     w10, w10, #1                                // one fewer
  b       .world_mute_metal_Loop                      // repeat
.world_mute_metal_Return:
  ret                                                 // return to caller

/**
 * @brief   Load the level model and give every material the textured shader.
 *
 * @details Also sharpens its textures and fills its missing maps.
 *
 * @param   x0  path of the level .glb
 * @retval  None
 */
world_load_model:
.world_load_model_Load:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  adrp    x8, g_level@PAGE                            // load page of level
  add     x8, x8, g_level@PAGEOFF                     // receives the model
  bl      _LoadModel                                  // call function
  bl      world_crisp                                 // call function
  adrp    x0, g_level@PAGE                            // load page of level
  add     x0, x0, g_level@PAGEOFF                     // load address of level
  bl      _world_mute_metal                           // call function
  adrp    x0, g_level@PAGE                            // load page of level
  add     x0, x0, g_level@PAGEOFF                     // load address of level
  bl      _world_fill_maps                            // call function
.world_load_model_Shade:
  adrp    x9, g_level@PAGE                            // load page of level
  add     x9, x9, g_level@PAGEOFF                     // load address of level
  ldr     x10, [x9, #Model.materials]                 // first material
  ldr     w11, [x9, #Model.materialCount]             // materials left
  adrp    x12, g_level_shader@PAGE                    // load page of shader
  add     x12, x12, g_level_shader@PAGEOFF            // load address of shader
  ldp     x13, x14, [x12]                             // load shader
.world_load_model_Loop:
  cmp     w11, #0                                     // any material left
  b.le    .world_load_model_Return                    // branch if not
  stp     x13, x14, [x10, #Material.shader]           // give it the shader
  add     x10, x10, #Material.size                    // next material
  sub     w11, w11, #1                                // one fewer
  b       .world_load_model_Loop                      // repeat
.world_load_model_Return:
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Hand the level's baked lightmap to every level material.
 *
 * @details It travels in the emission map.
 *
 * @param   None
 * @retval  None
 */
world_apply_lightmap:
.world_apply_lightmap_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  adrp    x9, g_level@PAGE                            // load page of level
  add     x9, x9, g_level@PAGEOFF                     // load address of level
  ldr     x19, [x9, #Model.materials]                 // first material
  ldr     w20, [x9, #Model.materialCount]             // materials left
.world_apply_lightmap_Loop:
  cmp     w20, #0                                     // any material left
  b.le    .world_apply_lightmap_Return                // branch if not
  add     x8, sp, #32                                 // receives the lightmap
  bl      _level_lightmap                             // call function
  ldr     x9, [x19, #Material.maps]                   // load its maps
  ldr     q0, [sp, #32]                               // load lightmap
  str     q0, [x9, #140]                              // store in the emission map
  ldr     w10, [sp, #48]                              // load its last 4 bytes
  str     w10, [x9, #156]                             // store them
  add     x19, x19, #Material.size                    // next material
  sub     w20, w20, #1                                // one fewer
  b       .world_apply_lightmap_Loop                  // repeat
.world_apply_lightmap_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Load the level model, the PBR shader, and its lamps.
 *
 * @details The level also becomes the solid surfaces.
 *
 * @param   x0  path of the level .glb that level.py wrote
 * @retval  None
 */
.global _world_load                                   // other files use it
_world_load:
.world_load_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep path
  bl      _level_load                                 // call function
  bl      world_load_level_shader                     // call function
  bl      world_load_black                            // call function
  mov     x0, x19                                     // path
  bl      world_load_model                            // call function
  bl      world_apply_lightmap                        // call function
  adrp    x0, g_level@PAGE                            // load page of level
  add     x0, x0, g_level@PAGEOFF                     // load address of level
  bl      _collide_set                                // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Unload the level model and the shader.
 *
 * @details raylib gets copies of the model and the texture.
 *
 * @param   None
 * @retval  None
 */
.global _world_unload                                 // other files use it
_world_unload:
.world_unload_Model:
  stp     x29, x30, [sp, #-176]!                      // save frame and return address
  mov     x29, sp                                     // set the frame
  add     x0, sp, #16                                 // room for the model copy
  adrp    x1, g_level@PAGE                            // load page of level
  add     x1, x1, g_level@PAGEOFF                     // load address of level
  mov     x2, #Model.size                             // bytes to copy
  bl      _memcpy                                     // call function
  add     x0, sp, #16                                 // model
  bl      _UnloadModel                                // call function
  bl      _level_unload                               // call function
.world_unload_Rest:
  adrp    x9, g_black@PAGE                            // load page of black picture
  add     x9, x9, g_black@PAGEOFF                     // load address of black picture
  ldr     q0, [x9]                                    // load texture
  str     q0, [sp, #16]                               // copy it
  ldr     w10, [x9, #16]                              // load its last 4 bytes
  str     w10, [sp, #32]                              // copy them
  add     x0, sp, #16                                 // texture
  bl      _UnloadTexture                              // call function
  adrp    x9, g_level_shader@PAGE                     // load page of shader
  add     x9, x9, g_level_shader@PAGEOFF              // load address of shader
  ldp     x0, x1, [x9]                                // load shader
  bl      _UnloadShader                               // call function
  ldp     x29, x30, [sp], #176                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Push a ball, such as a drone, out of every wall.
 *
 * @details Hands the work to collide_push.
 *
 * @param   x0  the ball's middle; X and Z may change
 * @param   s0  the ball's size in meters
 * @retval  None
 */
.global _world_collide                                // other files use it
_world_collide:
.world_collide_Start:
  b       _collide_push                               // push and return

/**
 * @brief   Push the standing player out of every wall, from knee to head.
 *
 * @details Three balls: 0.95, 0.5 and 0.1 m below the eye.
 *
 * @param   x0  the player's eye; X and Z may change
 * @param   s0  how wide the player is, in meters
 * @retval  None
 */
.global _world_collide_body                           // other files use it
_world_collide_body:
.world_collide_body_Start:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     d8, [sp, #32]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep eye
  fmov    s8, s0                                      // keep radius
  mov     w20, #0                                     // ball number
.world_collide_body_Ball:
  adrp    x9, world_drop@PAGE                         // load page of drops
  add     x9, x9, world_drop@PAGEOFF                  // load address of drops
  ldr     s0, [x9, w20, sxtw #2]                      // load this drop
  ldr     s1, [x19, #4]                               // load eye y
  fsub    s1, s1, s0                                  // ball y
  ldr     s0, [x19]                                   // load eye x
  stp     s0, s1, [sp, #48]                           // ball x, y
  ldr     s0, [x19, #8]                               // load eye z
  str     s0, [sp, #56]                               // ball z
  add     x0, sp, #48                                 // ball
  fmov    s0, s8                                      // radius
  bl      _collide_push                               // call function
  ldr     s0, [sp, #48]                               // load ball x
  str     s0, [x19]                                   // move the eye
  ldr     s0, [sp, #56]                               // load ball z
  str     s0, [x19, #8]                               // move the eye
  add     w20, w20, #1                                // next ball
  cmp     w20, #3                                     // all three done
  b.lt    .world_collide_body_Ball                    // repeat
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     d8, [sp, #32]                               // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Stand the player on the floor: step up onto ledges, fall off them.
 *
 * @details Steps up to 0.45 m and falls at 6 m each second.
 *
 * @param   x0  the player's eye; Y may change
 * @param   s0  how high the eye is above the feet
 * @param   s1  seconds since the last frame
 * @retval  None
 */
.global _world_settle                                 // other files use it
_world_settle:
.world_settle_Look:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  stp     d8, d9, [sp, #24]                           // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep eye
  fmov    s8, s0                                      // keep height
  fmov    s9, s1                                      // keep dt
  str     wzr, [sp, #48]                              // ground = 0
  ldr     s1, [x19, #4]                               // load eye y
  fsub    s1, s1, s8                                  // down to the feet
  adrp    x9, world_step_up@PAGE                      // load page of step height
  ldr     s0, [x9, world_step_up@PAGEOFF]             // load step height
  fadd    s1, s1, s0                                  // look from step height
  ldr     s0, [x19]                                   // from x
  ldr     s2, [x19, #8]                               // from z
  add     x0, sp, #48                                 // address of ground
  bl      _collide_floor                              // call function
  cbz     w0, .world_settle_Return                    // branch if there is no floor
.world_settle_Move:
  ldr     s0, [sp, #48]                               // load ground
  fadd    s0, s0, s8                                  // goal = ground + height
  ldr     s1, [x19, #4]                               // load eye y
  fcmp    s0, s1                                      // is the goal above
  b.gt    .world_settle_Store                         // step up at once
  fmov    s2, #6.0                                    // falling speed
  fmsub   s1, s2, s9, s1                              // where falling leads
  fmaxnm  s0, s0, s1                                  // never below the goal
.world_settle_Store:
  str     s0, [x19, #4]                               // store eye y
.world_settle_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     d8, d9, [sp, #24]                           // restore registers
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Test whether there is floor anywhere under a standing spot.
 *
 * @details Looks down from step height.
 *
 * @param   s0  the spot's X
 * @param   s1  the spot's Z
 * @param   s2  eye position (s2 to s4), for its height
 * @param   s5  how high the eye is above the feet
 * @retval  w0  one if there is floor
 */
world_grounded:
.world_grounded_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  str     wzr, [sp, #16]                              // ground = 0
  fsub    s3, s3, s5                                  // down to the feet
  adrp    x9, world_step_up@PAGE                      // load page of step height
  ldr     s6, [x9, world_step_up@PAGEOFF]             // load step height
  fadd    s3, s3, s6                                  // look from step height
  fmov    s2, s1                                      // from z
  fmov    s1, s3                                      // from y
  add     x0, sp, #16                                 // address of ground
  bl      _collide_floor                              // call function
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Keep the player from walking out over empty space.
 *
 * @details X is tried first, then Z.
 *
 * @param   x0  the player's eye; X and Z may be taken back
 * @param   s0  where the eye was before this step (s0 to s2)
 * @param   s3  how high the eye is above the feet
 * @retval  None
 */
.global _world_hold                                   // other files use it
_world_hold:
.world_hold_X:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep eye
  stp     s0, s2, [sp, #32]                           // keep was x, was z
  str     s3, [sp, #40]                               // keep height
  fmov    s5, s3                                      // height
  fmov    s1, s2                                      // z = was z
  ldr     s0, [x19]                                   // x = eye x
  ldp     s2, s3, [x19]                               // eye x, y
  ldr     s4, [x19, #8]                               // eye z
  bl      world_grounded                              // call function
  cbnz    w0, .world_hold_Z                           // branch if there is floor
  ldr     s0, [sp, #32]                               // load was x
  str     s0, [x19]                                   // take x back
.world_hold_Z:
  ldr     s0, [x19]                                   // x = eye x
  ldr     s1, [x19, #8]                               // z = eye z
  ldp     s2, s3, [x19]                               // eye x, y
  ldr     s4, [x19, #8]                               // eye z
  ldr     s5, [sp, #40]                               // height
  bl      world_grounded                              // call function
  cbnz    w0, .world_hold_Return                      // branch if there is floor
  ldr     s0, [sp, #36]                               // load was z
  str     s0, [x19, #8]                               // take z back
.world_hold_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Test whether a wall stands between two points.
 *
 * @details Hands the work to collide_blocks.
 *
 * @param   s0  one point (s0 to s2)
 * @param   s3  the other point (s3 to s5)
 * @retval  w0  one if a wall is in the way
 */
.global _world_blocks                                 // other files use it
_world_blocks:
.world_blocks_Start:
  b       _collide_blocks                             // test and return

/**
 * @brief   Send the camera position to the shader for its specular light.
 *
 * @details Uses the view slot found at load time.
 *
 * @param   x0  camera the level is seen through
 * @retval  None
 */
world_set_view:
.world_set_view_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  ldr     x9, [x0]                                    // load position x, y
  str     x9, [sp, #16]                               // eye x, y
  ldr     w9, [x0, #8]                                // load position z
  str     w9, [sp, #24]                               // eye z
  adrp    x9, g_level_shader@PAGE                     // load page of shader
  add     x9, x9, g_level_shader@PAGEOFF              // load address of shader
  ldp     x0, x1, [x9]                                // load shader
  adrp    x9, g_level_view@PAGE                       // load page of view slot
  ldr     w2, [x9, g_level_view@PAGEOFF]              // load view slot
  add     x3, sp, #16                                 // eye
  mov     w4, #UNIFORM_VEC3                           // three floats
  bl      _SetShaderValue                             // call function
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Tell the shader whether the next draws use the baked lightmap.
 *
 * @details The level does, the moving props do not.
 *
 * @param   w0  0 for the props, 1 for the level, 2 for the gun
 * @retval  None
 */
.global _world_set_baked                              // other files use it
_world_set_baked:
.world_set_baked_Start:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  str     w0, [sp, #16]                               // keep the switch
  adrp    x9, g_level_shader@PAGE                     // load page of shader
  add     x9, x9, g_level_shader@PAGEOFF              // load address of shader
  ldp     x0, x1, [x9]                                // load shader
  adrp    x9, g_level_baked@PAGE                      // load page of baked slot
  ldr     w2, [x9, g_level_baked@PAGEOFF]             // load baked slot
  add     x3, sp, #16                                 // the switch
  mov     w4, #UNIFORM_INT                            // an int
  bl      _SetShaderValue                             // call function
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give the color of Blender's world, for behind the level.
 *
 * @details Black if the level has none.
 *
 * @param   None
 * @retval  w0  the color
 */
.global _world_sky                                    // other files use it
_world_sky:
.world_sky_Find:
  stp     x29, x30, [sp, #-16]!                       // save frame and return address
  mov     x29, sp                                     // set the frame
  adrp    x0, world_sky_kind@PAGE                     // load page of "sky"
  add     x0, x0, world_sky_kind@PAGEOFF              // load address of "sky"
  mov     w1, #0                                      // the first one
  bl      _level_marker                               // call function
  mov     x9, x0                                      // marker
  ldr     w0, =BLACK                                  // black without one
  cbz     x9, .world_sky_Return                       // branch if there is none
  adrp    x10, world_byte@PAGE                        // load page of 255
  ldr     s3, [x10, world_byte@PAGEOFF]               // load 255.0
  ldp     s0, s1, [x9, #Marker.color]                 // load r, g
  ldr     s2, [x9, #32]                               // load b
  fmul    s0, s0, s3                                  // r as a byte
  fmul    s1, s1, s3                                  // g as a byte
  fmul    s2, s2, s3                                  // b as a byte
  fcvtzs  w10, s0                                     // drop the fraction
  fcvtzs  w11, s1                                     // drop the fraction
  fcvtzs  w12, s2                                     // drop the fraction
  bfi     w0, w10, #0, #8                             // place red
  bfi     w0, w11, #8, #8                             // place green
  bfi     w0, w12, #16, #8                            // place blue
.world_sky_Return:
  ldp     x29, x30, [sp], #16                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Draw the whole level, each mesh with its own metallic look.
 *
 * @details raylib gets a copy of the model.
 *
 * @param   x0  camera to view from
 * @retval  None
 */
.global _world_draw                                   // other files use it
_world_draw:
.world_draw_Start:
  stp     x29, x30, [sp, #-176]!                      // save frame and return address
  mov     x29, sp                                     // set the frame
  bl      world_set_view                              // call function
  mov     w0, #1                                      // lightmap on
  bl      _world_set_baked                            // call function
  add     x0, sp, #16                                 // room for the model copy
  adrp    x1, g_level@PAGE                            // load page of level
  add     x1, x1, g_level@PAGEOFF                     // load address of level
  mov     x2, #Model.size                             // bytes to copy
  bl      _memcpy                                     // call function
  add     x0, sp, #16                                 // model
  fmov    s0, wzr                                     // at x = 0
  fmov    s1, wzr                                     // at y = 0
  fmov    s2, wzr                                     // at z = 0
  fmov    s3, #1.0                                    // full size
  mov     w1, #WHITE                                  // untinted
  bl      _DrawModel                                  // call function
  mov     w0, #0                                      // lightmap off
  bl      _world_set_baked                            // call function
  ldp     x29, x30, [sp], #176                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give the textured PBR shader, so props can be drawn with it too.
 *
 * @details A Shader is its id and its slot list.
 *
 * @param   None
 * @retval  x0  the shader (x0 and x1)
 */
.global _world_textured_shader                        // other files use it
_world_textured_shader:
.world_textured_shader_Start:
  adrp    x9, g_level_shader@PAGE                     // load page of shader
  add     x9, x9, g_level_shader@PAGEOFF              // load address of shader
  ldp     x0, x1, [x9]                                // load shader
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
world_drop:
  .float  0.95, 0.5, 0.1                              // knee, waist and head below the eye
world_step_up:
  .float  0.45                                        // highest ledge to step onto
world_byte:
  .float  255.0                                       // full color byte

/**
 * Constant text.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
world_vs:
  .asciz  "src/shaders/level.vs"                      // vertex shader
world_fs:
  .asciz  "src/shaders/level.fs"                      // fragment shader
world_light_kind:
  .asciz  "light"                                     // marker kind
world_sky_kind:
  .asciz  "sky"                                       // marker kind
world_light_pos:
  .asciz  "lightPos"                                  // lamp places
world_light_color:
  .asciz  "lightColor"                                // lamp colors
world_light_count:
  .asciz  "lightCount"                                // lamps in use
world_texture0:
  .asciz  "texture0"                                  // color map
world_texture2:
  .asciz  "texture2"                                  // normal map
world_texture3:
  .asciz  "texture3"                                  // roughness map
world_lightmap:
  .asciz  "lightmap"                                  // baked light
world_view_pos:
  .asciz  "viewPos"                                   // eye of the camera
world_baked:
  .asciz  "baked"                                     // lightmap switch

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.zerofill __DATA,__bss,g_level,136,4                  // the level model
.zerofill __DATA,__bss,g_level_shader,16,4            // the textured shader
.zerofill __DATA,__bss,g_level_view,4,2               // slot of the eye position
.zerofill __DATA,__bss,g_level_baked,4,2              // slot of the lightmap switch
.zerofill __DATA,__bss,g_black,20,3                   // black 1 by 1 picture
