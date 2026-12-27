/* Build with aarch64-openwrt-linux-musl-gcc -Os -static -s -o bin/blockdev-arm64 src/blockdev.c */
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/ioctl.h>
#include <unistd.h>
#define GET_RO _IO(0x12,94)
#define SET_RO _IO(0x12,93)
int main(int argc,char **argv) {
    if (argc != 3) return 2;
    const char *paths[]={"/dev/mmcblk0p1","/dev/mmcblk0p26","/dev/mmcblk0p28","/dev/mmcblk0p39","/dev/mmcblk0p41",NULL};
    int i=0;
    while (paths[i] && strcmp(paths[i],argv[2])) i++;
    if (!paths[i]) return 2;
    int fd=open(paths[i],O_RDONLY|O_NOFOLLOW|O_CLOEXEC);
    struct stat st;
    if (fd<0 || fstat(fd,&st) || !S_ISBLK(st.st_mode)) return 1;
    int ro=0;
    if (!strcmp(argv[1],"--getro")) {
        if (ioctl(fd,GET_RO,&ro)) return 1;
        printf("%d\n",ro);
    } else {
        if (!strcmp(argv[1],"--setro")) ro=1;
        else if (strcmp(argv[1],"--setrw")) return 2;
        if (ioctl(fd,SET_RO,&ro)) return 1;
    }
    return close(fd)!=0;
}
