pub trait Greeter {
    fn greet(&self, name: &str) -> String;
}

pub fn hello(g: &dyn Greeter, name: &str) -> String {
    g.greet(name)
}
