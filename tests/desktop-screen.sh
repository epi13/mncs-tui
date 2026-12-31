#!/usr/bin/env bash
# Replay real VM scenes through SDL software surfaces without an attached display.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
bin/mncs-desktop-pack "$tmp/tree"
root=$tmp/tree/mncs-tui
mkdir -p "$root/target/devices"
cp target/devices/atlas "$root/target/devices/"
cat >"$tmp/events.c" <<'EVENTS'
#include <SDL2/SDL.h>
static int next_event(SDL_Event *);
#define SDL_WaitEvent next_event
#include "screen.c"
static int input_checks(void) {
    SDL_Event e;
    SDL_zero(e);
    e.type=SDL_KEYDOWN;
    const int keys[]={SDLK_UP,SDLK_DOWN,SDLK_RETURN,SDLK_BACKSPACE,'@','a','='};
    const int expected[]={'k','j',0,0,0,'a','='};
    for (unsigned i=0;i<sizeof keys/sizeof keys[0];i++) {
        e.key.keysym.sym=keys[i];
        if (input(&e)!=expected[i]) return 0;
    }
    e.key.keysym.mod=KMOD_RSHIFT;
    if (input(&e)!='+') return 0;
    e.type=SDL_MOUSEWHEEL;
    for (int y=-1;y<=1;y++) {
        e.wheel.y=y;
        if (input(&e)!=(y<0?'j':y>0?'k':0)) return 0;
    }
    e.type=SDL_MOUSEBUTTONDOWN;
    e.button.button=SDL_BUTTON_RIGHT;
    if (input(&e)!='m') return 0;
    e.button.button=SDL_BUTTON_LEFT;
    e.button.x=-1;
    e.button.y=20;
    if (input(&e)!=0) return 0;
    e.type=SDL_WINDOWEVENT;
    e.window.event=SDL_WINDOWEVENT_EXPOSED;
    if (input(&e)!=REPAINT) return 0;
    e.window.event=SDL_WINDOWEVENT_SIZE_CHANGED;
    return input(&e)==CHECK_EXTENT && display(RESIZE,800,600,792,544)
        && !display(RESIZE,800,600,800,600) && !display(RESIZE,779,600,792,544);
}
static int next_event(SDL_Event *e) {
    static unsigned n;
    // Left rail: preview profile 2, apply, next document, inspect.
    const int clicks[][2]={{70,48},{70,132},{70,216},{70,300}};
    const char expected[]="2ati";
    if (n==0 && !input_checks()) return 0;
    if (n>4) return 0;
    char name[32];
    snprintf(name,sizeof name,"frame%u.bmp",n);
    if (SDL_SaveBMP(SDL_GetWindowSurface(window),name)) return 0;
    if (n==4) e->type=SDL_QUIT;
    else {
        e->type=SDL_MOUSEBUTTONDOWN;
        e->button.button=SDL_BUTTON_LEFT;
        e->button.x=clicks[n][0];
        e->button.y=clicks[n][1];
        if (input(e)!=expected[n]) return 0;
    }
    n++;
    return 1;
}
EVENTS
cc -std=c11 -O2 -Idevices -Itarget/devices "$tmp/events.c" devices/display.c -lm -l:libSDL2-2.0.so.0 -o "$root/target/devices/screen"
export MNCS_VM=${MNCS_VM:-$PWD/../mncs-vm/target/release/mncs-vm}
export SDL_VIDEODRIVER=dummy XDG_STATE_HOME=$tmp/state
cd "$root"
timeout 90 bin/mncs-desktop --graphics --temporary
for i in {0..4}; do test -s "frame$i.bmp"; done
test "$(sha256sum frame?.bmp | cut -d' ' -f1 | sort -u | wc -l)" == 5
jq -e '.repository=="mncs-tui"' .mncs/project.json >/dev/null
echo 'PASS SDL scene presentation, four pointer events and close'
