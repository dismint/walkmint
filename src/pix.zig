const std = @import("std");

const constants = @import("constants.zig");
const game = @import("game.zig");
const person = @import("person.zig");
const term = @import("term.zig");

pub const PixelDims = struct {
    width: usize,
    height: usize,

    pub fn fromTermDims(term_dims: term.TermDims) PixelDims {
        return PixelDims{
            .width = term_dims.width,
            .height = term_dims.height * 2,
        };
    }
};

const stdout = std.io.getStdOut().writer();

pub var winsize: PixelDims = undefined;
pub var offset: term.TermDims = undefined;

pub fn printStrAt(col: usize, row: usize, print_string: []const u8) !void {
    try stdout.print("\x1b[{};{}H{s}", .{ row, col, print_string });
}

pub fn init(
    current_winsize: PixelDims,
) !void {
    winsize = current_winsize;
    offset = term.TermDims{
        .width = (current_winsize.width - game.map_size.width) / 2,
        .height = (current_winsize.height - game.map_size.height) / 4,
    };
}

pub fn printFgBgStrAt(col: usize, row: usize, print_string: []const u8, fg: [3]u8, bg: [3]u8) !void {
    try stdout.print(
        "\x1b[{};{}H\x1b[38;2;{};{};{}m\x1b[48;2;{};{};{}m{s}\x1b[0m",
        .{
            row,
            col,
            fg[0],
            fg[1],
            fg[2],
            bg[0],
            bg[1],
            bg[2],
            print_string,
        },
    );
}

pub fn printFgStrAt(col: usize, row: usize, print_string: []const u8, fg: [3]u8) !void {
    try stdout.print(
        "\x1b[{};{}H\x1b[38;2;{};{};{}m{s}\x1b[0m",
        .{
            row,
            col,
            fg[0],
            fg[1],
            fg[2],
            print_string,
        },
    );
}

pub fn display() !void {
    var y: usize = 0;
    while (y < game.map_size.height) : (y += 2) {
        var x: usize = 0;
        while (x < game.map_size.width) : (x += 1) {
            var top_color = game.game_map[y * game.map_size.width + x].getColor();
            var bot_color = asn: {
                if (y + 1 < game.map_size.height) {
                    break :asn game.game_map[(y + 1) * game.map_size.width + x].getColor();
                } else {
                    break :asn null;
                }
            };

            if (person.person.x == x) {
                if (person.person.y == y) {
                    top_color = constants.colors.player;
                } else if (person.person.y == y + 1) {
                    bot_color = constants.colors.player;
                }
            }

            if (bot_color == null) {
                try printFgStrAt(
                    offset.width + x,
                    offset.height + (y / 2),
                    "▀",
                    top_color,
                );
            } else {
                try printFgBgStrAt(
                    offset.width + x,
                    offset.height + (y / 2),
                    "▀",
                    top_color,
                    bot_color.?,
                );
            }
        }
    }
}
