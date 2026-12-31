// Device transport only. The admitted MNCS kernel computes every RGB sample.
#include "render.c"
#include "display.h"
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    if (argc != 2) return 2;
    FILE *font = fopen(argv[1], "rb");
    uint8_t atlas[3888], text[4096];
    if (!font || fread(atlas, 1, sizeof atlas, font)!=sizeof atlas || fgetc(font)!=EOF) return 2;
    fclose(font);
    unsigned w,h,count;
    if (scanf("%u %u %u", &w,&h,&count)!=3 || !display(FRAME,w,h,count)) return 2;
    uint8_t *pixels = calloc((size_t)w*h,3);
    if (!pixels) return 3;
    for (unsigned i=0;i<count;i++) {
        unsigned x,y,width,height,ink,paper,align,n;
        if (scanf("%u %u %u %u %u %u %u %u",&x,&y,&width,&height,&ink,&paper,&align,&n)!=8 ||
            getchar()!='\n' || n>sizeof text || !display(RECTANGLE,w,h,x,y,width,height) ||
            !display(LAYER,ink,paper,0,n) || align>1 || fread(text,1,n,stdin)!=n) return 2;
        mncs_input_7 grid={.data=text,.len=n};
        mncs_input_8 font_view={.data=atlas,.len=sizeof atlas};
        for (unsigned j=0;j<height;j++) for (unsigned k=0;k<width;k++) {
            uint64_t c=mncs_entry(k,j,width,height,ink,paper,align,grid,font_view);
            uint8_t *p=pixels+3*((y+j)*w+x+k);
            p[0]=c>>16; p[1]=c>>8; p[2]=c;
        }
    }
    printf("P6\n%u %u\n255\n",w,h);
    int result=fwrite(pixels,3,(size_t)w*h,stdout)==(size_t)w*h ? 0:3;
    free(pixels);
    return result;
}
