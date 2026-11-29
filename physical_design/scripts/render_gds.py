#!/usr/bin/env python3
"""
render_gds.py : render the final GDS to a PNG with KLayout (no GUI needed)

Usage (from the repository root):
    klayout -zz -r physical_design/scripts/render_gds.py \
            -rd gds=physical_design/gds/alu_top.gds \
            -rd out=docs/images/layout_klayout.png \
            [-rd lyp=<path to sky130A.lyp>] [-rd width=2000]

If no .lyp layer-properties file is given, KLayout uses its default colours.
The sky130 one lives at $PDK_ROOT/sky130A/libs.tech/klayout/tech/sky130A.lyp.
"""
import pya

gds_path = globals().get("gds", "physical_design/gds/alu_top.gds")
out_path = globals().get("out", "docs/images/layout_klayout.png")
lyp_path = globals().get("lyp", "")
width = int(globals().get("width", "2000"))

view = pya.LayoutView()
view.load_layout(gds_path, True)
if lyp_path:
    view.load_layer_props(lyp_path)
view.set_config("background-color", "#000000")
view.set_config("grid-visible", "false")
view.set_config("text-visible", "false")
view.max_hier()
view.zoom_fit()

bbox = view.active_cellview().cell.dbbox()
height = max(1, int(width * bbox.height() / bbox.width()))
view.save_image(out_path, width, height)
print(f"wrote {out_path} ({width}x{height})")
