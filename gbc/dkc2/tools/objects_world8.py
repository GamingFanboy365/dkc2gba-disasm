"""What stands and moves in the Lost World (objects_convert.py takes this in and says what a module can have)"""

LEVELS = (42, 43, 44, 45, 46, 146)
BONUS = {42: (159,), 43: (160,), 44: (161,), 45: (162,), 46: (163,), 146: ()}
OTHER_ROOMS = (47, 48, 49, 50)                        # the rest of Animal Antics


def place(conv, cls, name, right, flags, x, y, p):
    return False
