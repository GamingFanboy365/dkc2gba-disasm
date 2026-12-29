; Donkey Kong Country 2: numbers of the places on the maps (WorldMapLocations, made by dkc2/tools/shell_maps.py).
; $01 to $2f are the levels and bosses themselves, by their level number (docs/worlds.md).
DEF LEVELS        EQU $30                      ; one more than the last level's number
DEF MAP_WORLDS    EQU $30                      ; the worlds on the overview: world n is MAP_WORLDS + n - 1
DEF MAP_FLIGHTS   EQU $38                      ; the copter's way out of world n: MAP_FLIGHTS + n - 1
DEF MAP_SHOPS     EQU $40                      ; and up: five for each world, in the order of the shop types below
DEF MAP_LOCATIONS EQU $68                      ; how many there are
DEF LOST_WORLD    EQU 8                        ; its number as a world; the seven others are 1 to 7
DEF FIRST_BOSS    EQU $23                      ; Krow's Nest; the boss of world n (1 to 7) is FIRST_BOSS + n - 1
