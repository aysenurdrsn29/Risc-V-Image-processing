// Camera access from Ibex (see rtl/camera and top_zedboard_cam.sv).
#ifndef CAMERA_H_
#define CAMERA_H_

#include <stdint.h>

#define CAM_WIDTH  320
#define CAM_HEIGHT 240

// Frozen frame: CAM_WIDTH * CAM_HEIGHT gray bytes, pixel (x, y) = CAM_FRAME[y * CAM_WIDTH + x]
#define CAM_FRAME ((volatile uint8_t *)0x80100000)

// Control register
#define CAM_CTRL (*(volatile uint32_t *)0x80005000)
#define CAM_FREEZE      (1u << 0)
#define CAM_FRAME_READY (1u << 1)
#define CAM_INIT_DONE   (1u << 2)
#define CAM_INIT_ERR    (1u << 3)
#define CAM_CHIP_ID()   (CAM_CTRL >> 16)

// Ask for a frozen frame and wait until it is complete in memory.
static inline void cam_freeze(void) {
  CAM_CTRL = CAM_FREEZE;
  while (!(CAM_CTRL & CAM_FRAME_READY)) {
  }
}

// Let the camera update the frame again.
static inline void cam_release(void) { CAM_CTRL = 0; }

#endif  // CAMERA_H_
