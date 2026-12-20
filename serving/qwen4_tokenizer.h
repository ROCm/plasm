/*
 * serving/qwen4_tokenizer.h - GGUF vocabulary + Qwen4 byte-level BPE encoder for the native OpenAI-compatible front.
 *
 * A C port of the encoder in arch/gfx1201/engines/qwen4/tokenizer_qwen4.asm and arch/gfx1201/tests/tok/tokref.py
 * (llama.cpp v1.1.1 for tokenizer.ggml.pre "qwen4"): unicode_cpts_from_utf8, unicode_regex_split_custom_qwen35
 * (codepoint classes from serving/qwen4_ucls.h, mirrored from the asm table), and llm_tokenizer_bpe_session with
 * ignore_merges. parse_special = 1 runs tokenizer_st_partition first (control / user-defined / unknown token
 * texts become their ids, longest first), as llama-server does for a rendered chat template.
 */
#ifndef PLASM_QWEN4_TOKENIZER_H
#define PLASM_QWEN4_TOKENIZER_H

#include <stddef.h>
#include <stdint.h>

#include "tool_call.h"

typedef struct {
    int32_t *v;
    size_t n, cap;
} PlasmIds;

void plasm_ids_push(PlasmIds *ids, int32_t id);
void plasm_ids_free(PlasmIds *ids);

typedef struct PlasmVocab PlasmVocab;

/* path: a .gguf file (shard 1 of a split model) or a directory holding one (searched one level deep). */
PlasmVocab *plasm_vocab_load(const char *path, char *err, size_t errn);
void plasm_vocab_free(PlasmVocab *v);
const char *plasm_vocab_path(const PlasmVocab *v);
uint32_t plasm_vocab_size(const PlasmVocab *v);
int32_t plasm_vocab_eos(const PlasmVocab *v); /* tokenizer.ggml.eos_token_id or -1 */
int plasm_vocab_type(const PlasmVocab *v, int32_t id);
/* Output text of a token: byte-level BPE decoded for NORMAL / USER_DEFINED / BYTE, empty for CONTROL,
 * UNKNOWN and UNUSED (llama-server with special = false). */
const uint8_t *plasm_vocab_piece(const PlasmVocab *v, int32_t id, size_t *len);
/* id of the token whose stored text is exactly s[0..n), or -1 */
int32_t plasm_vocab_lookup(const PlasmVocab *v, const char *s, size_t n);
/* control token id of plasm_ctl_text[ctl], or -1 */
int32_t plasm_vocab_ctl(const PlasmVocab *v, int ctl);

void plasm_vocab_encode(const PlasmVocab *v, const uint8_t *text, size_t n, int parse_special, PlasmIds *out);
/* CONTROL segments -> their ids; TEMPLATE text -> parse_special; DATA text -> plain text. Adjacent text is
 * tokenized as one fragment, as llama.cpp does with the whole rendered string. 0, or -1 with err set. */
int plasm_vocab_encode_prompt(const PlasmVocab *v, const PlasmPrompt *p, PlasmIds *out, char *err, size_t errn);

#endif
