# Device adapter only. Input and draw data never become Tcl scripts.
package require Tk
wm title . "MNCS Workspace"
wm minsize . 780 390
canvas .c -width 792 -height 544 -bg #101923 -highlightthickness 0
pack .c -fill both -expand 1
set labels [dict create 49 Minimal 50 Development 51 Operations 52 Compact 97 Apply 99 Cancel 119 Workspace 116 "Next tab" 103 Group 109 Menu 105 Inspect 117 Undo]
set channel [open [list | bin/mncs-desktop --canvas {*}$argv 2>@stderr] r+]
fconfigure $channel -blocking 0 -buffering line -encoding utf-8 -translation lf
proc send {key} {
    global channel
    if {[catch {puts -nonewline $channel $key; flush $channel}]} {exit 1}
}
proc receive {} {
    global channel labels
    if {[gets $channel line] < 0} {
        if {[eof $channel]} {exit}
        return
    }
    lassign [split $line "\t"] controls content status
    .c delete all
    foreach item [split $controls ,] {
        lassign [split $item /] x y w h code active
        set color [expr {$active ? "#126c68" : "#243547"}]
        .c create rectangle $x $y [expr {$x+$w}] [expr {$y+$h}] -fill $color -outline {} -tags k$code
        .c create text [expr {$x+$w/2}] [expr {$y+$h/2}] -text [dict get $labels $code] -font {Sans 10 bold} -fill #f4f8fc -tags k$code
        .c bind k$code <Button-1> [list send [format %c $code]]
    }
    set lines [split [encoding convertfrom utf-8 [binary decode base64 $content]] "\n"]
    .c create text 20 113 -anchor nw -text [lindex $lines 0] -font {Monospace 11 bold} -fill #71e5cd
    .c create text 20 148 -anchor nw -text [join [lrange $lines 1 end] "\n"] -font {Monospace 10} -fill #dae6ef
    set y [expr {[winfo height .c]-36}]
    .c create rectangle 0 $y [winfo width .c] [expr {$y+36}] -fill #182b39 -outline {}
    .c create text 20 [expr {$y+18}] -anchor w -fill #96d9cc -font {Monospace 10} -text "[binary decode base64 $status]    Right-click for menu    q to exit"
}
proc resize {} {
    send "@[winfo width .c]x[winfo height .c]\n"
}
bind .c <Configure> {after cancel resize; after 150 resize}
bind . <KeyPress> {if {%A ne "@" && [regexp {^[ -~]$} %A]} {send %A}}
bind . <Up> {send k}
bind . <Down> {send j}
bind . <Button-3> {send m}
bind . <Button-4> {send k}
bind . <Button-5> {send j}
wm protocol . WM_DELETE_WINDOW {send q}
fileevent $channel readable receive
focus .c
