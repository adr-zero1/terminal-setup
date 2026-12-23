#include <CoreGraphics/CoreGraphics.h>
#include <stdio.h>
#include <stdlib.h>
extern int DisplayServicesGetBrightness(CGDirectDisplayID, float *);
extern int DisplayServicesSetBrightness(CGDirectDisplayID, float);
int main(int argc, char **argv) {
    CGDirectDisplayID ids[16];
    uint32_t n = 0;
    CGGetOnlineDisplayList(16, ids, &n);
    for (uint32_t i = 0; i < n; i++) {
        if (!CGDisplayIsBuiltin(ids[i])) continue;
        float now = 0;
        if (DisplayServicesGetBrightness(ids[i], &now) != 0) return 1;
        if (argc > 1) {
            float v = atof(argv[1]) / 100.0f;
            if (argv[1][0] == '+' || argv[1][0] == '-') v += now;
            now = v < 0.02f ? 0.02f : (v > 1 ? 1 : v);
            if (DisplayServicesSetBrightness(ids[i], now) != 0) return 1;
        }
        printf("%d\n", (int)(now * 100 + 0.5f));
        return 0;
    }
    return 1;
}
