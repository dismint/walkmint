const std = @import("std");

const constants = @import("constants.zig");
const game = @import("game.zig");
const term = @import("term.zig");

pub const PixelDims = struct {
    width: u16,
    height: u16,

    pub fn fromTermDims(term_dims: term.TermDims) PixelDims {
        return PixelDims{
            .width = term_dims.width,
            .height = term_dims.height * 2,
        };
    }
};

const stdout = std.io.getStdOut().writer();

pub var winsize: PixelDims = undefined;
pub var offset: PixelDims = undefined;

pub fn printStrAt(col: u16, row: u16, print_string: []const u8) !void {
    try stdout.print("\x1b[{};{}H{s}", .{ row, col, print_string });
}

pub fn init(
    current_winsize: PixelDims,
) !void {
    winsize = current_winsize;
    offset = PixelDims{
        .width = (current_winsize.width - game.map_size.width) / 2,
        .height = (current_winsize.height - game.map_size.height) / 2,
    };
}

pub fn displayGameMap() !void {
    try stdout.print("len: {}", .{game.game_map.len});
    for (game.game_map, 0..) |_, i| {
        try printStrAt(@intCast(i), @intCast(i), "X");
    }
}

pub fn printColorStrAt(col: u16, row: u16, print_string: []const u8, rgb: [3]u8) !void {
    try stdout.print(
        "\x1b[{};{}H\x1b[38;2;{};{};{}m{s}\x1b[0m",
        .{ row, col, rgb[0], rgb[1], rgb[2], print_string },
    );
}

pub fn printMultiStrAt(col: u16, row: u16, print_string: [][]const u8) !void {
    for (0.., print_string) |i, part| {
        try printStrAt(col, row + @as(u16, @intCast(i)), part);
    }
}

pub fn maxRowLen(item: [][]const u8) !u16 {
    var max_uni_len: u16 = 0;
    for (item) |row| {
        const uni_len = try std.unicode.calcUtf16LeLen(row);
        max_uni_len = @max(max_uni_len, @as(u16, @intCast(uni_len)));
    }
    return max_uni_len;
}

pub fn center(content: u16, container: u16) u16 {
    return container / 2 - (content + 1) / 2;
}
