const std = @import("std");

const game = @import("../game.zig");
const person_i = @import("person_i.zig");
const Movement = person_i.Movement;

pub const RandomFuck = struct {
    pub fn move(_: *RandomFuck, game_position: game.GamePosition) Movement {
        switch (game_position.walkway_align) {
            .horizontal => return Movement.right,
            .vertical => return Movement.down,
            .corner => return if (std.crypto.random.uintLessThan(u8, 2) == 0)
                Movement.down
            else
                Movement.right,
        }
    }

    pub fn person(self: *RandomFuck) person_i.Person {
        return person_i.Person.init(self, .{ 0, 255, 0 });
    }
};
