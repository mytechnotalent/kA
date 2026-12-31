/**
 * FILE: collide.s
 *
 * DESCRIPTION:
 * Collision against the level's own triangles: walls push a ball out, floors
 * are found by looking down, and sight is a straight ray. A Tri is the three
 * corners a, b, c of one triangle, nine floats.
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
 * @brief   Choose the model whose triangles are solid.
 *
 * @details Keeps a copy of the model.
 *
 * @param   x0  address of the level model
 * @retval  None
 */
.global _collide_set                                  // other files use it
_collide_set:
.collide_set_Start:
  mov     x1, x0                                      // source model
  adrp    x0, g_solid@PAGE                            // load page of solid model
  add     x0, x0, g_solid@PAGEOFF                     // load address of solid model
  mov     x2, #Model.size                             // bytes to copy
  b       _memcpy                                     // copy and return

/**
 * @brief   Read one corner of a mesh, through its index list if it has one.
 *
 * @details Changes only x8, x9 and w1.
 *
 * @param   x0  mesh
 * @param   w1  corner number
 * @retval  s0  corner position (s0 to s2)
 */
collide_corner:
.collide_corner_Index:
  ldr     x8, [x0, #Mesh.indices]                     // load index list
  cbz     x8, .collide_corner_Vertex                  // branch if there is none
  ldrh    w1, [x8, w1, sxtw #1]                       // load the corner's vertex number
.collide_corner_Vertex:
  ldr     x9, [x0, #Mesh.vertices]                    // load vertex list
  add     w1, w1, w1, lsl #1                          // vertex number * 3
  add     x9, x9, w1, sxtw #2                         // address of the vertex
  ldp     s0, s1, [x9]                                // load x, y
  ldr     s2, [x9, #8]                                // load z
  ret                                                 // return to caller

/**
 * @brief   Read one triangle of a mesh.
 *
 * @details Corner t * 3 and the two after it.
 *
 * @param   x0  mesh
 * @param   w1  triangle number
 * @param   x2  address that receives the Tri
 * @retval  None
 */
collide_tri:
.collide_tri_Start:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep mesh
  add     w20, w1, w1, lsl #1                         // first corner = t * 3
  mov     x21, x2                                     // keep output
  mov     w22, #0                                     // corner of the triangle
.collide_tri_Corner:
  mov     x0, x19                                     // mesh
  add     w1, w20, w22                                // corner number
  bl      collide_corner                              // call function
  stp     s0, s1, [x21]                               // store x, y
  str     s2, [x21, #8]                               // store z
  add     x21, x21, #12                               // next place in the Tri
  add     w22, w22, #1                                // next corner
  cmp     w22, #3                                     // all three done
  b.lt    .collide_tri_Corner                         // branch if not
.collide_tri_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give the nearest point to p on the line piece from a to b.
 *
 * @details Projects p on the line and holds the fraction between 0 and 1.
 *          Stack: ab at 40, ap at 52.
 *
 * @param   x0  address of p
 * @param   x1  address of a
 * @param   x2  address of b
 * @retval  s0  nearest point (s0 to s2)
 */
collide_on_edge:
.collide_on_edge_Ways:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     d8, [sp, #32]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep p
  mov     x20, x1                                     // keep a
  ldp     s0, s1, [x2]                                // load b x, y
  ldr     s2, [x2, #8]                                // load b z
  ldp     s3, s4, [x20]                               // load a x, y
  ldr     s5, [x20, #8]                               // load a z
  bl      _Vector3Subtract                            // ab = b - a
  stp     s0, s1, [sp, #40]                           // keep ab x, y
  str     s2, [sp, #48]                               // keep ab z
  ldp     s0, s1, [x19]                               // load p x, y
  ldr     s2, [x19, #8]                               // load p z
  ldp     s3, s4, [x20]                               // load a x, y
  ldr     s5, [x20, #8]                               // load a z
  bl      _Vector3Subtract                            // ap = p - a
.collide_on_edge_Fraction:
  ldp     s3, s4, [sp, #40]                           // ab x, y
  ldr     s5, [sp, #48]                               // ab z
  bl      _Vector3DotProduct                          // ap . ab
  fmov    s8, s0                                      // keep it
  ldp     s0, s1, [sp, #40]                           // ab x, y
  ldr     s2, [sp, #48]                               // ab z
  bl      _Vector3LengthSqr                           // squared length of ab
  fdiv    s0, s8, s0                                  // fraction along the edge
  fmov    s1, wzr                                     // low limit 0
  fmov    s2, #1.0                                    // high limit 1
  bl      _Clamp                                      // call function
.collide_on_edge_Point:
  fmov    s3, s0                                      // fraction
  ldp     s0, s1, [sp, #40]                           // ab x, y
  ldr     s2, [sp, #48]                               // ab z
  bl      _Vector3Scale                               // ab * t
  fmov    s3, s0                                      // step x
  fmov    s4, s1                                      // step y
  fmov    s5, s2                                      // step z
  ldp     s0, s1, [x20]                               // load a x, y
  ldr     s2, [x20, #8]                               // load a z
  bl      _Vector3Add                                 // a + step
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     d8, [sp, #32]                               // restore register
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Keep whichever of two points is nearer to p.
 *
 * @details Compares squared distances; a tie gives b.
 *
 * @param   x0  address of p
 * @param   x1  address of a
 * @param   x2  address of b
 * @retval  s0  nearer point (s0 to s2)
 */
collide_nearer:
.collide_nearer_Measure:
  stp     x29, x30, [sp, #-64]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  str     d8, [sp, #40]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep p
  mov     x20, x1                                     // keep a
  mov     x21, x2                                     // keep b
  ldp     s0, s1, [x19]                               // load p x, y
  ldr     s2, [x19, #8]                               // load p z
  ldp     s3, s4, [x20]                               // load a x, y
  ldr     s5, [x20, #8]                               // load a z
  bl      _Vector3DistanceSqr                         // p to a
  fmov    s8, s0                                      // keep it
  ldp     s0, s1, [x19]                               // load p x, y
  ldr     s2, [x19, #8]                               // load p z
  ldp     s3, s4, [x21]                               // load b x, y
  ldr     s5, [x21, #8]                               // load b z
  bl      _Vector3DistanceSqr                         // p to b
.collide_nearer_Pick:
  fcmp    s8, s0                                      // is a nearer
  csel    x9, x20, x21, mi                            // pick that point
  ldp     s0, s1, [x9]                                // load x, y
  ldr     s2, [x9, #8]                                // load z
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldr     d8, [sp, #40]                               // restore register
  ldp     x29, x30, [sp], #64                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Give the nearest point to p on a triangle.
 *
 * @details The point below p on the triangle's plane if that lies inside it,
 *          else the nearest point on one of the three edges. Stack: q at 40,
 *          two edge points at 52 and 64.
 *
 * @param   x0  address of p
 * @param   x1  triangle
 * @param   x2  the triangle's unit normal
 * @retval  s0  nearest point (s0 to s2)
 */
collide_nearest:
.collide_nearest_Plane:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep p
  mov     x20, x1                                     // keep triangle
  mov     x21, x2                                     // keep normal
  ldp     s0, s1, [x19]                               // load p x, y
  ldr     s2, [x19, #8]                               // load p z
  ldp     s3, s4, [x20]                               // load a x, y
  ldr     s5, [x20, #8]                               // load a z
  bl      _Vector3Subtract                            // p - a
  ldp     s3, s4, [x21]                               // load n x, y
  ldr     s5, [x21, #8]                               // load n z
  bl      _Vector3DotProduct                          // height above the plane
  fmov    s3, s0                                      // as the factor
  ldp     s0, s1, [x21]                               // load n x, y
  ldr     s2, [x21, #8]                               // load n z
  bl      _Vector3Scale                               // n * height
  fmov    s3, s0                                      // step x
  fmov    s4, s1                                      // step y
  fmov    s5, s2                                      // step z
  ldp     s0, s1, [x19]                               // load p x, y
  ldr     s2, [x19, #8]                               // load p z
  bl      _Vector3Subtract                            // q = p - step
  stp     s0, s1, [sp, #40]                           // keep q x, y
  str     s2, [sp, #48]                               // keep q z
.collide_nearest_Inside:
  sub     sp, sp, #32                                 // room for corners b and c
  ldr     q3, [x20, #12]                              // corner b and c.x
  str     q3, [sp]                                    // pass them
  ldr     d3, [x20, #28]                              // c.y and c.z
  str     d3, [sp, #16]                               // pass them
  ldp     s3, s4, [x20]                               // corner a x, y
  ldr     s5, [x20, #8]                               // corner a z
  bl      _Vector3Barycenter                          // weights of q
  add     sp, sp, #32                                 // free the room
  fcmp    s0, #0.0                                    // weight of a
  b.lt    .collide_nearest_Edges                      // branch if outside
  fcmp    s1, #0.0                                    // weight of b
  b.lt    .collide_nearest_Edges                      // branch if outside
  fcmp    s2, #0.0                                    // weight of c
  b.lt    .collide_nearest_Edges                      // branch if outside
  ldp     s0, s1, [sp, #40]                           // return q x, y
  ldr     s2, [sp, #48]                               // return q z
  b       .collide_nearest_Return                     // done
.collide_nearest_Edges:
  mov     x0, x19                                     // p
  mov     x1, x20                                     // a
  add     x2, x20, #12                                // b
  bl      collide_on_edge                             // call function
  stp     s0, s1, [sp, #52]                           // keep point on ab x, y
  str     s2, [sp, #60]                               // keep point on ab z
  mov     x0, x19                                     // p
  add     x1, x20, #12                                // b
  add     x2, x20, #24                                // c
  bl      collide_on_edge                             // call function
  stp     s0, s1, [sp, #64]                           // keep point on bc x, y
  str     s2, [sp, #72]                               // keep point on bc z
  mov     x0, x19                                     // p
  add     x1, sp, #52                                 // point on ab
  add     x2, sp, #64                                 // point on bc
  bl      collide_nearer                              // call function
  stp     s0, s1, [sp, #52]                           // keep nearer edge point x, y
  str     s2, [sp, #60]                               // keep nearer edge point z
  mov     x0, x19                                     // p
  add     x1, x20, #24                                // c
  mov     x2, x20                                     // a
  bl      collide_on_edge                             // call function
  stp     s0, s1, [sp, #64]                           // keep point on ca x, y
  str     s2, [sp, #72]                               // keep point on ca z
  mov     x0, x19                                     // p
  add     x1, sp, #52                                 // nearer edge point
  add     x2, sp, #64                                 // point on ca
  bl      collide_nearer                              // call function
.collide_nearest_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldr     x21, [sp, #32]                              // restore register
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Push the ball out of one triangle, if it is a wall it overlaps.
 *
 * @details Triangles without area and floors or ceilings are passed over.
 *          The push is sideways only.
 *
 * @param   x0  the ball's middle
 * @param   s0  the ball's size
 * @param   x1  triangle
 * @retval  None
 */
collide_wall:
.collide_wall_Normal:
  stp     x29, x30, [sp, #-80]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     d8, d9, [sp, #32]                           // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep center
  mov     x20, x1                                     // keep triangle
  fmov    s8, s0                                      // keep radius
  ldp     s0, s1, [x1, #12]                           // load b x, y
  ldr     s2, [x1, #20]                               // load b z
  ldp     s3, s4, [x1]                                // load a x, y
  ldr     s5, [x1, #8]                                // load a z
  bl      _Vector3Subtract                            // b - a
  stp     s0, s1, [sp, #48]                           // keep edge x, y
  str     s2, [sp, #56]                               // keep edge z
  ldp     s0, s1, [x20, #24]                          // load c x, y
  ldr     s2, [x20, #32]                              // load c z
  ldp     s3, s4, [x20]                               // load a x, y
  ldr     s5, [x20, #8]                               // load a z
  bl      _Vector3Subtract                            // c - a
  fmov    s3, s0                                      // second edge x
  fmov    s4, s1                                      // second edge y
  fmov    s5, s2                                      // second edge z
  ldp     s0, s1, [sp, #48]                           // first edge x, y
  ldr     s2, [sp, #56]                               // first edge z
  bl      _Vector3CrossProduct                        // call function
  stp     s0, s1, [sp, #48]                           // keep n x, y
  str     s2, [sp, #56]                               // keep n z
.collide_wall_Is_Wall:
  bl      _Vector3Length                              // call function
  adrp    x8, collide_tiny@PAGE                       // load page of 1e-6
  ldr     s1, [x8, collide_tiny@PAGEOFF]              // load 1e-6
  fcmp    s0, s1                                      // has it no area
  b.mi    .collide_wall_Return                        // branch if so
  ldp     s0, s1, [sp, #48]                           // load n x, y
  ldr     s2, [sp, #56]                               // load n z
  bl      _Vector3Normalize                           // call function
  stp     s0, s1, [sp, #60]                           // keep unit n x, y
  str     s2, [sp, #68]                               // keep unit n z
  fabs    s1, s1                                      // how far up or down it points
  adrp    x8, collide_flat@PAGE                       // load page of flat limit
  ldr     s2, [x8, collide_flat@PAGEOFF]              // load flat limit
  fcmp    s1, s2                                      // floor or ceiling
  b.gt    .collide_wall_Return                        // branch if so
.collide_wall_Gap:
  mov     x0, x19                                     // center
  mov     x1, x20                                     // triangle
  add     x2, sp, #60                                 // unit normal
  bl      collide_nearest                             // call function
  fmov    s3, s0                                      // nearest x
  fmov    s4, s1                                      // nearest y
  fmov    s5, s2                                      // nearest z
  ldp     s0, s1, [x19]                               // load center x, y
  ldr     s2, [x19, #8]                               // load center z
  bl      _Vector3Subtract                            // away = center - nearest
  stp     s0, s1, [sp, #60]                           // keep away x, y
  str     s2, [sp, #68]                               // keep away z
  bl      _Vector3Length                              // call function
  fmov    s9, s0                                      // gap
  fcmp    s9, s8                                      // beyond the radius
  b.ge    .collide_wall_Return                        // branch if not touching
.collide_wall_Push:
  adrp    x8, collide_near@PAGE                       // load page of 1e-4
  ldr     s1, [x8, collide_near@PAGEOFF]              // load 1e-4
  add     x9, sp, #60                                 // address of away
  add     x10, sp, #48                                // address of n
  fcmp    s9, s1                                      // is away long enough
  csel    x9, x9, x10, gt                             // use away, else n
  ldr     s0, [x9]                                    // flat.x
  fmov    s1, wzr                                     // flat.y = 0
  ldr     s2, [x9, #8]                                // flat.z
  bl      _Vector3Normalize                           // call function
  fsub    s3, s8, s9                                  // radius - gap
  bl      _Vector3Scale                               // call function
  fmov    s3, s0                                      // step x
  fmov    s4, s1                                      // step y
  fmov    s5, s2                                      // step z
  ldp     s0, s1, [x19]                               // load center x, y
  ldr     s2, [x19, #8]                               // load center z
  bl      _Vector3Add                                 // call function
  stp     s0, s1, [x19]                               // store center x, y
  str     s2, [x19, #8]                               // store center z
.collide_wall_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     d8, d9, [sp, #32]                           // restore registers
  ldp     x29, x30, [sp], #80                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Push a ball sideways out of every wall it overlaps.
 *
 * @details Visits every triangle of every mesh.
 *
 * @param   x0  the ball's middle; X and Z may change
 * @param   s0  the ball's size in meters
 * @retval  None
 */
.global _collide_push                                 // other files use it
_collide_push:
.collide_push_Start:
  stp     x29, x30, [sp, #-112]!                      // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  stp     x21, x22, [sp, #32]                         // save registers
  str     d8, [sp, #48]                               // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep center
  fmov    s8, s0                                      // keep radius
  mov     w20, #0                                     // mesh number
.collide_push_Mesh:
  adrp    x8, g_solid@PAGE                            // load page of solid model
  add     x8, x8, g_solid@PAGEOFF                     // load address of solid model
  ldr     w9, [x8, #Model.meshCount]                  // load mesh count
  cmp     w20, w9                                     // all meshes done
  b.ge    .collide_push_Return                        // branch if so
  ldr     x21, [x8, #Model.meshes]                    // load mesh list
  mov     w9, #Mesh.size                              // bytes of a mesh
  smaddl  x21, w20, w9, x21                           // address of this mesh
  mov     w22, #0                                     // triangle number
.collide_push_Triangle:
  ldr     w9, [x21, #Mesh.triangleCount]              // load triangle count
  cmp     w22, w9                                     // all triangles done
  b.ge    .collide_push_Next_Mesh                     // branch if so
  mov     x0, x21                                     // mesh
  mov     w1, w22                                     // triangle number
  add     x2, sp, #64                                 // room for the Tri
  bl      collide_tri                                 // call function
  mov     x0, x19                                     // center
  fmov    s0, s8                                      // radius
  add     x1, sp, #64                                 // the Tri
  bl      collide_wall                                // call function
  add     w22, w22, #1                                // next triangle
  b       .collide_push_Triangle                      // repeat
.collide_push_Next_Mesh:
  add     w20, w20, #1                                // next mesh
  b       .collide_push_Mesh                          // repeat
.collide_push_Return:
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x21, x22, [sp, #32]                         // restore registers
  ldr     d8, [sp, #48]                               // restore register
  ldp     x29, x30, [sp], #112                        // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Find the nearest triangle a ray hits.
 *
 * @details raylib gets fresh copies of the ray, mesh and matrix each time.
 *          Stack: best at 16, hit at 48, ray at 80, matrix at 112,
 *          mesh at 176.
 *
 * @param   x0  ray (24 bytes)
 * @param   x8  address that receives the RayCollision; hit is 0 if none
 * @retval  None
 */
collide_cast:
.collide_cast_Start:
  sub     sp, sp, #352                                // reserve space on the stack
  stp     x29, x30, [sp, #304]                        // save frame and return address
  stp     x19, x20, [sp, #320]                        // save registers
  stp     x21, x22, [sp, #336]                        // save registers
  add     x29, sp, #304                               // set the frame
  mov     x19, x0                                     // keep ray
  mov     x20, x8                                     // keep output
  stp     xzr, xzr, [sp, #16]                         // best = no hit
  stp     xzr, xzr, [sp, #32]                         // clear the rest of best
  mov     w21, #0                                     // mesh number
.collide_cast_Mesh:
  adrp    x22, g_solid@PAGE                           // load page of solid model
  add     x22, x22, g_solid@PAGEOFF                   // load address of solid model
  ldr     w9, [x22, #Model.meshCount]                 // load mesh count
  cmp     w21, w9                                     // all meshes done
  b.ge    .collide_cast_Return                        // branch if so
  ldr     x1, [x22, #Model.meshes]                    // load mesh list
  mov     w9, #Mesh.size                              // bytes of a mesh
  smaddl  x1, w21, w9, x1                             // address of this mesh
  add     x0, sp, #176                                // room for the mesh copy
  mov     x2, #Mesh.size                              // bytes to copy
  bl      _memcpy                                     // call function
  ldp     q0, q1, [x19]                               // ray position and direction
  str     q0, [sp, #80]                               // copy first 16 bytes
  str     d1, [sp, #96]                               // copy last 8 bytes
  add     x8, sp, #112                                // receives the matrix
  bl      _MatrixIdentity                             // call function
  add     x0, sp, #80                                 // ray
  add     x1, sp, #176                                // mesh
  add     x2, sp, #112                                // matrix
  add     x8, sp, #48                                 // receives the hit
  bl      _GetRayCollisionMesh                        // call function
.collide_cast_Keep:
  ldrb    w9, [sp, #48]                               // did it hit
  cbz     w9, .collide_cast_Next                      // branch if not
  ldrb    w9, [sp, #16]                               // is there a best yet
  cbz     w9, .collide_cast_Take                      // branch if not
  ldr     s0, [sp, #52]                               // distance of this hit
  ldr     s1, [sp, #20]                               // distance of the best
  fcmp    s0, s1                                      // is this one nearer
  b.pl    .collide_cast_Next                          // branch if not
.collide_cast_Take:
  ldp     q0, q1, [sp, #48]                           // load hit
  stp     q0, q1, [sp, #16]                           // best = hit
.collide_cast_Next:
  add     w21, w21, #1                                // next mesh
  b       .collide_cast_Mesh                          // repeat
.collide_cast_Return:
  ldp     q0, q1, [sp, #16]                           // load best
  stp     q0, q1, [x20]                               // give it to the caller
  ldp     x29, x30, [sp, #304]                        // restore frame and return address
  ldp     x19, x20, [sp, #320]                        // restore registers
  ldp     x21, x22, [sp, #336]                        // restore registers
  add     sp, sp, #352                                // free the stack space
  ret                                                 // return to caller

/**
 * @brief   Find the first surface below a point.
 *
 * @details Casts a ray straight down.
 *
 * @param   s0  where to look down from (s0 to s2)
 * @param   x0  receives the height of that surface
 * @retval  w0  one if there is a surface, else zero
 */
.global _collide_floor                                // other files use it
_collide_floor:
.collide_floor_Start:
  stp     x29, x30, [sp, #-96]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep height address
  stp     s0, s1, [sp, #32]                           // ray position x, y
  str     s2, [sp, #40]                               // ray position z
  fmov    s0, #-1.0                                   // straight down
  str     wzr, [sp, #44]                              // direction x
  str     s0, [sp, #48]                               // direction y
  str     wzr, [sp, #52]                              // direction z
  add     x0, sp, #32                                 // ray
  add     x8, sp, #64                                 // receives the hit
  bl      collide_cast                                // call function
.collide_floor_Give:
  ldrb    w0, [sp, #64]                               // did it hit
  cbz     w0, .collide_floor_Return                   // branch if not
  ldr     s0, [sp, #76]                               // load point y
  str     s0, [x19]                                   // store height
.collide_floor_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #96                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Test whether any triangle lies between two points.
 *
 * @details Casts a ray from one point at the other.
 *
 * @param   s0  one point (s0 to s2)
 * @param   s3  the other point (s3 to s5)
 * @retval  w0  one if something is in the way, else zero
 */
.global _collide_blocks                               // other files use it
_collide_blocks:
.collide_blocks_Start:
  stp     x29, x30, [sp, #-96]!                       // save frame and return address
  str     d8, [sp, #16]                               // save register
  mov     x29, sp                                     // set the frame
  stp     s0, s1, [sp, #32]                           // ray position x, y
  str     s2, [sp, #40]                               // ray position z
  fsub    s0, s3, s0                                  // way x
  fsub    s1, s4, s1                                  // way y
  fsub    s2, s5, s2                                  // way z
  stp     s0, s1, [sp, #44]                           // keep way x, y
  str     s2, [sp, #52]                               // keep way z
  bl      _Vector3Length                              // call function
  fmov    s8, s0                                      // length of the way
  ldp     s0, s1, [sp, #44]                           // way x, y
  ldr     s2, [sp, #52]                               // way z
  bl      _Vector3Normalize                           // call function
  stp     s0, s1, [sp, #44]                           // direction x, y
  str     s2, [sp, #52]                               // direction z
  add     x0, sp, #32                                 // ray
  add     x8, sp, #64                                 // receives the hit
  bl      collide_cast                                // call function
.collide_blocks_Answer:
  ldrb    w0, [sp, #64]                               // did it hit
  ldr     s0, [sp, #68]                               // distance of the hit
  fcmp    s0, s8                                      // nearer than the other point
  cset    w9, mi                                      // one if so
  and     w0, w0, w9                                  // both must hold
  ldr     d8, [sp, #16]                               // restore register
  ldp     x29, x30, [sp], #96                         // restore frame and return address
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .const section holds constant data.
 */
.const                                                // read-only data section
.p2align 2                                            // align to 4-byte boundary
collide_flat:
  .float  0.7                                         // normals steeper than this are floors
collide_tiny:
  .float  1.0e-6                                      // area too small to matter
collide_near:
  .float  1.0e-4                                      // too close to give a direction

/**
 * Uninitialized global data.
 * The .bss section is used for uninitialized global or static variables.
 */
.zerofill __DATA,__bss,g_solid,136,4                  // the solid level model
