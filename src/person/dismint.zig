const std = @import("std");

const game = @import("../game.zig");
const person_i = @import("person_i.zig");
const Movement = person_i.Movement;

pub const Dismint = struct {
    just_good_corner: bool = false,

    pub fn move(self: *Dismint, game_position: game.GamePosition) Movement {
        if (game_position.walkway_align == game.WalkwayAlign.horizontal) {
            return Movement.right;
        }
        if (game_position.walkway_align == game.WalkwayAlign.vertical) {
            return Movement.down;
        } else {
            const x_diff = game_position.g_x - game_position.p_x;
            const y_diff = game_position.g_y - game_position.p_y;
            const random_choice = if (x_diff > y_diff)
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

            if (game_position.cw_right != null and game_position.cw_down != null) {
                // good corner
                if (right_good != down_good) {
                    self.just_good_corner = true;
                    return if (right_good) Movement.right else Movement.down;
                } else {
                    unreachable;
                }
            } else {
                if (down_good or right_good) {
                    defer self.just_good_corner = false;
                }
                if (game_position.cw_right == null) {
                    return if (self.just_good_corner and (game_position.cw_left != null and game_position.cw_left.? == game.CrosswalkStatus.yellow) or down_good)
                        Movement.down
                    else
                        Movement.right;
                } else {
                    return if (self.just_good_corner and (game_position.cw_up != null and game_position.cw_up.? == game.CrosswalkStatus.yellow) or right_good)
                        Movement.right
                    else
                        Movement.down;
                }
            }
        }
    }

    pub fn person(self: *Dismint) person_i.Person {
        return person_i.Person.init(self, .{ 215, 71, 75 });
    }
};
