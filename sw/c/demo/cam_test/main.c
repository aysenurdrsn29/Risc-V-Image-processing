// Camera test on Ibex: check the camera status, freeze one frame, read it.
// In simulation the frame is a test image with pixel i = i % 251.
#include <stdint.h>

#include "camera.h"
#include "demo_system.h"

int main(void) {
  puts("cam_test\n");

  // 1. wait for the camera setup to finish
  while (!(CAM_CTRL & (CAM_INIT_DONE | CAM_INIT_ERR))) {
  }
  puts("init_done=");
  puthex((CAM_CTRL & CAM_INIT_DONE) ? 1 : 0);
  puts(" init_err=");
  puthex((CAM_CTRL & CAM_INIT_ERR) ? 1 : 0);
  puts(" chip_id=");
  puthex(CAM_CHIP_ID());
  puts("\n");

  // 2. freeze a frame and read all pixels
  reset_mcycle();
  cam_freeze();
  uint32_t t_freeze = get_mcycle();

  uint32_t sum = 0;
  uint32_t errors = 0;
  for (uint32_t i = 0; i < CAM_WIDTH * CAM_HEIGHT; i++) {
    uint8_t p = CAM_FRAME[i];
    sum += p;
    if (p != (uint8_t)(i % 251)) errors++;   // only meaningful in simulation
  }
  cam_release();

  puts("freeze cycles=");
  puthex(t_freeze);
  puts(" pixel sum=");
  puthex(sum);
  puts(" test pattern errors=");
  puthex(errors);
  puts("\n");

  // 3. a few pixels from the middle of the image
  puts("center pixels:");
  for (int x = 156; x < 164; x++) {
    puts(" ");
    puthex(CAM_FRAME[120 * CAM_WIDTH + x]);
  }
  puts("\ndone\n");

  while (1) {
  }
}
