pub const loop_duration_ns = 16_666_666;
pub const resize_timeout_ns = 500_000_000;
pub const game_tick_ns = 100_000_000;

pub const yellow_tick_bound = .{ .min = 2, .max = 4 };
pub const green_tick_bound = .{ .min = 8, .max = 12 };
pub const red_tick_bound = .{ .min = 8, .max = 12 };

pub const colors = struct {
    pub const crosswalk_red: [3]u8 = .{ 196, 116, 110 };
    pub const crosswalk_green: [3]u8 = .{ 138, 154, 123 };
    pub const crosswalk_yellow: [3]u8 = .{ 196, 178, 138 };
    pub const building: [3]u8 = .{ 101, 133, 148 };
    pub const walkway: [3]u8 = .{ 166, 166, 156 };
    pub const road: [3]u8 = .{ 40, 39, 39 };
    pub const player = .{ 215, 71, 75 };
};
