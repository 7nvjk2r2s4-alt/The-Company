shader_type spatial;
// Draws a surface as a steel engraving. Shade is ink lines that follow the form and swell where it is
// darker. Every shape in the game uses this one shader, in one of three weights (see Kit):
//   underprint  the building: pale, thin lines
//   intaglio    anything that takes money: near-black and heavy
//   solid       the person, their things and the coins: flat paint, until age draws the lines in
render_mode unshaded, cull_back;
#include "res://shaders/sun.gdshaderinc"
#include "res://shaders/ink.gdshaderinc"
