; Donkey Kong Country 2: numbers of the places on the maps (WorldMapLocations, made by dkc2/tools/shell_maps.py).
; $01 to $2f are the levels and bosses themselves, by their level number (docs/worlds.md).
DEF LEVELS        EQU $30                      ; one more than the last level's number
DEF MAP_WORLDS    EQU $30                      ; the worlds on the overview: world n is MAP_WORLDS + n - 1
DEF MAP_FLIGHTS   EQU $38                      ; the copter's way out of world n: MAP_FLIGHTS + n - 1
DEF MAP_SHOPS     EQU $40                      ; and up: five for each world, in the order of the shop types below
DEF MAP_LOCATIONS EQU $68                      ; how many there are
DEF LOST_WORLD    EQU 8                        ; its number as a world; the seven others are 1 to 7
DEF KLUBBA_PLACE  EQU MAP_SHOPS + 4            ; Klubba's Kiosk of world n: KLUBBA_PLACE + 5 * (n - 1); the Lost World's is the way out
DEF LOST_LEVELS   EQU $2b                      ; the Lost World's first; paid for in World 2, the next one in World 3 ...
DEF KORE_LEVEL    EQU $0b                      ; Krocodile Kore
DEF KROOL_LEVEL   EQU $29                      ; K. Rool Duel
DEF FIRST_BOSS    EQU $23                      ; Krow's Nest; the boss of world n (1 to 7) is FIRST_BOSS + n - 1
