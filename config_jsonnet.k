namespace config_jsonnet;

import std;
import .internal.config_jsonnet_core;

struct Binding {
    name: u8[..31] = "",
    val:  i64      = 0,
}

struct EvalResult {
    locals:      Binding[16] = [Binding { .. }; 16],
    local_count: i64         = 0,
    fields:      Binding[16] = [Binding { .. }; 16],
    field_count: i64         = 0,
}

inline fn jsonnet_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 {
        return "ok";
    }
    if rc == 1 {
        return "syntax_error";
    }
    if rc == 2 {
        return "undefined_variable";
    }
    if rc == 3 {
        return "missing_object_braces";
    }
    return "capacity_exceeded";
}

inline fn lookup_local(res: EvalResult&, name: const u8[:]) -> i64 {
    for i in res.local_count {
        if res.locals[(i) & 15].name[..] == name {
            return i;
        }
    }
    return -1;
}

inline fn get_local(res: EvalResult&, name: const u8[:]) -> i64, bool {
    let idx = lookup_local(res, name);
    if idx < 0 {
        return 0, false;
    }
    return res.locals[(idx) & 15].val, true;
}

inline fn get_field(res: EvalResult&, name: const u8[:]) -> i64, bool {
    for i in res.field_count {
        if res.fields[(i) & 15].name[..] == name {
            return res.fields[(i) & 15].val, true;
        }
    }
    return 0, false;
}

inline fn has_field(res: EvalResult&, name: const u8[:]) -> bool {
    for i in res.field_count {
        if res.fields[(i) & 15].name[..] == name {
            return true;
        }
    }
    return false;
}

inline fn get_field_or(res: EvalResult&, name: const u8[:], fallback: i64) -> i64 {
    for i in res.field_count {
        if res.fields[(i) & 15].name[..] == name {
            return res.fields[(i) & 15].val;
        }
    }
    return fallback;
}

inline fn eval_atom(res: EvalResult&, tok: const u8[:]) -> i64, i64 {
    let t = config_jsonnet_core::trim_slice(tok);
    if t.len == 0 {
        return 0, 1;
    }
    let num, is_num = config_jsonnet_core::parse_i64_strict(t);
    if is_num {
        return num, 0;
    }
    let var_idx = lookup_local(res, t);
    if var_idx < 0 {
        return 0, 2;
    }
    return res.locals[(var_idx) & 15].val, 0;
}

inline fn eval_expr(res: EvalResult&, expr: const u8[:]) -> i64, i64 {
    let e = config_jsonnet_core::trim_slice(expr);
    let op_pos, op = config_jsonnet_core::find_op(e);
    if op_pos < 0 {
        return eval_atom(res, e);
    }
    let lv, rc1 = eval_atom(res, e[..op_pos]);
    if rc1 != 0 {
        return 0, rc1;
    }
    let rv, rc2 = eval_atom(res, e[op_pos + 1..]);
    if rc2 != 0 {
        return 0, rc2;
    }
    if op == 43 {
        return lv + rv, 0;
    }
    if op == 45 {
        return lv - rv, 0;
    }
    return lv * rv, 0;
}

fn evaluate_template(out: EvalResult&, src: const u8[:]) -> i64 {
    var next = EvalResult { .. };
    var rest = config_jsonnet_core::trim_slice(src);
    while starts_with(rest, "local ") {
        let stmt, after, ok = split_once(rest[6..], ';');
        if !ok {
            return 1;
        }
        let k_raw, v_raw, ok_eq = split_once(stmt, '=');
        if !ok_eq {
            return 1;
        }
        let k = config_jsonnet_core::trim_slice(k_raw);
        if k.len == 0 || k.len > 31 || next.local_count >= 16 {
            return 4;
        }
        let val, rc = eval_expr(next, v_raw);
        if rc != 0 {
            return rc;
        }
        next.locals[(next.local_count) & 15] = Binding { name: k, val: val };
        next.local_count += 1;
        rest = config_jsonnet_core::trim_slice(after);
    }
    if rest.len < 2 || rest[0] != 123 || rest[rest.len - 1] != 125 {
        return 3;
    }
    let body = config_jsonnet_core::trim_slice(rest[1..rest.len - 1]);
    if body.len > 0 {
        for item in split(body, ',') {
            let trimmed = config_jsonnet_core::trim_slice(item);
            if trimmed.len == 0 {
                continue;
            }
            let fk_raw, fv_raw, ok_c = split_once(trimmed, ':');
            if !ok_c {
                return 1;
            }
            let fk = config_jsonnet_core::trim_slice(fk_raw);
            if fk.len == 0 || fk.len > 31 || next.field_count >= 16 {
                return 4;
            }
            let val, rc = eval_expr(next, fv_raw);
            if rc != 0 {
                return rc;
            }
            next.fields[(next.field_count) & 15] = Binding { name: fk, val: val };
            next.field_count += 1;
        }
    }
    for i in next.local_count {
        out.locals[(i) & 15] = next.locals[(i) & 15];
    }
    out.local_count = next.local_count;
    for i in next.field_count {
        out.fields[(i) & 15] = next.fields[(i) & 15];
    }
    out.field_count = next.field_count;
    return 0;
}
