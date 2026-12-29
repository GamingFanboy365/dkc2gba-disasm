; RAM of the shell code where the base files need it too
; In a shop only object 0, the Kong, is there, so the next one's memory is free.
RSSET wObjects + OBJ_SIZE + 1
DEF wShellShopMore      RB 2                   ; group and number of the texts after the welcome
DEF wShellKlubba        RB 1                   ; what A does when all is said: 0 leave, 1 pay, 2 go to the Lost World
DEF wShellKeeperTime    RB 1                   ; Klubba's and Wrinkly's animation
DEF wShellKeeperPicture RB 1                   ; the picture whose tiles are loaded
DEF wShellKeeperBank    RB 1                   ; and the VRAM bank, as in OBJ_OAM_ATTR
DEF wShellKeeperNew     RB 1                   ; not 0: another picture than in the frame before
DEF wShellKeeperMaps    RW 1                   ; the background's shares of the pictures, or 0
