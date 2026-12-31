// SDL provides the window, physical input and RGB transfer only.
#include <SDL2/SDL.h>
#include <stdio.h>
#include <stdlib.h>
#include "render.c"
#include "display.h"

typedef struct { int x,y,w,h,key; } Hit;
static Hit hit[32];
static unsigned hits;
static uint8_t atlas[3888];
static SDL_Window *window;
static SDL_Surface *image;

static int frame(unsigned w, unsigned h, unsigned count) {
    if (!display(FRAME,w,h,count)) return 0;
    SDL_FreeSurface(image);
    image=SDL_CreateRGBSurfaceWithFormat(0,w,h,32,SDL_PIXELFORMAT_RGB888);
    if (!image) return 0;
    hits=0;
    for (unsigned i=0;i<count;i++) {
        uint8_t text[4096];
        unsigned x,y,width,height,ink,paper,key,n;
        if (scanf("%u %u %u %u %u %u %u %u",&x,&y,&width,&height,&ink,&paper,&key,&n)!=8 ||
            getchar()!='\n' || n>sizeof text || !display(RECTANGLE,w,h,x,y,width,height) ||
            !display(LAYER,ink,paper,key,n) ||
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
    // Read only the active union member. Return and Backspace are text
    // editing keys in Platform, but this desktop accepts commands only.
    uint32_t key=0,mods=0,button=0,wheel=0,window_event=0;
    switch (e->type) {
    case SDL_KEYDOWN:
        key=e->key.keysym.sym;
        if (key==SDLK_RETURN || key==SDLK_BACKSPACE) return 0;
        mods=e->key.keysym.mod;
        break;
    case SDL_MOUSEBUTTONDOWN: button=e->button.button; break;
    case SDL_MOUSEWHEEL: wheel=(uint32_t)e->wheel.y; break;
    case SDL_WINDOWEVENT: window_event=e->window.event; break;
    }
    int action=display(SDL_EVENT,e->type,key,mods,button,wheel,window_event);
    if (action!=POINTER_HIT) return action;
    for (unsigned i=hits;i;i--) {
        Hit b=hit[i-1];
        int selected=display(HIT_TEST,e->button.x,e->button.y,b.x,b.y,b.w,b.h,b.key);
        if (selected) return selected;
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
            int k=input(&e);
            if (k==REPAINT && !present()) goto error;
            if (k==CHECK_EXTENT) {
                int x,y;
                SDL_GetWindowSize(window,&x,&y);
                if (display(RESIZE,x,y,w,h)) {
                    printf("@%dx%d\n",x,y);
                    break;
                }
            }
            if (k>0 && k<POINTER_HIT) { printf("%c\n",k); break; }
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
