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
    print("E2E OK");
}
