pub const loop_duration_nanosec = 16_666_666;
pub const resize_timeout_nanosec = 500_000_000;

pub const colors = struct {
    pub const crosswalk: [3]u8 = .{ 57, 56, 54 };
    pub const building: [3]u8 = .{ 101, 133, 148 };
    pub const walkway: [3]u8 = .{ 166, 166, 156 };
    pub const road: [3]u8 = .{ 40, 39, 39 };
};
