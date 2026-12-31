/**
 * FILE: constants.s
 *
 * DESCRIPTION:
 * Numbers with a name: the limits of the game, the sizes and field offsets
 * of its structures, and the sizes, offsets and values taken from raylib.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 31, 2026
 * UPDATE DATE: December 31, 2026
 */

/**
 * Limits of the game.
 */
.equ DOOR_MAX, 32                                     // most doors in a level
.equ ITEM_MAX, 32                                     // most inventory pieces
.equ DRONE_MAX, 32                                    // most drones
.equ BLAST_MAX, 8                                     // most fire blasts at once
.equ MARKER_MAX, 128                                  // most spawn markers
.equ LIGHT_MAX, 16                                    // most lamps, as in level.fs
.equ MAP_COUNT, 12                                    // material maps raylib has
.equ HEALTH_MAX, 100                                  // health the player starts with
.equ DRONE_SCORE, 100                                 // points for one drone

/**
 * Structures of the game.
 */
.equ Door.center, 0                                   // Vector3 middle of the doorway
.equ Door.along_x, 12                                 // int, one if it slides along X
.equ Door.open, 16                                    // float, 0 shut to 1 open
.equ Door.target, 20                                  // int, one while opening
.equ Door.size, 24                                    // bytes of one door

.equ Drone.pos, 0                                     // Vector3 place in the air
.equ Drone.spin, 12                                   // float rotor angle, degrees
.equ Drone.alive, 16                                  // int, one while flying
.equ Drone.slide, 20                                  // Vector3 way round a wall
.equ Drone.dodge, 32                                  // float seconds of sliding left
.equ Drone.home_y, 36                                 // float hover height
.equ Drone.size, 40                                   // bytes of one drone

.equ Item.pos, 0                                      // Vector3 place of the piece
.equ Item.taken, 12                                   // int, one once collected
.equ Item.size, 16                                    // bytes of one piece

.equ Blast.pos, 0                                     // Vector3 place of the fire
.equ Blast.life, 12                                   // float seconds left
.equ Blast.size, 16                                   // bytes of one blast

.equ Player.position, 0                               // Vector3 eye position
.equ Player.yaw, 12                                   // float facing, radians
.equ Player.pitch, 16                                 // float look up, radians
.equ Player.size, 20                                  // bytes of the player

.equ Weapon.cooldown, 0                               // float seconds until ready
.equ Weapon.muzzle, 4                                 // float seconds of flash

.equ Marker.kind, 0                                   // char[8] name of the spot
.equ Marker.pos, 8                                    // Vector3 place
.equ Marker.yaw, 20                                   // float facing, radians
.equ Marker.color, 24                                 // Vector3 light color
.equ Marker.size, 36                                  // bytes of one marker

.equ Sfx.pickup, 0                                    // Sound, piece collected
.equ Sfx.door, 40                                     // Sound, door slides
.equ Sfx.locked, 80                                   // Sound, exit still shut
.equ Sfx.step, 120                                    // Sound, footstep
.equ Sfx.win, 160                                     // Sound, level won
.equ Sfx.shotgun, 200                                 // Sound, shot
.equ Sfx.explosion, 240                               // Sound, drone bursts

.equ Game.player, 0                                   // Player
.equ Game.doors, 20                                   // Door[DOOR_MAX]
.equ Game.door_count, 788                             // int
.equ Game.items, 792                                  // Item[ITEM_MAX]
.equ Game.item_count, 1304                            // int
.equ Game.drones, 1308                                // Drone[DRONE_MAX]
.equ Game.drone_count, 2588                           // int
.equ Game.weapon, 2592                                // Weapon
.equ Game.blasts, 2600                                // Blast[BLAST_MAX]
.equ Game.door_model, 2728                            // Model
.equ Game.item_model, 2864                            // Model
.equ Game.exit_model, 3000                            // Model
.equ Game.drone, 3136                                 // Model
.equ Game.rotor, 3272                                 // Model
.equ Game.gun, 3408                                   // Model
.equ Game.sfx, 3544                                   // Sfx
.equ Game.exit_pos, 3824                              // Vector3
.equ Game.has_exit, 3836                              // int
.equ Game.won, 3840                                   // int
.equ Game.lost, 3844                                  // int
.equ Game.health, 3848                                // float
.equ Game.score, 3852                                 // int
.equ Game.god, 3856                                   // int
.equ Game.cheat_len, 3860                             // int
.equ Game.step_walked, 3864                           // float
.equ Game.size, 3872                                  // bytes of the whole game

/**
 * Structures of raylib.
 */
.equ Model.transform, 0                               // Matrix
.equ Model.meshCount, 64                              // int
.equ Model.materialCount, 68                          // int
.equ Model.meshes, 72                                 // Mesh pointer
.equ Model.materials, 80                              // Material pointer
.equ Model.size, 136                                  // bytes of a model

.equ Mesh.triangleCount, 4                            // int
.equ Mesh.vertices, 8                                 // float pointer
.equ Mesh.indices, 56                                 // unsigned short pointer
.equ Mesh.size, 120                                   // bytes of a mesh

.equ Material.shader, 0                               // Shader
.equ Material.maps, 16                                // MaterialMap pointer
.equ Material.size, 40                                // bytes of a material

.equ MaterialMap.texture, 0                           // Texture2D, id first
.equ MaterialMap.value, 24                            // float
.equ MaterialMap.size, 28                             // bytes of one map

.equ Shader.locs, 8                                   // int pointer
.equ Texture2D.size, 20                               // bytes of a texture
.equ Camera3D.position, 0                             // Vector3
.equ Camera3D.target, 12                              // Vector3
.equ Camera3D.up, 24                                  // Vector3
.equ Camera3D.fovy, 36                                // float
.equ Camera3D.projection, 40                          // int
.equ Camera3D.size, 44                                // bytes of a camera
.equ RayCollision.hit, 0                              // bool
.equ RayCollision.distance, 4                         // float
.equ RayCollision.point, 8                            // Vector3

/**
 * Values of raylib.
 */
.equ FLAG_MSAA_4X_HINT, 32                            // smooth edges
.equ KEY_A, 65                                        // key A
.equ KEY_D, 68                                        // key D
.equ KEY_E, 69                                        // key E
.equ KEY_G, 71                                        // key G
.equ KEY_O, 79                                        // key O
.equ KEY_S, 83                                        // key S
.equ KEY_W, 87                                        // key W
.equ KEY_RIGHT, 262                                   // right arrow
.equ KEY_LEFT, 263                                    // left arrow
.equ KEY_DOWN, 264                                    // down arrow
.equ KEY_UP, 265                                      // up arrow
.equ MOUSE_BUTTON_LEFT, 0                             // left button
.equ FILTER_BILINEAR, 1                               // smooth texture
.equ FILTER_ANISOTROPIC_16X, 5                        // sharp at a slant
.equ UNIFORM_VEC3, 2                                  // shader takes three floats
.equ UNIFORM_INT, 4                                   // shader takes an int
.equ LOC_MAP_ALBEDO, 15                               // shader slot of the color map
.equ LOC_MAP_NORMAL, 17                               // shader slot of the normal map
.equ LOC_MAP_ROUGHNESS, 18                            // shader slot of the roughness map
.equ LOC_MAP_EMISSION, 20                             // shader slot of the lightmap
.equ MAP_METALNESS, 1                                 // material map number
.equ MAP_NORMAL, 2                                    // material map number
.equ MAP_ROUGHNESS, 3                                 // material map number
.equ MAP_EMISSION, 5                                  // material map number
.equ BLACK, 0xFF000000                                // color as r, g, b, a bytes
.equ WHITE, 0xFFFFFFFF                                // color white
.equ GRAY, 0xFF828282                                 // color gray
.equ RAYWHITE, 0xFFF5F5F5                             // color of the screen text

/**
 * Cocoa.
 */
.equ Icon.LEADING, 1                                  // left side of the title
