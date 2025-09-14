pub const loop_duration_nanosec = 16_666_666;
pub const resize_timeout_nanosec = 500_000_000;

pub const colors = struct {
    pub const crosswalk: [3]u8 = .{ 200, 200, 200 };
    pub const building: [3]u8 = .{ 100, 100, 100 };
    pub const walkway: [3]u8 = .{ 50, 50, 50 };
    pub const road: [3]u8 = .{ 20, 20, 20 };
};
