const std = @import("std");

const constants = @import("constants.zig");
const pix = @import("pix.zig");

pub const CellContent = enum {
    crosswalk,
    building,
    walkway,
    road,
};

pub const WalkwayAlign = enum {
    vertical,
    horizontal,
    corner,
};

pub const CrosswalkStatus = enum {
    green,
    red,
    yellow,
};

pub const CrosswalkStage = enum {
    yellow_red,
    red_green,
    red_yellow,
    green_red,
};

pub const MoveResult = enum {
    valid,
    invalid,
    winning,
};

const Cell = struct {
    cell_content: CellContent = CellContent.road,

    // metadata for walkway / crosswalk
    walkway_align: ?WalkwayAlign = null,

    // metadata for crosswalk
    crosswalk_status: ?CrosswalkStatus = null,
    intersection_leader: ?usize = null, // null if leader
    crosswalk_stage: ?CrosswalkStage = null,
    stage_time_left: ?u32 = null,
    // for non-leaders
    is_updown: ?bool = null,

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
                const horizontal_edge = if (y == offset_y - walkway_width or y == max_y - 1)
                    true
                else
                    false;

                const max_x = offset_x + block_size.width + walkway_width;
                for (offset_x - walkway_width..max_x) |x| {
                    if (arr[y * map_size.width + x].cell_content == CellContent.building) continue;

                    const vertical_edge = if (x == offset_x - walkway_width or x == max_x - 1)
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

    var y: i32 = -1;
    while (true) : (y += block_size.height + walkway_width * 2 + 1) {
        const oob_y = asnn: {
            if (y < 0) {
                break :asnn -1;
            } else if (y >= map_size.height) {
                break :asnn 1;
            } else {
                break :asnn 0;
            }
        };
        var x: i32 = -1;
        while (true) : (x += block_size.width + walkway_width * 2 + 1) {
            const oob_x = asnn: {
                if (x < 0) {
                    break :asnn -1;
                } else if (x >= map_size.width) {
                    break :asnn 1;
                } else {
                    break :asnn 0;
                }
            };

            if (oob_y == 0 or oob_x == 0) {
                var intersection_leader: ?*Cell = null;
                if (oob_y == -1) {
                    intersection_leader = &arr[(y + 1) * map_size.width + x];
                    arr[(y + 1) * map_size.width + x].walkway_align = WalkwayAlign.horizontal;
                } else if (oob_x == -1) {
                    intersection_leader = &arr[y * map_size.width + (x + 1)];
                    arr[y * map_size.width + (x + 1)].walkway_align = WalkwayAlign.vertical;
                } else if (oob_x == 1) {
                    intersection_leader = &arr[y * map_size.width + x - 1];
                    arr[y * map_size.width + x - 1].walkway_align = WalkwayAlign.vertical;
                } else if (oob_y == 1) {
                    intersection_leader = &arr[(y - 1) * map_size.width + x];
                    arr[(y - 1) * map_size.width + x].walkway_align = WalkwayAlign.horizontal;
                } else {
                    intersection_leader = &arr[(y - 1) * map_size.width + x];
                    const up: usize = (y - 1) * map_size.width + x;
                    const down: usize = (y + 1) * map_size.width + x;
                    const left: usize = y * map_size.width + x - 1;
                    const right: usize = y * map_size.width + x + 1;
                    // fill dependents
                    arr[down].is_updown = true;
                    arr[left].is_updown = false;
                    arr[right].is_updown = false;
                    arr[down].intersection_leader = up;
                    arr[left].intersection_leader = up;
                    arr[right].intersection_leader = up;
                    // fill alignment
                    arr[up].walkway_align = WalkwayAlign.horizontal;
                    arr[down].walkway_align = WalkwayAlign.horizontal;
                    arr[left].walkway_align = WalkwayAlign.vertical;
                    arr[right].walkway_align = WalkwayAlign.vertical;
                }
                intersection_leader.?.is_updown = true;
                // make it about to turn red next tick
                intersection_leader.?.crosswalk_stage = CrosswalkStage.yellow_red;
                intersection_leader.?.stage_time_left = 0;
            }

            if (x >= map_size.width) break;
        }

        if (y >= map_size.height) break;
    }

    break :asn arr;
};

pub fn checkValidMovementCell(x: i16, y: i16) MoveResult {
    if (x >= map_size.width or y >= map_size.height or
        x < 0 or y < 0)
    {
        return MoveResult.invalid;
    }

    const cell = game_map[
        @as(usize, @intCast(y)) *
            map_size.width +
            @as(usize, @intCast(x))
    ];
    var move_result = switch (cell.cell_content) {
        .crosswalk => if (cell.crosswalk_status.? != CrosswalkStatus.red)
            MoveResult.valid
        else
            MoveResult.invalid,
        .walkway => MoveResult.valid,
        .building, .road => MoveResult.invalid,
    };

    if (move_result == MoveResult.valid and
        x == map_size.width - 1 and
        y == map_size.height - 1)
    {
        move_result = MoveResult.winning;
    }

    return move_result;
}

pub fn updateCrosswalk() void {
    for (0..map_size.width * map_size.height) |i| {
        if (game_map[i].cell_content != CellContent.crosswalk) continue;

        var crosswalk_stage: ?CrosswalkStage = null;

        if (game_map[i].intersection_leader == null) {
            if (game_map[i].stage_time_left.? > 0) {
                game_map[i].stage_time_left.? -= 1;
                continue;
            }

            switch (game_map[i].crosswalk_stage.?) {
                CrosswalkStage.yellow_red => {
                    game_map[i].crosswalk_stage = CrosswalkStage.red_green;
                    game_map[i].stage_time_left =
                        std.crypto.random.intRangeAtMost(
                            u32,
                            constants.greed_tick_bound.min,
                            constants.greed_tick_bound.max,
                        );
                },
                CrosswalkStage.red_green => {
                    game_map[i].crosswalk_stage = CrosswalkStage.red_yellow;
                    game_map[i].stage_time_left =
                        std.crypto.random.intRangeAtMost(
                            u32,
                            constants.yellow_tick_bound.min,
                            constants.yellow_tick_bound.max,
                        );
                },
                CrosswalkStage.red_yellow => {
                    game_map[i].crosswalk_stage = CrosswalkStage.green_red;
                    game_map[i].stage_time_left =
                        std.crypto.random.intRangeAtMost(
                            u32,
                            constants.greed_tick_bound.min,
                            constants.greed_tick_bound.max,
                        );
                },
                CrosswalkStage.green_red => {
                    game_map[i].crosswalk_stage = CrosswalkStage.yellow_red;
                    game_map[i].stage_time_left =
                        std.crypto.random.intRangeAtMost(
                            u32,
                            constants.yellow_tick_bound.min,
                            constants.yellow_tick_bound.max,
                        );
                },
            }

            crosswalk_stage = game_map[i].crosswalk_stage.?;
        } else {
            crosswalk_stage = game_map[game_map[i].intersection_leader.?].crosswalk_stage.?;
        }

        switch (crosswalk_stage.?) {
            CrosswalkStage.green_red => {
                if (game_map[i].is_updown.?) {
                    game_map[i].crosswalk_status = CrosswalkStatus.green;
                } else {
                    game_map[i].crosswalk_status = CrosswalkStatus.red;
                }
            },
            CrosswalkStage.yellow_red => {
                if (game_map[i].is_updown.?) {
                    game_map[i].crosswalk_status = CrosswalkStatus.yellow;
                } else {
                    game_map[i].crosswalk_status = CrosswalkStatus.red;
                }
            },
            CrosswalkStage.red_green => {
                if (game_map[i].is_updown.?) {
                    game_map[i].crosswalk_status = CrosswalkStatus.red;
                } else {
                    game_map[i].crosswalk_status = CrosswalkStatus.green;
                }
            },
            CrosswalkStage.red_yellow => {
                if (game_map[i].is_updown.?) {
                    game_map[i].crosswalk_status = CrosswalkStatus.red;
                } else {
                    game_map[i].crosswalk_status = CrosswalkStatus.yellow;
                }
            },
        }

        continue;
    }
}

pub const GamePosition = struct {
    g_x: usize = map_size.width,
    g_y: usize = map_size.height,
    p_x: usize,
    p_y: usize,
    idx: usize,
    walkway_align: WalkwayAlign,
    cw_up: ?CrosswalkStatus = null,
    cw_right: ?CrosswalkStatus = null,
    cw_down: ?CrosswalkStatus = null,
    cw_left: ?CrosswalkStatus = null,
};

pub fn getGamePosition(p_x: usize, p_y: usize) GamePosition {
    const idx = map_size.width * p_y + p_x;
    var game_position = GamePosition{
        .p_x = p_x,
        .p_y = p_y,
        .idx = idx,
        .walkway_align = game_map[idx].walkway_align.?,
    };

    if (game_position.walkway_align != WalkwayAlign.corner) {
        return game_position;
    }

    if (p_x != 0 and
        game_map[idx - 1].cell_content == CellContent.crosswalk)
    {
        game_position.cw_left = game_map[idx - 1].crosswalk_status;
    } else if (p_x != map_size.width - 1 and
        game_map[idx + 1].cell_content == CellContent.crosswalk)
    {
        game_position.cw_right = game_map[idx + 1].crosswalk_status;
    }

    if (p_y != 0 and
        game_map[idx - map_size.width].cell_content == CellContent.crosswalk)
    {
        game_position.cw_up = game_map[idx - map_size.width].crosswalk_status;
    } else if (p_y != map_size.height - 1 and
        game_map[idx + map_size.width].cell_content == CellContent.crosswalk)
    {
        game_position.cw_down = game_map[idx + map_size.width].crosswalk_status;
    }

    return game_position;
}
