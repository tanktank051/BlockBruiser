class_name Balance
extends RefCounted

const SIZE := 8
const CELL_POINTS := 1
const LINE_POINTS := 100
const TOUCH_LIFT := 0.85
const COLORS := [Color("00e5ff"),Color("9945ff"),Color("ff287f"),Color("00ffa3"),Color("ffe600"),Color("ff7628")]
# ID: bitmap, weight per orientation, palette index, rotations
const POOL := {
	"dot":["1",3,4,1], "duo":["11",4,3,2], "three":["111",5,0,2],
	"four":["1111",3,5,2], "five":["11111",2,4,2],
	"box":["11/11",7,2,1], "big":["111/111/111",2,1,1],
	"rect":["11/11/11",3,3,2], "corner":["10/11",4,1,4],
	"L":["10/10/11",3,5,4], "J":["01/01/11",2,0,4],
	"T":["111/010",3,2,4], "Z":["110/011",2,4,2],
	"S":["011/110",2,3,2], "step":["110/111",2,1,4]
}

# Three complementary trays, then normal weighted play.
const OPENING := [
	["three0","five0","box0"],
	["three0","three0","duo0"],
	["four0","three0","five0"]
]
