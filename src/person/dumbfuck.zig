const std = @import("std");

const game = @import("../game.zig");
const person_i = @import("person_i.zig");
const Movement = person_i.Movement;

pub const DumbFuck = struct {
    pub fn move(_: *DumbFuck, game_position: game.GamePosition) Movement {
        if (game_position.p_x < game_position.g_x - 1) {
            return Movement.right;
        } else {
            return Movement.down;
        }
    }

    pub fn person(self: *DumbFuck) person_i.Person {
        return person_i.Person.init(self, .{ 0, 255, 150 });
    }
};
