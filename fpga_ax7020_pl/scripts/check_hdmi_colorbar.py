#!/usr/bin/env python3
"""Static checks for the AX7020 HDMI color-bar bring-up path."""

from __future__ import annotations

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read(path: str) -> str:
    return (ROOT / path).read_text(encoding="utf-8")


def require_file(path: str) -> None:
    if not (ROOT / path).exists():
        raise AssertionError(f"missing required file: {path}")


def require_text(path: str, needles: list[str]) -> None:
    text = read(path)
    for needle in needles:
        if needle not in text:
            raise AssertionError(f"{path} missing text: {needle}")


def main() -> int:
    for path in [
        "rtl/video_clock_gen.v",
        "rtl/video_timing_640x480.v",
        "rtl/color_bar.v",
        "rtl/square_frame_sync.v",
        "rtl/square_renderer.v",
        "rtl/tile_write_cdc.v",
        "rtl/tile_renderer.v",
        "rtl/tmds_encoder.v",
        "rtl/tmds_serializer.v",
        "tb/video_colorbar_tb.v",
        "tb/square_frame_sync_tb.v",
        "tb/video_square_tb.v",
        "tb/tile_write_cdc_tb.v",
        "tb/tile_renderer_tb.v",
        "tb/snake_food_render_tb.v",
    ]:
        require_file(path)

    require_text("rtl/fpga_top.v", ["video_clock_gen", "tile_write_cdc", "hdmi_square_demo", "display_square_x", "display_tile_we", "assign hdmi_oen = 1'b0"])
    require_text("rtl/video_clock_gen.v", ["MMCME2_BASE", "CLKOUT0_DIVIDE_F(30.0)", "CLKOUT1_DIVIDE(6)"])
    require_text("rtl/video_timing_640x480.v", ["H_VISIBLE", "640", "H_TOTAL", "800", "V_VISIBLE", "480", "V_TOTAL", "525"])
    require_text("rtl/color_bar.v", ["10'd80", "8'hff", "8'h00"])
    require_text("rtl/square_frame_sync.v", ["frame_start", "square_x_latched", "square_y_latched", "square_rgb_latched"])
    require_text("rtl/square_renderer.v", ["SQUARE_SIZE = 32", "square_visible", "square_x", "square_y", "square_rgb", "hit"])
    require_text("rtl/tile_write_cdc.v", ["cpu_busy", "pixel_we", "cpu_req_toggle", "pixel_ack_toggle"])
    require_text("rtl/tile_renderer.v", ["TILE_WIDTH = 12", "TILE_HEIGHT = 16", "X_OFFSET = 80", "TILE_COLS = 40", "TILE_ROWS = 30", "tile_mem", "tile_value", "4'd5", "8'hcc"])
    require_text("rtl/hdmi_square_demo.v", ["tile_renderer", "square_frame_sync", "frame_start", "square_renderer", "square_hit", "tmds_encoder", "tmds_serializer"])
    require_text("rtl/tmds_encoder.v", ["module tmds_encoder", "10'b1101010100", "running_disparity"])
    require_text("rtl/tmds_serializer.v", ["OSERDESE2", "OBUFDS", "DATA_WIDTH(10)"])
    require_text("scripts/create_vivado_project.tcl", ["video_clock_gen.v", "video_timing_640x480.v", "color_bar.v", "square_frame_sync.v", "square_renderer.v", "tile_write_cdc.v", "tile_renderer.v", "hdmi_square_demo.v", "tmds_encoder.v", "tmds_serializer.v"])
    require_text("tb/video_colorbar_tb.v", ["video_timing_640x480", "color_bar", "tmds_encoder", "PASS video_colorbar_tb"])
    require_text("tb/square_frame_sync_tb.v", ["square_frame_sync", "PASS square_frame_sync_tb"])
    require_text("tb/video_square_tb.v", ["square_renderer", "PASS video_square_tb"])
    require_text("tb/tile_write_cdc_tb.v", ["tile_write_cdc", "PASS tile_write_cdc_tb"])
    require_text("tb/tile_renderer_tb.v", ["tile_renderer", "PASS tile_renderer_tb"])
    require_text("tb/snake_food_render_tb.v", ["tile_write_cdc", "tile_renderer", "PASS snake_food_render_tb"])

    print("PASS HDMI color-bar checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
