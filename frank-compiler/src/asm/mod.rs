mod assemble;
mod eval;
mod lexer;
mod param;
mod parser;
mod symbols;

mod _export {
    #![allow(unused_imports)]
    pub use super::assemble::assemble;

    pub use super::symbols::MachineCode;
}

use chumsky::span::SimpleSpan;

pub use self::_export::*;

// A few type definitions to be used by our parsers below
pub type Span = SimpleSpan<usize>;
pub type Spanned<T> = (T, Span);

#[derive(Debug)]
struct Error {
    span: Span,
    msg: String,
}
