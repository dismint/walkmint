const std = @import("std");

const game = @import("../game.zig");
const person_i = @import("person_i.zig");
const Movement = person_i.Movement;

pub const Basemint = struct {
    pub fn move(_: *Basemint, game_position: game.GamePosition) Movement {
        if (game_position.walkway_align == game.WalkwayAlign.horizontal) {
            return Movement.right;
        }
        if (game_position.walkway_align == game.WalkwayAlign.vertical) {
            return Movement.down;
        } else {
            const choice = std.crypto.random.uintLessThan(u8, 2);
            const random_choice = if (choice == 0)
                Movement.right
            else
                Movement.down;

            if (game_position.cw_right == null and
                game_position.cw_down == null)
            {
                if (game_position.p_y == game_position.g_y - 1) {
                    return Movement.right;
                } else if (game_position.p_x == game_position.g_x - 1) {
                    return Movement.down;
                } else {
                    return random_choice;
                }
            }

            const right_good =
                game_position.cw_right != null and
                game_position.cw_right.? != game.CrosswalkStatus.red;
            const down_good =
                game_position.cw_down != null and
                game_position.cw_down.? != game.CrosswalkStatus.red;

            if (right_good != down_good) {
                return if (right_good) Movement.right else Movement.down;
            } else {
                if (game_position.cw_right == null) {
                    return Movement.right;
                } else if (game_position.cw_down == null) {
                    return Movement.down;
                }
                return random_choice;
            }
        }
    }

    pub fn person(self: *Basemint) person_i.Person {
        return person_i.Person.init(self, .{ 255, 0, 0 });
    }
};
