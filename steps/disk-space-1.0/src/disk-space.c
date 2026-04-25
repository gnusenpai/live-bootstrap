#include <stdio.h>
#include <fiwix/statfs.h>
#include <fiwix/unistd.h>

extern long _sys_call2(long sys_call, long one, long two);

int main(void) {
    struct statfs fs;

    _sys_call2(SYS_statfs, "/", &fs);
    printf("--> STATFS: %d / %d\n",
            fs.f_blocks - fs.f_bavail,
            fs.f_blocks);
    return 0;
}
