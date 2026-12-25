class_name FormMoves
extends Resource
## A form's moves baked for its crowd (tools/make_forms.gd): every far-skin vertex's place and normal on each
## frame of each gait, in one picture of half floats (places on the left half, normals on the right).

@export var image: Image
@export var w := 1024        ## vertices to a row
@export var rows := 1        ## rows to a frame
@export var frames := 20     ## frames to a gait
