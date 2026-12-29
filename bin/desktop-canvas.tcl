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
# The transport packs text cells and supplies a PhotoImage blit target.
# The generated MNCS entry point owns coverage, color and glyph placement.
proc render {controls layers slots} {
    global labels hitboxes
    set hitboxes {}
    set packets {}
    foreach item [split $layers ,] {
        lassign [split $item /] slot x y w h ink paper
        if {$slot == 0} {set width $w; set height $h}
        set grid ""
        foreach row [lrange [split [lindex $slots $slot] "\n"] 0 31] {
            append grid [format "%-128.128s" [regsub -all {[^ -~]} $row ?]]
        }
        lappend packets "$x $y $w $h $ink $paper 0 [string length $grid]\n$grid"
    }
    foreach item [split $controls ,] {
        lassign [split $item /] x y w h code active
        set label [dict get $labels $code]
        set paper [expr {$active ? 0x126c68 : 0x243547}]
        lappend packets "$x $y $w $h 16054524 $paper 1 [string length $label]\n$label"
        lappend hitboxes [list $x $y [expr {$x+$w}] [expr {$y+$h}] $code]
    }
    set pipe [open {| target/devices/pixels target/devices/atlas} r+]
    fconfigure $pipe -translation binary -encoding binary
    puts $pipe "$width $height [llength $packets]"
    puts -nonewline $pipe [join $packets ""]
    close $pipe write
    set rgb [read $pipe]
    close $pipe
    if {![string match "P6*" $rgb]} {error "MNCS pixel device failed"}
    if {![llength [info commands frameImage]]} {image create photo frameImage}
    frameImage configure -data $rgb -format ppm
    .c create image 0 0 -anchor nw -image frameImage
}
proc hit {x y} {
    global hitboxes
    foreach rect $hitboxes {
        lassign $rect left top right bottom code
        if {$x >= $left && $x < $right && $y >= $top && $y < $bottom} {
            send [format %c $code]
            return
        }
    }
}
set hitboxes {}
if {![info exists env(MNCS_TK_VECTOR)]} {bind .c <Button-1> {hit %x %y}}
wm maxsize . 4096 2160
proc receive {} {
    global env
    global channel labels
    if {[gets $channel line] < 0} {
        if {[eof $channel]} {exit}
        return
    }
    lassign [split $line "\t"] controls content status layers terminal
    .c delete all
    set lines [split [encoding convertfrom utf-8 [binary decode base64 $content]] "\n"]
    set slots [list "" [lindex $lines 0] [join [lrange $lines 1 end] "\n"] \
        [binary decode base64 $terminal] "[binary decode base64 $status]    Right-click for menu    q to exit"]
    if {![info exists env(MNCS_TK_VECTOR)]} {
        render $controls $layers $slots
        return
    }
    foreach item [split $layers ,] {
        lassign [split $item /] slot x y w h ink paper
        if {$h == 0 || $w == 0} continue
        .c create rectangle $x $y [expr {$x+$w}] [expr {$y+$h}] -fill [format "#%06x" $paper] -outline {}
        set font [expr {$slot == 1 ? "Monospace 11 bold" : "Monospace 10"}]
        set limit [expr {($h-10)/[font metrics $font -linespace]}]
        if {$limit < 1} continue
        set text [join [lrange [split [lindex $slots $slot] "\n"] 0 [expr {$limit-1}]] "\n"]
        .c create text [expr {$x+9}] [expr {$y+6}] -anchor nw -text $text -font $font -fill [format "#%06x" $ink]
    }
    foreach item [split $controls ,] {
        lassign [split $item /] x y w h code active
        set color [expr {$active ? "#126c68" : "#243547"}]
        .c create rectangle $x $y [expr {$x+$w}] [expr {$y+$h}] -fill $color -outline {} -tags k$code
        .c create text [expr {$x+$w/2}] [expr {$y+$h/2}] -text [dict get $labels $code] -font {Sans 10 bold} -fill #f4f8fc -tags k$code
        .c bind k$code <Button-1> [list send [format %c $code]]
    }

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
