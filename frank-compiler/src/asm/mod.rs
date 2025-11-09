mod eval;
mod lexer;
mod linker;
mod parser;

mod _export {
    #![allow(unused_imports)]
    pub use super::eval::assemble;
}

use chumsky::span::SimpleSpan;

pub use self::_export::*;

// A few type definitions to be used by our parsers below
pub type Span = SimpleSpan;
pub type Spanned<T> = (T, Span);

#[derive(Debug)]
struct Error {
    span: Span,
    msg: String,
}
