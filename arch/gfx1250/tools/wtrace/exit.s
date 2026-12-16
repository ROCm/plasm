s_sendmsg_rtn_b64 s[98:99], sendmsg(MSG_RTN_GET_REALTIME)
s_wait_kmcnt 0
s_or_b32 s0, s100, s101
s_cbranch_scc0 .done
s_lshr_b32 s1, s104, 5
s_cmp_lt_u32 s1, s102
s_cbranch_scc0 .done
s_mul_i32 s2, ttmp9, s102
s_add_u32 s2, s2, s1
s_cmp_lt_u32 s2, s103
s_cbranch_scc0 .done
s_lshl_b32 s2, s2, 4
s_wait_loadcnt 0
s_wait_dscnt 0
s_mov_b32 exec_lo, 1
v_mov_b32_e32 v0, s96
v_mov_b32_e32 v1, s97
v_mov_b32_e32 v2, s98
v_mov_b32_e32 v3, s99
v_mov_b32_e32 v4, s2
global_store_b128 v4, v[0:3], s[100:101] scope:SCOPE_SYS
.done:
s_endpgm
