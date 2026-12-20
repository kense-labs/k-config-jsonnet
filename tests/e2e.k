import std;
import config_jsonnet from "..";

fn main() {
    var res = config_jsonnet::EvalResult { .. };
    let rc = config_jsonnet::evaluate_template(res, "local base = 8000; local offset = 80; { port: base + offset, workers: 4 * 2 }");
    assert(rc == 0 && res.field_count == 2);
    let port, ok_p = config_jsonnet::get_field(res, "port");
    let workers, ok_w = config_jsonnet::get_field(res, "workers");
    assert(ok_p && port == 8080 && ok_w && workers == 8);

    // Undefined variable rejected cleanly
    let rc_u = config_jsonnet::evaluate_template(res, "{ port: missing + 1 }");
    assert(rc_u == 2 && config_jsonnet::jsonnet_diagnostic(rc_u) == "undefined_variable");
    assert(res.field_count == 2);

    // Missing braces rejected
    var r2 = config_jsonnet::EvalResult { .. };
    assert(config_jsonnet::evaluate_template(r2, "local x = 1; x") == 3);

    // Subtraction, negative literals, trailing comma, and all error/diagnostic paths
    let _, ok_m = config_jsonnet::get_field(res, "missing");
    assert(!ok_m);
    assert(config_jsonnet::evaluate_template(r2, "{ a: 10 - 3, b: -5, }") == 0);
    let av, ok_a = config_jsonnet::get_field(r2, "a");
    let bv, ok_b = config_jsonnet::get_field(r2, "b");
    assert(ok_a && av == 7 && ok_b && bv == -5);
    assert(config_jsonnet::evaluate_template(r2, "{ a: - }") == 2);
    assert(config_jsonnet::evaluate_template(r2, "{ a: }") == 1);
    assert(config_jsonnet::evaluate_template(r2, "{ a: 1 + missing }") == 2);
    assert(config_jsonnet::evaluate_template(r2, "local x = 1") == 1);
    assert(config_jsonnet::evaluate_template(r2, "local x; {}") == 1);
    assert(config_jsonnet::evaluate_template(r2, "local = 1; {}") == 4);
    assert(config_jsonnet::evaluate_template(r2, "local x = missing; {}") == 2);
    assert(config_jsonnet::evaluate_template(r2, "{ bad }") == 1);
    assert(config_jsonnet::evaluate_template(r2, "{ : 1 }") == 4);
    assert(config_jsonnet::jsonnet_diagnostic(0) == "ok");
    assert(config_jsonnet::jsonnet_diagnostic(1) == "syntax_error");
    assert(config_jsonnet::jsonnet_diagnostic(3) == "missing_object_braces");
    assert(config_jsonnet::jsonnet_diagnostic(4) == "capacity_exceeded");
    print("E2E OK");
}
