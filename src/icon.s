/**
 * FILE: icon.s
 *
 * DESCRIPTION:
 * The logo of kA on the window and in the Dock. raylib cannot set either
 * one on a Mac, so this talks to Cocoa through the Objective-C runtime.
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
 * @brief   Send one message to a Cocoa object.
 *
 * @details The selector is looked up by its name, then the message is sent
 *          with at most one argument.
 *
 * @param   x0  object or class that receives it
 * @param   x1  name of the message
 * @param   x2  argument, if the message takes one
 * @retval  x0  answer of the object
 */
icon_send:
.icon_send_Look_Up:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep the receiver
  mov     x20, x2                                     // keep the argument
  mov     x0, x1                                      // name of the message
  bl      _sel_registerName                           // call function
.icon_send_Message:
  mov     x1, x0                                      // selector
  mov     x0, x19                                     // receiver
  mov     x2, x20                                     // argument
  bl      _objc_msgSend                               // call function
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Load the picture of the logo.
 *
 * @details The file is found next to the assets, in the engine folder or in
 *          the Resources folder of the app.
 *
 * @param   None
 * @retval  x0  NSImage, or nil if the file is missing
 */
icon_load:
.icon_load_Name:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  adrp    x0, icon_string@PAGE                        // load page of class name
  add     x0, x0, icon_string@PAGEOFF                 // load address of class name
  bl      _objc_getClass                              // call function
  adrp    x1, icon_utf8@PAGE                          // load page of message
  add     x1, x1, icon_utf8@PAGEOFF                   // load address of message
  adrp    x2, icon_path@PAGE                          // load page of file name
  add     x2, x2, icon_path@PAGEOFF                   // load address of file name
  bl      icon_send                                   // call function
  mov     x19, x0                                     // keep the file name
.icon_load_Picture:
  adrp    x0, icon_image@PAGE                         // load page of class name
  add     x0, x0, icon_image@PAGEOFF                  // load address of class name
  bl      _objc_getClass                              // call function
  adrp    x1, icon_alloc@PAGE                         // load page of message
  add     x1, x1, icon_alloc@PAGEOFF                  // load address of message
  bl      icon_send                                   // call function
  adrp    x1, icon_read@PAGE                          // load page of message
  add     x1, x1, icon_read@PAGEOFF                   // load address of message
  mov     x2, x19                                     // file name
  bl      icon_send                                   // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Show the logo in the Dock.
 *
 * @details Works also when the engine runs outside the app.
 *
 * @param   x0  NSImage of the logo
 * @retval  None
 */
icon_dock:
.icon_dock_Application:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep the picture
  adrp    x0, icon_application@PAGE                   // load page of class name
  add     x0, x0, icon_application@PAGEOFF            // load address of class name
  bl      _objc_getClass                              // call function
  adrp    x1, icon_shared@PAGE                        // load page of message
  add     x1, x1, icon_shared@PAGEOFF                 // load address of message
  bl      icon_send                                   // call function
  adrp    x1, icon_set_dock@PAGE                      // load page of message
  add     x1, x1, icon_set_dock@PAGEOFF               // load address of message
  mov     x2, x19                                     // picture
  bl      icon_send                                   // call function
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Make a view of the size of the title bar that shows the logo.
 *
 * @details The frame is an NSRect, four doubles in d0 to d3.
 *
 * @param   x0  NSImage of the logo
 * @retval  x0  NSImageView
 */
icon_view:
.icon_view_Allocate:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  mov     x29, sp                                     // set the frame
  mov     x19, x0                                     // keep the picture
  adrp    x0, icon_image_view@PAGE                    // load page of class name
  add     x0, x0, icon_image_view@PAGEOFF             // load address of class name
  bl      _objc_getClass                              // call function
  adrp    x1, icon_alloc@PAGE                         // load page of message
  add     x1, x1, icon_alloc@PAGEOFF                  // load address of message
  bl      icon_send                                   // call function
  mov     x20, x0                                     // keep the view
.icon_view_Frame:
  adrp    x0, icon_frame@PAGE                         // load page of message
  add     x0, x0, icon_frame@PAGEOFF                  // load address of message
  bl      _sel_registerName                           // call function
  mov     x1, x0                                      // selector
  mov     x0, x20                                     // view
  movi    d0, #0                                      // left edge
  movi    d1, #0                                      // bottom edge
  fmov    d2, #26.0                                   // width
  fmov    d3, #22.0                                   // height
  bl      _objc_msgSend                               // call function
  mov     x20, x0                                     // keep the ready view
.icon_view_Picture:
  adrp    x1, icon_set_image@PAGE                     // load page of message
  add     x1, x1, icon_set_image@PAGEOFF              // load address of message
  mov     x2, x19                                     // picture
  bl      icon_send                                   // call function
  mov     x0, x20                                     // the view
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Hang the logo in the title bar, left of the title.
 *
 * @details A title bar accessory stays visible all the time.
 *
 * @param   x0  NSImage of the logo
 * @param   x1  NSWindow
 * @retval  None
 */
icon_title:
.icon_title_Allocate:
  stp     x29, x30, [sp, #-48]!                       // save frame and return address
  stp     x19, x20, [sp, #16]                         // save registers
  str     x21, [sp, #32]                              // save register
  mov     x29, sp                                     // set the frame
  mov     x21, x1                                     // keep the window
  bl      icon_view                                   // call function
  mov     x19, x0                                     // keep the view
  adrp    x0, icon_accessory@PAGE                     // load page of class name
  add     x0, x0, icon_accessory@PAGEOFF              // load address of class name
  bl      _objc_getClass                              // call function
  adrp    x1, icon_new@PAGE                           // load page of message
  add     x1, x1, icon_new@PAGEOFF                    // load address of message
  bl      icon_send                                   // call function
  mov     x20, x0                                     // keep the accessory
.icon_title_Fill:
  adrp    x1, icon_set_view@PAGE                      // load page of message
  add     x1, x1, icon_set_view@PAGEOFF               // load address of message
  mov     x2, x19                                     // view
  bl      icon_send                                   // call function
  mov     x0, x20                                     // accessory
  adrp    x1, icon_set_side@PAGE                      // load page of message
  add     x1, x1, icon_set_side@PAGEOFF               // load address of message
  mov     x2, #Icon.LEADING                           // before the title
  bl      icon_send                                   // call function
  mov     x0, x21                                     // window
  adrp    x1, icon_add@PAGE                           // load page of message
  add     x1, x1, icon_add@PAGEOFF                    // load address of message
  mov     x2, x20                                     // accessory
  bl      icon_send                                   // call function
  ldr     x21, [sp, #32]                              // restore register
  ldp     x19, x20, [sp, #16]                         // restore registers
  ldp     x29, x30, [sp], #48                         // restore frame and return address
  ret                                                 // return to caller

/**
 * @brief   Put the logo on the window and in the Dock.
 *
 * @details Call after the window is open. Without the picture file nothing
 *          happens.
 *
 * @param   None
 * @retval  None
 */
.global _icon_show                                    // other files use it
_icon_show:
.icon_show_Load:
  stp     x29, x30, [sp, #-32]!                       // save frame and return address
  str     x19, [sp, #16]                              // save register
  mov     x29, sp                                     // set the frame
  bl      icon_load                                   // call function
  cbz     x0, .icon_show_Return                       // branch if the file is missing
  mov     x19, x0                                     // keep the picture
.icon_show_Dock:
  bl      icon_dock                                   // call function
.icon_show_Window:
  bl      _GetWindowHandle                            // call function
  mov     x1, x0                                      // window
  mov     x0, x19                                     // picture
  bl      icon_title                                  // call function
.icon_show_Return:
  ldr     x19, [sp, #16]                              // restore register
  ldp     x29, x30, [sp], #32                         // restore frame and return address
  ret                                                 // return to caller

/**
 * Test data and constants.
 * The .cstring section holds constant text.
 */
.cstring                                              // read-only text section
icon_path:
  .asciz  "kA-icon.png"                               // picture of the logo
icon_string:
  .asciz  "NSString"                                  // class of texts
icon_image:
  .asciz  "NSImage"                                   // class of pictures
icon_image_view:
  .asciz  "NSImageView"                               // class of picture views
icon_accessory:
  .asciz  "NSTitlebarAccessoryViewController"         // class of title bar parts
icon_application:
  .asciz  "NSApplication"                             // class of the program
icon_utf8:
  .asciz  "stringWithUTF8String:"                     // text from bytes
icon_alloc:
  .asciz  "alloc"                                     // make room for an object
icon_new:
  .asciz  "new"                                       // make a ready object
icon_read:
  .asciz  "initWithContentsOfFile:"                   // read a picture
icon_shared:
  .asciz  "sharedApplication"                         // the running program
icon_set_dock:
  .asciz  "setApplicationIconImage:"                  // picture of the Dock
icon_frame:
  .asciz  "initWithFrame:"                            // a view of a size
icon_set_image:
  .asciz  "setImage:"                                 // picture of a view
icon_set_view:
  .asciz  "setView:"                                  // view of an accessory
icon_set_side:
  .asciz  "setLayoutAttribute:"                       // side of the title bar
icon_add:
  .asciz  "addTitlebarAccessoryViewController:"       // hang it in the window
