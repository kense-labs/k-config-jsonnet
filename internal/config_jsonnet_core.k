namespace config_jsonnet_core;

import std;

fn is_ws(b: u8) -> bool {
    return b == 32 || b == 9 || b == 10 || b == 13;
}

fn is_digit(b: u8) -> bool {
    return b >= 48 && b <= 57;
}

fn is_ident(b: u8) -> bool {
    return (b >= 97 && b <= 122) || (b >= 65 && b <= 90) || (b >= 48 && b <= 57) || b == 95;
}

fn trim_slice(s: const u8[:]) -> const u8[:] {
    var a: i64 = 0;
    var b = s.len;
    while a < b && is_ws(s[a]) {
        a += 1;
    }
    while b > a && is_ws(s[b - 1]) {
        b -= 1;
    }
    return s[a..b];
}

fn parse_i64_strict(s: const u8[:]) -> i64, bool {
    if s.len == 0 {
        return 0, false;
    }
    var i: i64 = 0;
    var neg = false;
    if s[0] == 45 {
        neg = true;
        i = 1;
        if s.len == 1 {
            return 0, false;
        }
    }
    var acc: i64 = 0;
    while i < s.len {
        if !is_digit(s[i]) {
            return 0, false;
        }
        acc = acc * 10 + (s[i] as i64 - 48);
        i += 1;
    }
    return if neg { -acc } else { acc }, true;
}

fn find_op(expr: const u8[:]) -> i64, u8 {
    for i in 1..expr.len {
        let b = expr[i];
        if b == 43 || b == 45 || b == 42 {
            return i, b;
        }
    }
    return -1, 0;
}
