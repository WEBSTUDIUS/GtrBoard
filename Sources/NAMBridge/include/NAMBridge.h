#ifndef GTRBOARD_NAM_BRIDGE_H
#define GTRBOARD_NAM_BRIDGE_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct GTRNAM GTRNAM;

GTRNAM *gtr_nam_create(const char *path, double sample_rate, char *error, size_t error_size);
void gtr_nam_destroy(GTRNAM *model);
int gtr_nam_latency(const GTRNAM *model);
void gtr_nam_process(GTRNAM *model, double *left, double *right, int frames);

#ifdef __cplusplus
}
#endif

#endif
