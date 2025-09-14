const std = @import("std");
const posix = std.posix;

const pix = @import("pix.zig");

pub const TermDims = struct {
    width: usize,
    height: usize,

    pub fn fromPixelDims(pixel_dims: pix.PixelDims) TermDims {
        return TermDims{
            .width = pixel_dims.width,
            .height = (pixel_dims.height + pixel_dims.height % 2) / 2,
        };
    }
};

pub fn readWinsize(tty_fd: posix.fd_t, winsize: *TermDims) void {
    var win_buf: posix.winsize = undefined;
    switch (posix.errno(
        posix.system.ioctl(
            tty_fd,
            posix.T.IOCGWINSZ,
            @intFromPtr(&win_buf),
        ),
    )) {
        .SUCCESS => {
            winsize.width = win_buf.col;
            winsize.height = win_buf.row;
        },
        else => unreachable,
    }
}
