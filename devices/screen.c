// SDL provides the window, physical input and RGB transfer only.
#include <SDL2/SDL.h>
#include <stdio.h>
#include <stdlib.h>
#include "render.c"

typedef struct { int x,y,w,h,key; } Hit;
static Hit hit[32];
static unsigned hits;
static uint8_t atlas[3888];
static SDL_Window *window;
static SDL_Surface *image;

static int frame(unsigned w, unsigned h, unsigned count) {
    if (!w || !h || w>4096 || h>2160 || count>32) return 0;
    SDL_FreeSurface(image);
    image=SDL_CreateRGBSurfaceWithFormat(0,w,h,32,SDL_PIXELFORMAT_RGB888);
    if (!image) return 0;
    hits=0;
    for (unsigned i=0;i<count;i++) {
        uint8_t text[4096];
        unsigned x,y,width,height,ink,paper,key,n;
        if (scanf("%u %u %u %u %u %u %u %u",&x,&y,&width,&height,&ink,&paper,&key,&n)!=8 ||
            getchar()!='\n' || n>sizeof text || x>w || y>h || width>w-x || height>h-y ||
            ink>0xffffff || paper>0xffffff || (key && (key<32 || key>126 || key==64)) ||
            fread(text,1,n,stdin)!=n) return 0;
        if (key) hit[hits++]=(Hit){x,y,width,height,key};
        mncs_input_7 grid={.data=text,.len=n};
        mncs_input_8 font={.data=atlas,.len=sizeof atlas};
        for (unsigned j=0;j<height;j++) {
            uint32_t *row=(uint32_t *)((uint8_t *)image->pixels+(y+j)*image->pitch);
            for (unsigned k=0;k<width;k++)
                row[x+k]=mncs_entry(k,j,width,height,ink,paper,key!=0,grid,font);
        }
    }
    return 1;
}
static int present(void) {
    SDL_Surface *out=SDL_GetWindowSurface(window);
    return out && SDL_BlitSurface(image,NULL,out,NULL)==0 && SDL_UpdateWindowSurface(window)==0;
}
static int input(SDL_Event *e) {
    if (e->type==SDL_QUIT) return 'q';
    if (e->type==SDL_KEYDOWN) {
        int k=e->key.keysym.sym;
        if (k==SDLK_UP) return 'k';
        if (k==SDLK_DOWN) return 'j';
        if (k=='=' && (e->key.keysym.mod & KMOD_SHIFT)) return '+';
        if (k>=32 && k<=126 && k!='@') return k;
    }
    if (e->type==SDL_MOUSEWHEEL && e->wheel.y) return e->wheel.y>0?'k':'j';
    if (e->type==SDL_MOUSEBUTTONDOWN) {
        if (e->button.button==SDL_BUTTON_RIGHT) return 'm';
        if (e->button.button==SDL_BUTTON_LEFT) for (unsigned i=hits;i;i--) {
            Hit b=hit[i-1];
            if (e->button.x>=b.x && e->button.x<b.x+b.w &&
                e->button.y>=b.y && e->button.y<b.y+b.h) return b.key;
        }
    }
    return 0;
}
int main(int argc,char **argv) {
    if (argc!=2) return 2;
    FILE *f=fopen(argv[1],"rb");
    if (!f || fread(atlas,1,sizeof atlas,f)!=sizeof atlas || fgetc(f)!=EOF) return 2;
    fclose(f);
    if (SDL_Init(SDL_INIT_VIDEO)) goto error;
    window=SDL_CreateWindow("MNCS Workspace",SDL_WINDOWPOS_CENTERED,SDL_WINDOWPOS_CENTERED,
                            792,544,SDL_WINDOW_RESIZABLE);
    if (!window) goto error;
    SDL_SetWindowMinimumSize(window,780,390);
    SDL_SetWindowMaximumSize(window,4096,2160);
    unsigned w,h,count;
    while (scanf("%u %u %u",&w,&h,&count)==3) {
        if (!frame(w,h,count) || !present()) goto error;
        SDL_Event e;
        for (;;) {
            if (!SDL_WaitEvent(&e)) goto error;
            if (e.type==SDL_WINDOWEVENT) {
                if (e.window.event==SDL_WINDOWEVENT_EXPOSED && !present()) goto error;
                if (e.window.event==SDL_WINDOWEVENT_SIZE_CHANGED) {
                    int x,y;
                    SDL_GetWindowSize(window,&x,&y);
                    if (x>=780 && x<=4096 && y>=390 && y<=2160 && (x!=(int)w || y!=(int)h)) {
                        printf("@%dx%d\n",x,y);
                        break;
                    }
                }
            }
            int k=input(&e);
            if (k) { printf("%c\n",k); break; }
        }
        fflush(stdout);
    }
    SDL_FreeSurface(image);
    SDL_DestroyWindow(window);
    SDL_Quit();
    return feof(stdin)?0:2;
error:
    fprintf(stderr,"MNCS display failed: %s\n",SDL_GetError());
    return 2;
}
