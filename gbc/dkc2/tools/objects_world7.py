"""What stands and moves in World 7, the Flying Krock (objects_convert.py takes this in and says what a module can have)"""

LEVELS = (40, 41)
BONUS = {40: (158,), 41: ()}
KROOL_ROOMS = (41, 146)


def place(conv, cls, name, right, flags, x, y, p):
    if cls == 211:
        conv.add(name, 128, 100, "Init_KRool")        # KRool_Start puts him in his place
    elif cls == 85 and conv.room.n in KROOL_ROOMS:
        pass                                          # the barrels he shoots are made by him
    else:
        return False
    return True
