const std = @import("std");

const game = @import("../game.zig");
const pix = @import("../pix.zig");

pub const Movement = enum {
    right,
    left,
    up,
    down,
    stay,
};

pub const Person = struct {
    x: i16 = 0,
    y: i16 = 0,
    cycle_ticks: u32 = 0,
    last_cycle_ticks: u32 = 0,
    completed_ticks: u32 = 0,
    completed_count: u32 = 0,

    ptr: *anyopaque,
    moveFn: *const fn (ptr: *anyopaque, game_position: game.GamePosition) Movement,
    destroyInnerFn: *const fn (ptr: *anyopaque, allocator: std.mem.Allocator) void,
    color: [3]u8,

    pub fn init(ptr: anytype, color: [3]u8) Person {
        const T = @TypeOf(ptr);
        const ptr_info = @typeInfo(T);

        const gen = struct {
            pub fn move(pointer: *anyopaque, game_position: game.GamePosition) Movement {
                const self: T = @ptrCast(@alignCast(pointer));
                return ptr_info.pointer.child.move(self, game_position);
            }
            pub fn destroyInner(pointer: *anyopaque, allocator: std.mem.Allocator) void {
                const self: T = @ptrCast(@alignCast(pointer));
                allocator.destroy(self);
            }
        };

        return .{
            .ptr = ptr,
            .moveFn = gen.move,
            .destroyInnerFn = gen.destroyInner,
            .color = color,
        };
    }

    pub fn move(self: *Person, game_position: game.GamePosition) Movement {
        return self.moveFn(self, game_position);
    }
    pub fn destroyInner(self: *Person, allocator: std.mem.Allocator) void {
        self.destroyInnerFn(self.ptr, allocator);
    }

    pub fn tick(self: *Person) void {
        self.cycle_ticks += 1;
        const movement = self.move(game.getGamePosition(
            @as(usize, @intCast(self.x)),
            @as(usize, @intCast(self.y)),
        ));

        if (movement == Movement.stay) return;

        var new_x, var new_y = .{ self.x, self.y };
        switch (movement) {
            .right => new_x += 1,
            .left => new_x -= 1,
            .up => new_y -= 1,
            .down => new_y += 1,
            else => unreachable,
        }

        const move_status = game.checkValidMovementCell(new_x, new_y);
        if (move_status == game.MoveResult.invalid) return;

        self.x = new_x;
        self.y = new_y;

        if (move_status == game.MoveResult.winning) {
            self.x = 0;
            self.y = 0;
            self.completed_ticks += self.cycle_ticks;
            self.last_cycle_ticks = self.cycle_ticks;
            self.completed_count += 1;
            self.cycle_ticks = 0;
        }
    }

    pub fn getAverageTicks(self: *Person) f32 {
        if (self.completed_count == 0) return 0;
        return @as(f32, @floatFromInt(self.completed_ticks)) /
            @as(f32, @floatFromInt(self.completed_count));
    }

    pub fn getAverageWait(self: *Person) f32 {
        if (self.completed_count == 0) return 0;
        const mandatory = game.map_size.width + game.map_size.height - 2;
        return @as(f32, @floatFromInt(self.completed_ticks)) /
            @as(f32, @floatFromInt(self.completed_count)) -
            @as(f32, @floatFromInt(mandatory));
    }
};
