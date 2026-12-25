#ifndef FISHHOOK_H
#define FISHHOOK_H

#import <stddef.h>
#import <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

int rebind_symbols_image(void *header,
                         intptr_t slide,
                         const char *symbol_name,
                         void *replacement,
                         void **replaced);

struct rebinding {
    const char *name;
    void *replacement;
    void **replaced;
};

int rebind_symbols(struct rebinding rebindings[], size_t rebindings_nel);
int rebind_symbol(const char *symbol_name, void *replacement, void **replaced);

#ifdef __cplusplus
}
#endif

#endif
