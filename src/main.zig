const std = @import("std");
const linux = std.os.linux;
const posix = std.posix;

const constants = @import("constants.zig");
const game = @import("game.zig");
const persons = @import("persons.zig");
const pix = @import("pix.zig");
const term = @import("term.zig");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer {
        _ = gpa.detectLeaks();
        _ = gpa.deinit();
    }
    const allocator = gpa.allocator();

    // init
    try persons.initPersons(allocator);
    defer {
        for (persons.persons) |*person| {
            person.destroyInner(allocator);
        }
        allocator.free(persons.persons);
    }

    for (std.os.argv) |arg| {
        std.debug.print("{} {}", .{ std.mem.len(arg), 6 });
        if (std.mem.eql(u8, arg[0..std.mem.len(arg)], "target")) {
            std.debug.print("  {s} supity\n", .{arg});
        } else {
            std.debug.print("  {s} OHYEAH\n", .{arg});
        }
    }
    if (true) {
        return;
    }

    const simulate = true;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.fs.File.stdout().writer(&stdout_buffer);
    const stdout = &stdout_writer.interface;

    const tty_file = try std.fs.openFileAbsolute("/dev/tty", .{});
    defer tty_file.close();
    const tty_fd = tty_file.handle;

    var old_settings: linux.termios = undefined;
    _ = linux.tcgetattr(tty_fd, &old_settings);
    var new_settings: linux.termios = old_settings;
    new_settings.lflag.IEXTEN = false;
    new_settings.lflag.ICANON = false;
    new_settings.lflag.ISIG = false;
    new_settings.lflag.ECHO = false;
    new_settings.iflag.BRKINT = false;
    new_settings.iflag.ISTRIP = false;
    new_settings.iflag.ICRNL = false;
    new_settings.iflag.INPCK = false;
    new_settings.iflag.IXON = false;
    new_settings.oflag.OPOST = false;
    new_settings.cc[@intFromEnum(linux.V.TIME)] = 0;
    new_settings.cc[@intFromEnum(linux.V.MIN)] = 1;

    // non blocking reads
    const flags = linux.fcntl(tty_fd, std.c.F.GETFL, 0);
    _ = linux.fcntl(tty_fd, std.c.F.SETFL, flags | std.c.SOCK.NONBLOCK);

    _ = linux.tcsetattr(tty_fd, linux.TCSA.NOW, &new_settings);
    defer _ = linux.tcsetattr(tty_fd, linux.TCSA.NOW, &old_settings);

    // enable alternate buffer, hide cursor, save cursor, save screen, KKP
    try stdout.writeAll("\x1b[?1049h\x1b[?25l\x1b[s\x1b[?47h\x1b[>10u");
    defer stdout.writeAll("\x1b[<u\x1b[?1049l\x1b[?25h\x1b[u\x1b[?47l") catch {};

    // variables for input
    var buf: [40]u8 = undefined;

    // screen size and drawing variables
    var read_winsize: term.TermDims = undefined;
    var winsize: ?term.TermDims = null;

    // timeout trackers
    var last_resize = std.time.nanoTimestamp();
    var last_game_tick = std.time.nanoTimestamp();

    main_loop: while (true) {
        if (simulate) {
            std.Thread.sleep(constants.loop_duration_ns);
        }
        const now_ns = std.time.nanoTimestamp();

        if (winsize == null or now_ns - last_resize > constants.resize_timeout_ns) {
            term.readWinsize(tty_fd, &read_winsize);
            if (winsize == null or !std.meta.eql(winsize.?, read_winsize)) {
                winsize = read_winsize;

                // clear screen
                try stdout.writeAll("\x1b[2J");

                // window is too small to do anything

                const winsize_pix = pix.PixelDims.fromTermDims(winsize.?);
                if (winsize_pix.width < game.map_size.width or
                    winsize_pix.height < game.map_size.height)
                {
                    continue :main_loop;
                }

                try pix.init(winsize_pix);
            }

            last_resize = now_ns;
        }

        if (!simulate or now_ns - last_game_tick > constants.game_tick_ns) {
            //  SECTION: update game state
            game.updateCrosswalk();

            //  SECTION: player movement
            for (persons.persons, 0..) |*person, i| {
                if (person.completed_count == 1000) continue;
                person.tick();
                try pix.clearRow(i + 2);
                try pix.moveCursor(0, i + 2);
                try pix.stdout.print("{s} {d:.2} {d:.2} {}", .{
                    @typeName(@TypeOf(person.ptr)),
                    person.getAverageTicks(),
                    person.getAverageWait(),
                    person.last_cycle_ticks,
                });
            }

            //  SECTION: render
            if (simulate) {
                try pix.display();
            }

            last_game_tick = now_ns;
        }

        const read_n = posix.read(tty_fd, &buf) catch |err| skip_read: {
            if (err == posix.ReadError.WouldBlock) {
                break :skip_read 0;
            } else {
                unreachable;
            }
        };

        if (read_n <= 0) continue;

        const key_seq = buf[0..@intCast(read_n)];
        for (key_seq) |bit| {
            if (bit == 113) {
                break :main_loop;
            }
        }
    }
}
