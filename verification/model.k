import std;
import config_jsonnet from "..";

fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}

fn main() {
    var idx: i64 = 0;
    for a in 0..4 {
        for def_x in 2 {
            for op in 3 {
                for braces in 2 {
                    var src = str("");
                    if def_x == 1 {
                        src.append("local x = ");
                        src.append(if a == 0 { "0" } else if a == 1 { "1" } else if a == 2 { "2" } else { "3" });
                        src.append("; ");
                    }
                    if braces == 1 {
                        src.append("{ out: x ");
                        src.append(if op == 0 { "+ 5" } else if op == 1 { "- 1" } else { "* 3" });
                        src.append(" }");
                    } else {
                        src.append("out: x + 5");
                    }
                    let expected = def_x == 1 && braces == 1;
                    let want = if op == 0 { a + 5 } else if op == 1 { a - 1 } else { a * 3 };
                    var res = config_jsonnet::EvalResult { .. };
                    let rc = config_jsonnet::evaluate_template(res, src[..]);
                    let actual = rc == 0;
                    let got, found = config_jsonnet::get_field(res, "out");
                    let lv, lok = config_jsonnet::get_local(res, "x");
                    let post = if expected {
                        found && got == want && config_jsonnet::has_field(res, "out") && config_jsonnet::get_field_or(res, "out", -999) == want && lok && lv == a
                    } else {
                        !found && rc != 0
                    };
                    law(idx, expected, actual, post);
                    idx += 1;
                }
            }
        }
    }
}
