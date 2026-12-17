"""Compile the Ergo router top-k (a workgroup a block of RB rows) and the expert-tile bucketing (one
workgroup) for gfx1250."""

import paths  # sets sys.path for compile_util
from compile_util import F32, Ptr, compile_kernel, print_summary
from route import _ergo_bucket, _ergo_topk

BUILD = paths.BUILD
RB = 16  # rows a top-k workgroup (4 warps: 4 rows a warp)
MAX_TILES = 256
MAX_BLOCKS = 64  # S <= 1024


def topk_args(warps=4):
    return {
        "Logits": Ptr("fp32"),
        "Bias": Ptr("fp32"),
        "TopkId": Ptr("i32"),
        "TopkW": Ptr("fp32"),
        "Rank": Ptr("i32"),
        "Hist": Ptr("i32"),
        "S": 448,
        "my_rank": 0,
        "scale": F32(2.8284271247461903),
        "E": 256,
        "TOPK": 8,
        "N_LOCAL": 64,
        "RB": RB,
        "num_warps": warps,
    }, warps


def bucket_args(block_m, warps=16):
    return {
        "TopkId": Ptr("i32"),
        "Rank": Ptr("i32"),
        "Hist": Ptr("i32"),
        "Off": Ptr("i32"),
        "TokSlot": Ptr("i32"),
        "TileE": Ptr("i32"),
        "TileTok": Ptr("i32"),
        "Meta": Ptr("i32"),
        "S": 448,
        "my_rank": 0,
        "TOPK": 8,
        "N_LOCAL": 64,
        "RB": RB,
        "BLOCK_M": block_m,
        "MAX_TILES": MAX_TILES,
        "MAX_BLOCKS": MAX_BLOCKS,
        "num_warps": warps,
    }, warps


def fused_args(tile_m, warps=4, split=8, nb=4):
    return {
        "X": Ptr("bf16"),
        "W": Ptr("bf16"),
        "Bias": Ptr("fp32"),
        "TopkId": Ptr("i32"),
        "TopkW": Ptr("fp32"),
        "Rank": Ptr("i32"),
        "Hist": Ptr("i32"),
        "Off": Ptr("i32"),
        "TokSlot": Ptr("i32"),
        "TileE": Ptr("i32"),
        "TileTok": Ptr("i32"),
        "Meta": Ptr("i32"),
        "Logits": Ptr("fp32"),
        "Part": Ptr("fp32"),
        "Cnt": Ptr("i32"),
        "M": 448,
        "my_rank": 0,
        "scale": F32(2.8284271247461903),
        "N": 256,
        "K": 8192,
        "TOPK": 8,
        "N_LOCAL": 64,
        "TILE_M": tile_m,
        "MAX_TILES": MAX_TILES,
        "MAX_BLOCKS": MAX_BLOCKS,
        "BLOCK_M": 64,
        "BLOCK_N": 64,
        "BLOCK_K": 64,
        "NUM_BUFFERS": nb,
        "SPLIT_K": split,
        "GROUP_XCD": 1,
        "num_warps": warps,
        "WARP_N_BITS": 1,
    }, warps


if __name__ == "__main__":
    jobs = {"ergo_route_topk": (_ergo_topk, *topk_args())}
    # ergo_router_fused (route_fused.py, one launch for logits + top-k + bucketing) is correct but slower: the
    # last-arriver handoffs serialize the top-k (7 units of 4 warps instead of 28) and the bucketing (1 unit of 4
    # warps instead of 16): MI455X 2026-12-17, S = 448: 54 us (16 x 256 tiles) / 132 us (64 x 64 tiles) against
    # 24 us for the three launches. Kept out of the build; see DESIGN.md (fusion).
    for bm in (16, 32):
        jobs[f"ergo_route_bucket_m{bm}"] = (_ergo_bucket, *bucket_args(bm))
    for tag, (fn, a, w) in jobs.items():
        try:
            _, s = compile_kernel(fn, a, num_warps=w, out_dir=BUILD, tag=tag)
            print_summary(s)
            print(f"    shared={s['shared']}")
        except Exception as ex:  # noqa: BLE001
            e = ex
            while e.__cause__ is not None or e.__context__ is not None:
                e = e.__cause__ or e.__context__
            print(f"== {tag}: FAILED {type(ex).__name__}: {str(ex)[:1500]} || root: {str(e)[:800]}")
