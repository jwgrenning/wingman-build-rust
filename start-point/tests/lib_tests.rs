use hiker::{hello, Greeter};
use mockall::automock;
use mockall::predicate::eq;

#[automock]
trait GreeterLike {
    fn greet(&self, name: &str) -> String;
}

#[test]
fn mock_greets_only_the_arranged_name() {
    let mut mock = MockGreeterLike::new();
    mock.expect_greet()
        .with(eq("Ada"))
        .times(1)
        .returning(|name| format!("hello, {name}"));
    assert_eq!("hello, Ada", mock.greet("Ada"));
}

struct NamedGreeter;

impl Greeter for NamedGreeter {
    fn greet(&self, name: &str) -> String {
        format!("hello, {name}")
    }
}

#[test]
fn hello_asks_the_greeter() {
    let greeter = NamedGreeter;
    assert_eq!("hello, Ada", hello(&greeter, "Ada"));
}
