shader_type spatial;
// The same print for somebody sitting for a portrait, in a little room of his own with a lamp in it.
render_mode ambient_light_disabled, specular_disabled, cull_back;
#define SITTER
#include "res://shaders/engrave.gdshaderinc"
#include "res://shaders/ink.gdshaderinc"
