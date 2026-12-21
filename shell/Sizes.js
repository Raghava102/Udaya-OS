// Desktop widget sizes, like macOS: small (a square), medium (two squares wide)
// and large (four squares). Two small widgets sit side by side in one column.
.pragma library
var CELL = 176
var GAP = 16
var W = { s: CELL, m: CELL * 2 + GAP, l: CELL * 2 + GAP }
var H = { s: CELL, m: CELL, l: CELL * 2 + GAP }
// what each widget starts as
var DEFAULT = { clock: "l", calendar: "m", system: "m", weather: "m", festival: "m",
                focus: "m", notes: "l", music: "m", photos: "l", network: "m", batteries: "m" }
function w(size) { return W[size] || W.m }
function h(size) { return H[size] || H.m }
