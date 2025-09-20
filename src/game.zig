const constants = @import("constants.zig");
const pix = @import("pix.zig");

const CellContent = enum {
    crosswalk,
    building,
    walkway,
    road,
};

const WalkwayAlign = enum {
    vertical,
    horizontal,
    corner,
};

const CrosswalkStatus = enum {
    red,
    green,
    yellow,
};

const Cell = struct {
    cell_content: CellContent = CellContent.road,

    // metadata for walkway
    walkway_align: ?WalkwayAlign = null,

    //metadata for crosswalk
    crosswalk_status: ?CrosswalkStatus = null,

    pub fn getColor(self: Cell) [3]u8 {
        return switch (self.cell_content) {
            .crosswalk => val: {
                break :val switch (self.crosswalk_status.?) {
                    .red => constants.colors.crosswalk_red,
                    .green => constants.colors.crosswalk_green,
                    .yellow => constants.colors.crosswalk_yellow,
                };
            },
            .building => constants.colors.building,
            .walkway => constants.colors.walkway,
            .road => constants.colors.road,
        };
    }
};

const block_size = pix.PixelDims{
    .width = 4,
    .height = 6,
};
pub const num_blocks_wide = 8;
pub const num_blocks_high = 6;
pub const walkway_width = 1;
pub const road_width = 1;
pub const padding = walkway_width * 2 + road_width;

fn getMapSize() pix.PixelDims {
    const width = (block_size.width + padding) * num_blocks_wide - 1;
    const height = (block_size.height + padding) * num_blocks_high - 1;

    return .{
        .width = width,
        .height = height,
    };
}

pub const map_size = getMapSize();

pub var game_map: [map_size.width * map_size.height]Cell = asn: {
    @setEvalBranchQuota(map_size.width * map_size.height * 10);

    var arr: [map_size.width * map_size.height]Cell = [_]Cell{.{}} ** (map_size.width * map_size.height);
    var offset_y: u16 = walkway_width;
    while (offset_y < map_size.height) : (offset_y += block_size.height + padding) {
        var offset_x: u16 = walkway_width;
        while (offset_x < map_size.width) : (offset_x += block_size.width + padding) {
            // fill buildings
            for (offset_y..offset_y + block_size.height) |y| {
                for (offset_x..offset_x + block_size.width) |x| {
                    arr[y * map_size.width + x] = .{
                        .cell_content = CellContent.building,
                    };
                }
            }

            // fill walkways
            const max_y = offset_y + block_size.height + walkway_width;
            for (offset_y - walkway_width..max_y) |y| {
                const vertical_edge = if (y == offset_y - walkway_width or y == max_y - 1)
                    true
                else
                    false;

                const max_x = offset_x + block_size.width + walkway_width;
                for (offset_x - walkway_width..max_x) |x| {
                    if (arr[y * map_size.width + x].cell_content == CellContent.building) continue;

                    const horizontal_edge = if (x == offset_x - walkway_width or x == max_x - 1)
                        true
                    else
                        false;

                    arr[y * map_size.width + x] = .{
                        .walkway_align = if (horizontal_edge and vertical_edge)
                            WalkwayAlign.corner
                        else if (horizontal_edge)
                            WalkwayAlign.horizontal
                        else
                            WalkwayAlign.vertical,
                        .cell_content = CellContent.walkway,
                    };
                }
            }

            // fill crosswalks
            if (offset_y + block_size.height + padding < map_size.height) {
                const left_crosswalk =
                    (offset_y + block_size.height + walkway_width) *
                    map_size.width +
                    offset_x - 1;
                arr[left_crosswalk] = .{
                    .crosswalk_status = CrosswalkStatus.red,
                    .cell_content = CellContent.crosswalk,
                };
                arr[left_crosswalk + block_size.width + walkway_width] = .{
                    .crosswalk_status = CrosswalkStatus.red,
                    .cell_content = CellContent.crosswalk,
                };
            }
            if (offset_x + block_size.width + padding < map_size.width) {
                const top_crosswalk =
                    (offset_y - 1) * map_size.width +
                    offset_x +
                    block_size.width +
                    walkway_width;
                arr[top_crosswalk] = .{
                    .crosswalk_status = CrosswalkStatus.red,
                    .cell_content = CellContent.crosswalk,
                };
                arr[top_crosswalk + (block_size.height + walkway_width) * map_size.width] = .{
                    .crosswalk_status = CrosswalkStatus.red,
                    .cell_content = CellContent.crosswalk,
                };
            }
        }
    }
    break :asn arr;
};

pub fn checkValidMovementCell(x: i16, y: i16) bool {
    if (x >= map_size.width or y >= map_size.height or
        x < 0 or y < 0)
    {
        return false;
    }

    const cell = game_map[
        @as(usize, @intCast(y)) *
            map_size.width +
            @as(usize, @intCast(x))
    ];
    return switch (cell.cell_content) {
        .crosswalk, .walkway => true,
        .building, .road => false,
    };
}

pub fn updateCrosswalk() void {
    for (0..map_size.width * map_size.height) |i| {
        if (game_map[i].cell_content != CellContent.crosswalk) continue;

        const status = game_map[i].crosswalk_status orelse continue;
        game_map[i].crosswalk_status = switch (status) {
            .red => CrosswalkStatus.green,
            .green => CrosswalkStatus.yellow,
            .yellow => CrosswalkStatus.red,
        };
    }
}
